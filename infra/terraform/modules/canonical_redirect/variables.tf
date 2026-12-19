variable "frontdoor_profile_id" {
  description = "Front Door profile that owns the rule set."
  type        = string
}

variable "dns_zone_name" {
  description = "Zone the custom domains live in (the apex hostname)."
  type        = string
}

variable "subdomain" {
  description = "Host label under dns_zone_name (the www-style hostname)."
  type        = string
  default     = "www"
}

variable "canonical_host" {
  description = "Which hostname is canonical: \"www\" or \"apex\". The other one 301-redirects to it."
  type        = string
  default     = "www"

  validation {
    condition     = contains(["www", "apex"], var.canonical_host)
    error_message = "canonical_host must be \"www\" or \"apex\"."
  }
}

variable "rule_set_name" {
  type    = string
  default = "canonical-redirect"
}
