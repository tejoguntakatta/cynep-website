resource "random_string" "suffix" {
  length  = 4
  upper   = false
  special = false
  numeric = true
}

locals {
  base_name         = "${var.project_name}-${var.environment}"
  storage_name      = lower(replace("${var.project_name}${var.environment}${random_string.suffix.result}web", "-", ""))
  cdn_profile_name  = "${local.base_name}-cdn"
  cdn_endpoint_name = "${local.base_name}-${random_string.suffix.result}-endpoint"
  storage_host      = replace(replace(azurerm_storage_account.site.primary_web_endpoint, "https://", ""), "/", "")
}

resource "azurerm_resource_group" "main" {
  name     = "rg-${local.base_name}"
  location = var.location
  tags     = var.tags
}

resource "azurerm_storage_account" "site" {
  name                     = local.storage_name
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  https_traffic_only_enabled    = true
  min_tls_version               = "TLS1_2"
  public_network_access_enabled = true
  allow_nested_items_to_be_public = true

  static_website {
    index_document     = "index.html"
    error_404_document = "index.html"
  }

  blob_properties {
    delete_retention_policy {
      days = 7
    }
  }

  tags = var.tags
}

resource "azurerm_cdn_profile" "main" {
  name                = local.cdn_profile_name
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = var.cdn_sku
  tags                = var.tags
}

resource "azurerm_cdn_endpoint" "site" {
  name                = local.cdn_endpoint_name
  profile_name        = azurerm_cdn_profile.main.name
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  origin_host_header = local.storage_host
  origin_path        = ""

  is_http_allowed  = false
  is_https_allowed = true

  optimization_type = "GeneralWebDelivery"
  querystring_caching_behaviour = "IgnoreQueryString"

  content_types_to_compress = [
    "text/html",
    "text/css",
    "text/javascript",
    "application/javascript",
    "application/json",
    "image/svg+xml",
    "font/woff",
    "font/woff2"
  ]
  is_compression_enabled = true

  origin {
    name      = "storage-origin"
    host_name = local.storage_host
  }

  # Redirect any HTTP to HTTPS (defense in depth — HTTP is already disabled above).
  delivery_rule {
    name  = "EnforceHTTPS"
    order = 1

    request_scheme_condition {
      operator     = "Equal"
      match_values = ["HTTP"]
    }

    url_redirect_action {
      redirect_type = "Found"
      protocol      = "Https"
    }
  }

  # SPA-style fallback: serve index.html for unknown paths so client-side links work.
  delivery_rule {
    name  = "SpaFallback"
    order = 2

    url_file_extension_condition {
      operator     = "LessThan"
      match_values = ["1"]
      negate_condition = false
    }

    url_rewrite_action {
      source_pattern          = "/"
      destination             = "/index.html"
      preserve_unmatched_path = false
    }
  }

  tags = var.tags
}

# Optional custom-domain binding on the CDN endpoint.
# To use it, point a CNAME at the CDN endpoint hostname first, then set var.custom_domain.
resource "azurerm_cdn_endpoint_custom_domain" "site" {
  count           = var.custom_domain == "" ? 0 : 1
  name            = "custom-domain"
  cdn_endpoint_id = azurerm_cdn_endpoint.site.id
  host_name       = var.custom_domain

  cdn_managed_https {
    certificate_type = "Dedicated"
    protocol_type    = "ServerNameIndication"
    tls_version      = "TLS12"
  }
}
