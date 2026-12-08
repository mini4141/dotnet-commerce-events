locals {
  tags = {
    Project   = var.name
    Ephemeral = "true"
    ManagedBy = "terraform"
    Owner     = "alvieirvansyah"
  }
  suffix       = random_string.suffix.result
  sql_location = var.sql_location != "" ? var.sql_location : var.location
}

resource "random_string" "suffix" {
  length  = 5
  upper   = false
  special = false
}

resource "random_password" "sql" {
  length           = 24
  special          = true
  override_special = "_-"
  min_upper        = 2
  min_lower        = 2
  min_numeric      = 2
}

resource "azurerm_resource_group" "rg" {
  name     = "rg-${var.name}"
  location = var.location
  tags     = local.tags
}

# ---- observability -------------------------------------------------------------------------
resource "azurerm_log_analytics_workspace" "law" {
  name                = "log-${var.name}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "PerGB2018"
  retention_in_days   = 30 # the service minimum; the workspace is destroyed with the group
  tags                = local.tags
}

resource "azurerm_application_insights" "ai" {
  name                = "appi-${var.name}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  workspace_id        = azurerm_log_analytics_workspace.law.id
  application_type    = "web"
  tags                = local.tags
}

# ---- registry ------------------------------------------------------------------------------
resource "azurerm_container_registry" "acr" {
  name                = "acrdce${local.suffix}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "Basic"
  admin_enabled       = true
  tags                = local.tags
}

# ---- messaging -----------------------------------------------------------------------------
resource "azurerm_servicebus_namespace" "sb" {
  name                = "sb-dce-${local.suffix}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "Standard" # topics need Standard
  tags                = local.tags
}

resource "azurerm_servicebus_topic" "orders" {
  name         = "orders"
  namespace_id = azurerm_servicebus_namespace.sb.id
}

resource "azurerm_servicebus_subscription" "sync" {
  name               = "sync"
  topic_id           = azurerm_servicebus_topic.orders.id
  max_delivery_count = 10
}

resource "azurerm_servicebus_queue" "sync_results" {
  name         = "sync-results"
  namespace_id = azurerm_servicebus_namespace.sb.id
}

# ---- database ------------------------------------------------------------------------------
resource "azurerm_mssql_server" "sql" {
  name                         = "sql-dce-${local.suffix}"
  location                     = local.sql_location
  resource_group_name          = azurerm_resource_group.rg.name
  version                      = "12.0"
  administrator_login          = "dceadmin"
  administrator_login_password = random_password.sql.result
  minimum_tls_version          = "1.2"
  tags                         = local.tags
}

resource "azurerm_mssql_database" "commerce" {
  name                        = "commerce"
  server_id                   = azurerm_mssql_server.sql.id
  sku_name                    = "GP_S_Gen5_1"
  min_capacity                = 0.5
  auto_pause_delay_in_minutes = 60
  max_size_gb                 = 2
  zone_redundant              = false
  storage_account_type        = "Local"
  tags                        = local.tags
}

