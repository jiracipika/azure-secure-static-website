# Canonical-host redirect for the two custom domains (www-style + apex).
#
# azurerm 4.x models the rule set as a bare container (profile + name); each
# rule is its own azurerm_cdn_frontdoor_rule resource. This module takes only
# string inputs (no AFD resource outputs) precisely so it can be nested from
# frontdoor_premium without re-creating the module-graph Cycle found on
# 2026-11-21 (docs/VALIDATION.md).
#
# Enum caveat: redirect_type / redirect_protocol / operator values are NOT
# schema-exposed in azurerm 4.81.0 — the values below are the documented AFD
# rule-engine enums ("Moved" = 301; "HttpsOnly"; "Equal"). VERIFY at first
# approved deployment.

locals {
  www_hostname   = "${var.subdomain}.${var.dns_zone_name}"
  apex_hostname  = var.dns_zone_name
  canonical_fqdn = var.canonical_host == "apex" ? local.apex_hostname : local.www_hostname
  # Traffic arriving on the non-canonical host gets the 301.
  redirect_from_fqdn = var.canonical_host == "apex" ? local.www_hostname : local.apex_hostname
}

resource "azurerm_cdn_frontdoor_rule_set" "this" {
  name                     = var.rule_set_name
  cdn_frontdoor_profile_id = var.frontdoor_profile_id
}

resource "azurerm_cdn_frontdoor_rule" "canonical" {
  name                      = "redirect-to-${replace(var.canonical_host, "/[.]/", "-")}"
  cdn_frontdoor_rule_set_id = azurerm_cdn_frontdoor_rule_set.this.id
  order                     = 1
  behavior_on_match         = "Stop" # no further rules: one canonical target

  actions {
    url_redirect_action {
      redirect_protocol    = "HttpsOnly" # enum not schema-exposed — labeled
      redirect_type        = "Moved"     # 301; enum not schema-exposed — labeled
      destination_hostname = local.canonical_fqdn
      # destination_path/query_string omitted: AFD preserves the original
      # path and query when not overridden.
    }
  }

  conditions {
    host_name_condition {
      operator     = "Equal" # enum not schema-exposed — labeled
      match_values = [local.redirect_from_fqdn]
    }
  }
}
