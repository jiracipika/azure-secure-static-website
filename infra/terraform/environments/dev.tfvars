# Offline-safe defaults. Flip deploy_enabled only with explicit owner
# approval and a reviewed cost estimate (see docs/COSTS.md).
deploy_enabled       = false
location             = "canadacentral"
waf_mode             = "Prevention"
storage_account_name = "stsecurestatic01"
dns_zone_name        = "example.com"
# Exercise the apex ALIAS + canonical-redirect paths in dev plan reviews
# (inert while deploy_enabled=false).
custom_domain_apex_enabled = true
canonical_redirect_enabled = true
canonical_host             = "www"
