// Compact structured JSON console logs: time, category, message, correlation id. Usage: node logfmt.mjs [categoryRegex] < log
import readline from "node:readline";
const filter = new RegExp(process.argv[2] ?? ".");
for await (const line of readline.createInterface({ input: process.stdin })) {
  try {
    const j = JSON.parse(line);
    if (!filter.test(j.Category ?? "")) continue;
    const corr = (j.Scopes ?? []).map((s) => s.CorrelationId).find(Boolean);
    console.log(`${(j.Timestamp ?? "").trim()} ${j.Category}: ${j.Message}${corr ? `  [CorrelationId=${corr}]` : ""}`);
  } catch { /* not JSON */ }
}
