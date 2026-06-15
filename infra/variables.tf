variable "project_name" {
  description = "Short project name used as a prefix on every resource. Lowercase letters only."
  type        = string
  default     = "cynep"

  validation {
    condition     = can(regex("^[a-z]{3,12}$", var.project_name))
    error_message = "project_name must be 3–12 lowercase letters."
  }
}

variable "environment" {
  description = "Environment label (e.g. prod, staging, dev). Lowercase letters/numbers."
  type        = string
  default     = "prod"

  validation {
    condition     = can(regex("^[a-z0-9]{2,8}$", var.environment))
    error_message = "environment must be 2–8 lowercase letters/numbers."
  }
}

variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "eastus"
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default = {
    project    = "cynep-website"
    managed_by = "terraform"
    owner      = "platform"
  }
}

variable "cdn_sku" {
  description = "Azure CDN SKU. Standard_Microsoft is sufficient for static sites."
  type        = string
  default     = "Standard_Microsoft"
}

variable "custom_domain" {
  description = "Optional custom domain (e.g. www.cynep.com). Leave empty to use the default CDN endpoint hostname."
  type        = string
  default     = ""
}