# Only Azure services can reach the server (no deployer IP, no open ranges).
resource "azurerm_mssql_firewall_rule" "azure_services" {
  name             = "AllowAzureServices"
  server_id        = azurerm_mssql_server.sql.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

locals {
  sql_connection = "Server=tcp:${azurerm_mssql_server.sql.fully_qualified_domain_name},1433;Initial Catalog=${azurerm_mssql_database.commerce.name};User ID=${azurerm_mssql_server.sql.administrator_login};Password=${random_password.sql.result};Encrypt=True;TrustServerCertificate=False;Connection Timeout=90;"
}

# ---- container apps: API, storefront stub, React admin -------------------------------------
resource "azurerm_container_app_environment" "env" {
  name                       = "cae-${var.name}"
  location                   = azurerm_resource_group.rg.location
  resource_group_name        = azurerm_resource_group.rg.name
  log_analytics_workspace_id = azurerm_log_analytics_workspace.law.id
  tags                       = local.tags
}

resource "azurerm_container_app" "stub" {
  name                         = "ca-stub"
  container_app_environment_id = azurerm_container_app_environment.env.id
  resource_group_name          = azurerm_resource_group.rg.name
  revision_mode                = "Single"
  tags                         = local.tags

  registry {
    server               = azurerm_container_registry.acr.login_server
    username             = azurerm_container_registry.acr.admin_username
    password_secret_name = "acr-password"
  }
  secret {
    name  = "acr-password"
    value = azurerm_container_registry.acr.admin_password
  }

  template {
    min_replicas = 1
    max_replicas = 1
    container {
      name   = "stub"
      image  = "${azurerm_container_registry.acr.login_server}/storefront-stub:${var.image_tag}"
      cpu    = 0.25
      memory = "0.5Gi"
    }
  }

  ingress {
    external_enabled = true
    target_port      = 8080
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }
}

resource "azurerm_container_app" "api" {
  name                         = "ca-api"
  container_app_environment_id = azurerm_container_app_environment.env.id
  resource_group_name          = azurerm_resource_group.rg.name
  revision_mode                = "Single"
  tags                         = local.tags

  registry {
    server               = azurerm_container_registry.acr.login_server
    username             = azurerm_container_registry.acr.admin_username
    password_secret_name = "acr-password"
  }
  secret {
    name  = "acr-password"
    value = azurerm_container_registry.acr.admin_password
  }
  secret {
    name  = "sql-connection"
    value = local.sql_connection
  }
  secret {
    name  = "servicebus-connection"
    value = azurerm_servicebus_namespace.sb.default_primary_connection_string
  }
  secret {
    name  = "appinsights-connection"
    value = azurerm_application_insights.ai.connection_string
  }

  template {
    min_replicas = 1
    max_replicas = 1
    container {
      name   = "api"
      image  = "${azurerm_container_registry.acr.login_server}/api:${var.image_tag}"
      cpu    = 0.5
      memory = "1Gi"
      env {
        name        = "SQL_CONNECTION"
        secret_name = "sql-connection"
      }
      env {
        name        = "SERVICEBUS_CONNECTION"
        secret_name = "servicebus-connection"
      }
      env {
        name        = "APPLICATIONINSIGHTS_CONNECTION_STRING"
        secret_name = "appinsights-connection"
      }
      env {
        name  = "DB_INIT"
        value = "true"
      }
      env {
        name  = "OTEL_SERVICE_NAME"
        value = "commerce-api"
      }
    }
  }

  ingress {
    external_enabled = true
    target_port      = 8080
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  depends_on = [azurerm_mssql_firewall_rule.azure_services, azurerm_servicebus_topic.orders]
}

resource "azurerm_container_app" "web" {
  name                         = "ca-web"
  container_app_environment_id = azurerm_container_app_environment.env.id
  resource_group_name          = azurerm_resource_group.rg.name
  revision_mode                = "Single"
  tags                         = local.tags

  registry {
    server               = azurerm_container_registry.acr.login_server
    username             = azurerm_container_registry.acr.admin_username
    password_secret_name = "acr-password"
  }
  secret {
    name  = "acr-password"
    value = azurerm_container_registry.acr.admin_password
  }

  template {
    min_replicas = 0
    max_replicas = 1
    container {
      name   = "web"
      image  = "${azurerm_container_registry.acr.login_server}/web:${var.image_tag}"
      cpu    = 0.25
      memory = "0.5Gi"
      env {
        name  = "API_URL"
        value = "https://${azurerm_container_app.api.ingress[0].fqdn}"
      }
      env {
        name  = "API_HOST"
        value = azurerm_container_app.api.ingress[0].fqdn
      }
    }
  }

  ingress {
    external_enabled = true
    target_port      = 80
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }
}

# ---- Azure Functions (isolated worker, Service Bus trigger) --------------------------------
resource "azurerm_storage_account" "func" {
  name                     = "stdce${local.suffix}"
  location                 = azurerm_resource_group.rg.location
  resource_group_name      = azurerm_resource_group.rg.name
  account_tier             = "Standard"
  account_replication_type = "LRS"
  tags                     = local.tags
}

resource "azurerm_storage_container" "func_deploy" {
  name                  = "function-releases"
  storage_account_id    = azurerm_storage_account.func.id
  container_access_type = "private"
}

# Flex Consumption (FC1): the subscription has no Y1 Consumption quota.
resource "azurerm_service_plan" "func" {
  name                = "asp-${var.name}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  os_type             = "Linux"
  sku_name            = "FC1"
  tags                = local.tags
}

resource "azurerm_function_app_flex_consumption" "func" {
  name                = "func-dce-${local.suffix}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  service_plan_id     = azurerm_service_plan.func.id
  tags                = local.tags

  storage_container_type      = "blobContainer"
  storage_container_endpoint  = "${azurerm_storage_account.func.primary_blob_endpoint}${azurerm_storage_container.func_deploy.name}"
  storage_authentication_type = "StorageAccountConnectionString"
  storage_access_key          = azurerm_storage_account.func.primary_access_key

  runtime_name           = "dotnet-isolated"
  runtime_version        = "8.0"
  maximum_instance_count = 40
  instance_memory_in_mb  = 2048

  site_config {
    application_insights_connection_string = azurerm_application_insights.ai.connection_string
  }

  app_settings = {
    AzureWebJobsStorage = azurerm_storage_account.func.primary_connection_string
    ServiceBus          = azurerm_servicebus_namespace.sb.default_primary_connection_string
    SQL_CONNECTION      = local.sql_connection
    STOREFRONT_BASE_URL = "https://${azurerm_container_app.stub.ingress[0].fqdn}"
  }
}
