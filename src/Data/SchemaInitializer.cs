using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Logging;

namespace CommerceEvents.Data;

/// <summary>Runs the idempotent scripts in sql/ (schema, stored procedure, seed). Batches are split on lines that only say GO.</summary>
public static class SchemaInitializer
{
    public static async Task RunAsync(string connectionString, string sqlDir, ILogger logger, bool createDatabase = false, CancellationToken ct = default)
    {
        for (var attempt = 1; ; attempt++)
        {
            try
            {
                if (createDatabase) await CreateDatabaseAsync(connectionString, ct);
                await ApplyAsync(connectionString, sqlDir, logger, ct);
                return;
            }
            catch (SqlException ex) when (attempt < 30)
            {
                logger.LogWarning("SQL not ready (attempt {Attempt}): {Message}", attempt, ex.Message);
                await Task.Delay(TimeSpan.FromSeconds(5), ct);
            }
        }
    }

    private static async Task CreateDatabaseAsync(string connectionString, CancellationToken ct)
    {
        var b = new SqlConnectionStringBuilder(connectionString);
        var name = b.InitialCatalog;
        b.InitialCatalog = "master";
        await using var conn = new SqlConnection(b.ConnectionString);
        await conn.OpenAsync(ct);
        await using var cmd = new SqlCommand($"IF DB_ID(@n) IS NULL EXEC('CREATE DATABASE [' + @n + ']')", conn);
        cmd.Parameters.AddWithValue("@n", name);
        await cmd.ExecuteNonQueryAsync(ct);
    }

    private static async Task ApplyAsync(string connectionString, string sqlDir, ILogger logger, CancellationToken ct)
    {
        await using var conn = new SqlConnection(connectionString);
        await conn.OpenAsync(ct);
        foreach (var file in Directory.GetFiles(sqlDir, "*.sql").OrderBy(f => f, StringComparer.Ordinal))
        {
            var script = await File.ReadAllTextAsync(file, ct);
            var batches = System.Text.RegularExpressions.Regex.Split(script, @"^\s*GO\s*$", System.Text.RegularExpressions.RegexOptions.Multiline | System.Text.RegularExpressions.RegexOptions.IgnoreCase);
            foreach (var batch in batches.Where(b => !string.IsNullOrWhiteSpace(b)))
            {
                await using var cmd = new SqlCommand(batch, conn);
                await cmd.ExecuteNonQueryAsync(ct);
            }
            logger.LogInformation("Applied {File}", Path.GetFileName(file));
        }
    }
}
