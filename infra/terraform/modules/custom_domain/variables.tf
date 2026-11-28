variable "resource_group_name" {
  type = string
}

variable "dns_zone_name" {
  description = "Public DNS zone to create and validate (e.g. example.com)."
  type        = string
}

variable "subdomain" {
  description = "Host label under the zone that carries the TLS certificate."
  type        = string
  default     = "www"
}

variable "frontdoor_profile_id" {
  description = "Front Door profile that owns the custom domain resource."
  type        = string
}

variable "frontdoor_endpoint_fqdn" {
  description = "Endpoint FQDN the CNAME points at (endpoint_hostname output)."
  type        = string
}

variable "enable_apex" {
  description = "Also serve the zone apex (root domain): ALIAS A-record to the Front Door profile + apex custom domain with managed TLS. Requires the zone to be delegated to this Azure DNS zone."
  type        = bool
  default     = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
