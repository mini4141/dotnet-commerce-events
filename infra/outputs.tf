output "resource_group" {
  value = azurerm_resource_group.rg.name
}

output "acr_name" {
  value = azurerm_container_registry.acr.name
}

output "acr_login_server" {
  value = azurerm_container_registry.acr.login_server
}

output "function_app" {
  value = azurerm_function_app_flex_consumption.func.name
}

output "web_url" {
  value = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "api_url" {
  value = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}

output "stub_url" {
  value = "https://${azurerm_container_app.stub.ingress[0].fqdn}"
}

output "app_insights_name" {
  value = azurerm_application_insights.ai.name
}

output "app_insights_app_id" {
  value = azurerm_application_insights.ai.app_id
}

output "servicebus_namespace" {
  value = azurerm_servicebus_namespace.sb.name
}

output "sql_server" {
  value = azurerm_mssql_server.sql.name
}
