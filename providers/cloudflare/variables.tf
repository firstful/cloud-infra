variable "cf_api_token" {
  type        = string
  sensitive   = true
  description = "Cloudflare IaC API token (CI secret CLOUDFLARE_API_TOKEN); see TOKEN.md for exact permissions"
}

variable "account_id" {
  type        = string
  default     = "224469ecf8e8a619106fe8ffa19c7a43"
  description = "Cloudflare zero-trust account"
}

variable "zone_id_ffilt_us" {
  type        = string
  default     = "b36262ee7b94037531e8f833a408a7df"
  description = "Cloudflare zone ID for ffilt.us (rate-limit rulesets)"
}
