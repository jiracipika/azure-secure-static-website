# Custom domain for the Front Door endpoint, served from Azure DNS.
# Validation stays in-zone: Front Door reads the ownership token from the
# afdverify TXT record in this zone (dns_zone_id wiring) instead of requiring
# a manual TXT paste at an external registrar.
#
# Apex trade-off (optional, enable_apex): a zone root cannot be a CNAME
# (RFC 1912 2.4), so the apex is served by an ALIAS A-record pointing at the
# Front Door profile plus its own custom-domain resource for a managed
# certificate. This only works while the zone is hosted in THIS Azure DNS
# zone (registrar must delegate to it). Both validation tokens share the one
# afdverify record set — Azure DNS record sets hold multiple values; two
# same-name sets are not possible.

locals {
  # Front Door custom domain resource names allow alphanumerics and hyphens.
  frontdoor_domain_name = lower(replace("${var.subdomain}.${var.dns_zone_name}", "/[.]/", "-"))
  frontdoor_apex_name   = lower(replace(var.dns_zone_name, "/[.]/", "-"))
}

resource "azurerm_dns_zone" "this" {
  name                = var.dns_zone_name
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

# Ownership pre-validation: afdverify.<zone> TXT = validation token(s).
resource "azurerm_dns_txt_record" "afdverify" {
  name                = "afdverify"
  zone_name           = azurerm_dns_zone.this.name
  resource_group_name = var.resource_group_name
  ttl                 = 300

  record {
    value = azurerm_cdn_frontdoor_custom_domain.this.validation_token
  }

  # Apex token joins the same record set (same label, second value).
  dynamic "record" {
    for_each = var.enable_apex ? [1] : []
    content {
      value = azurerm_cdn_frontdoor_custom_domain.apex[0].validation_token
    }
  }
}

# <subdomain> CNAME -> Front Door endpoint.
resource "azurerm_dns_cname_record" "site" {
  name                = var.subdomain
  zone_name           = azurerm_dns_zone.this.name
  resource_group_name = var.resource_group_name
  ttl                 = 300
  record              = var.frontdoor_endpoint_fqdn
}

resource "azurerm_cdn_frontdoor_custom_domain" "this" {
  name                     = local.frontdoor_domain_name
  cdn_frontdoor_profile_id = var.frontdoor_profile_id
  host_name                = "${var.subdomain}.${var.dns_zone_name}"

  # Lets Front Door validate ownership from this Azure DNS zone automatically.
  dns_zone_id = azurerm_dns_zone.this.id

  tls {
    certificate_type = "ManagedCertificate"
    minimum_version  = "TLS12" # minimum_tls_version is deprecated (provider v5.0); enum not schema-exposed — verify at first deployment
  }
}

# Zone apex (optional): ALIAS A-record + apex custom domain + managed TLS.
# Alias target is the AFD profile per the Azure portal apex flow; the provider
# schema cannot confirm the expected target type offline — verify at first
# deployment.
resource "azurerm_dns_a_record" "apex" {
  count               = var.enable_apex ? 1 : 0
  name                = "@"
  zone_name           = azurerm_dns_zone.this.name
  resource_group_name = var.resource_group_name
  ttl                 = 300
  target_resource_id  = var.frontdoor_profile_id
}

resource "azurerm_cdn_frontdoor_custom_domain" "apex" {
  count                    = var.enable_apex ? 1 : 0
  name                     = local.frontdoor_apex_name
  cdn_frontdoor_profile_id = var.frontdoor_profile_id
  host_name                = var.dns_zone_name

  # Same in-zone ownership validation as the subdomain custom domain.
  dns_zone_id = azurerm_dns_zone.this.id

  tls {
    certificate_type = "ManagedCertificate"
    minimum_version  = "TLS12" # verify enum at first deployment
  }
}
