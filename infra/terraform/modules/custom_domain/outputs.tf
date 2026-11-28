output "custom_domain_ids" {
  description = "All custom-domain IDs (subdomain + optional apex) for the Front Door route."
  value = compact([
    azurerm_cdn_frontdoor_custom_domain.this.id,
    one(azurerm_cdn_frontdoor_custom_domain.apex[*].id),
  ])
}

output "site_fqdn" {
  description = "FQDN of the validated subdomain hostname record."
  value       = azurerm_dns_cname_record.site.fqdn
}

output "apex_fqdn" {
  description = "Zone apex FQDN when apex serving is enabled; null otherwise."
  value       = one(azurerm_dns_a_record.apex[*].fqdn)
}

output "dns_zone_name_servers" {
  description = "Delegate the zone to these name servers at the registrar."
  value       = azurerm_dns_zone.this.name_servers
}

output "validation_token" {
  description = "Subdomain TXT token for validation when DNS lives outside Azure DNS."
  value       = azurerm_cdn_frontdoor_custom_domain.this.validation_token
}
