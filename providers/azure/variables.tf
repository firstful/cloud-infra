variable "subscription_id" {
  description = "Azure subscription ID (Firstful)."
  type        = string
}

variable "tenant_id" {
  description = "Azure AD tenant ID."
  type        = string
}

variable "use_cli" {
  description = "Use Azure CLI auth (local bootstrap). CI should set false and provide SP creds."
  type        = bool
  default     = false
}

variable "client_id" {
  description = "Service principal application (client) ID for CI. Null when use_cli=true."
  type        = string
  default     = null
}

variable "client_secret" {
  description = "Service principal client secret for CI. Null when use_cli=true."
  type        = string
  sensitive   = true
  default     = null
}

variable "sutliff_dashboard_app_settings" {
  description = "App settings for the sutliff-dashboard SWA (imported live state). Supply via TF_VAR_/secrets; never commit values."
  type        = map(string)
  sensitive   = true
  default     = {}
}
