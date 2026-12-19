variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "waf_mode" {
  description = "Detection for observation, Prevention to enforce. Defaults to Prevention per the security contract."
  type        = string
  default     = "Prevention"
}

variable "profile_name" {
  type    = string
  default = "afd-secure-static-website"
}

variable "endpoint_name" {
  description = "Becomes part of the public hostname (<name>-<hash>.z01.azurefd.net); globally unique."
  type        = string
  default     = "afd-secure-static-website-endpoint"
}

variable "origin_group_name" {
  type    = string
  default = "og-static-origin"
}

variable "origin_name" {
  type    = string
  default = "origin-private-storage"
}

variable "route_name" {
  type    = string
  default = "route-static-site"
}

variable "firewall_policy_name" {
  type    = string
  default = "waf-static-site"
}

variable "security_policy_name" {
  type    = string
  default = "secpol-waf-endpoint"
}

variable "origin_hostname" {
  description = "Private static-website endpoint hostname of the storage account."
  type        = string
}

variable "origin_private_link_target_id" {
  description = "Resource ID of the storage account targeted by the private origin."
  type        = string
}

variable "dns_zone_name" {
  description = "Public DNS zone for the custom domain; empty string disables the custom-domain wiring."
  type        = string
  default     = ""
}

variable "custom_domain_subdomain" {
  description = "Host label under dns_zone_name that serves the site."
  type        = string
  default     = "www"
}

variable "custom_domain_apex_enabled" {
  description = "Also serve the zone apex via ALIAS record + apex custom domain (see modules/custom_domain)."
  type        = bool
  default     = false
}

variable "canonical_redirect_enabled" {
  description = "301-redirect the non-canonical custom hostname to the canonical one (needs apex enabled too)."
  type        = bool
  default     = false
}

variable "canonical_host" {
  description = "Canonical hostname for the redirect: \"www\" or \"apex\"."
  type        = string
  default     = "www"
}

variable "tags" {
  type    = map(string)
  default = {}
}
