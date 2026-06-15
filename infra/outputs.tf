output "resource_group_name" {
  description = "Resource group containing all site infrastructure."
  value       = azurerm_resource_group.main.name
}

output "storage_account_name" {
  description = "Name of the storage account hosting the static site."
  value       = azurerm_storage_account.site.name
}

output "static_website_url" {
  description = "Direct HTTPS URL of the Azure Storage static website (no CDN)."
  value       = azurerm_storage_account.site.primary_web_endpoint
}

output "cdn_profile_name" {
  description = "CDN profile name (used by the pipeline to issue cache purges)."
  value       = azurerm_cdn_profile.main.name
}

output "cdn_endpoint_name" {
  description = "CDN endpoint name (used by the pipeline to issue cache purges)."
  value       = azurerm_cdn_endpoint.site.name
}

output "cdn_endpoint_url" {
  description = "Public HTTPS URL of the site via the CDN. This is what users hit."
  value       = "https://${azurerm_cdn_endpoint.site.fqdn}"
}

output "custom_domain_url" {
  description = "Custom-domain URL, if configured."
  value       = var.custom_domain == "" ? null : "https://${var.custom_domain}"
}
