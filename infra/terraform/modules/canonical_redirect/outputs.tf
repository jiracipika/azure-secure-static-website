output "rule_set_id" {
  description = "Rule set ID to attach to the Front Door route."
  value       = azurerm_cdn_frontdoor_rule_set.this.id
}

output "canonical_fqdn" {
  description = "The canonical hostname traffic is redirected to."
  value       = local.canonical_fqdn
}

output "redirect_from_fqdn" {
  description = "The non-canonical hostname that receives the 301."
  value       = local.redirect_from_fqdn
}
