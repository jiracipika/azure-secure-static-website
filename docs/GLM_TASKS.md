# GLM backlog — Secure Static Website

## Immediate milestone — STATUS: implemented 2026-11-16 (offline validation green)

1. ✅ Confirm the provided architecture and its security flaws → docs/ARCHITECTURE.md
   ("Deployment path decision"), docs/SECURITY.md ("Architecture security flaws considered").
2. ✅ Build offline runnable Terraform modules; `deploy_enabled=false` gates all
   resources (static_site_storage, frontdoor_premium, github_oidc).
3. ✅ Test cases proving HTTPS, WAF, private origin and safe deployment network:
   `tests/test_terraform_security.py` (30 controls), `tests/test_app.py`
   (accessibility/responsiveness), `tests/test_scaffold.py` (safety gates).
4. ✅ terraform fmt/init -backend=false/validate and unittest — real outputs in
   docs/VALIDATION.md, including five failures found and fixed.
5. ✅ Mermaid diagram and README refined to match the implemented code.
6. ✅ Pricing estimate (~$40/mo) in docs/COSTS.md; teardown inventory in
   docs/TEARDOWN.md — awaiting explicit owner review for anything live.

## Custom-domain milestone — implemented 2026-11-21 (offline validation green)

- [x] `custom-domain` module: Azure DNS zone + `afdverify` TXT + CNAME + AFD
  custom domain (managed certificate, `minimum_version = "TLS12"`), wired to
  the route via `cdn_frontdoor_custom_domain_ids`. Called NESTED from
  `frontdoor_premium` — root-level mutual wiring is a Terraform module-graph
  Cycle (real failure, docs/VALIDATION.md 2026-11-21). Double-gated:
  `deploy_enabled` AND non-empty `dns_zone_name` (default disabled).
- [x] Manual-trigger-only deploy workflow drafted as
  `examples/workflows/deploy-manual.yml.example` — inert by location,
  `workflow_dispatch`-only, OIDC (no stored secrets), includes the
  private-origin upload caveat from docs/ARCHITECTURE.md.
- [ ] Checkov/tflint CI job (pinned versions) — still deferred, image budget.

## Apex milestone — implemented 2026-11-28 (offline validation green)

- [x] Zone-apex serving: `azurerm_dns_a_record` ALIAS (`target_resource_id`
  → AFD profile, labeled guess for first-deploy verification) at zone root,
  plus a gated apex `azurerm_cdn_frontdoor_custom_domain` with managed TLS.
  Both validation tokens share the single `afdverify` TXT record set.
  Output contract widened to `custom_domain_ids` (list). Trade-off documented
  in the module header: apex requires the zone delegated to THIS Azure DNS
  zone; a root cannot be a CNAME (RFC 1912).
- [ ] Checkov/tflint CI job (pinned versions) — still deferred, image budget.

## Delegation-runbook milestone — implemented 2026-12-12 (offline validation green)

- [x] docs/DNS_DELEGATION.md: registrar-delegation runbook — save-original-NS
  rollback anchor, `dns_zone_name_servers` output, NS replacement, TTL
  patience (up to 48 h), dig verification (NS/SOA/TXT/www/apex), apex-ALIAS
  interaction, external-provider path via `validation_token`, troubleshooting
  matrix (delegation first), rollback. Pinned by
  tests/test_delegation_runbook.py (9 controls). No live DNS operations
  performed — offline documentation only.

## Canonical-redirect milestone — implemented 2026-12-19 (offline validation green)

- [x] AFD rule set + rule for the canonical www <-> apex 301 redirect:
  `azurerm_cdn_frontdoor_rule_set` (bare container per azurerm 4.x) +
  separate `azurerm_cdn_frontdoor_rule` (host_name_condition on the
  non-canonical host, url_redirect_action to the canonical one,
  behavior_on_match Stop, order 1). Attached to the route via
  `cdn_frontdoor_rule_set_ids`. canonical_host variable (www|apex, default
  www) with a validation block. String-only module inputs — cannot re-create
  the 2026-11-21 Cycle (pinned by test). Enums (Moved/HttpsOnly/Equal/Stop)
  are labeled guesses: not schema-exposed. Quadruple-gated; dev.tfvars
  enables for plan review. 16 new tests (91 total).
- [ ] Checkov/tflint CI job (pinned versions) — still deferred, image budget.

## Next milestone (offline, no approval needed)

- Add the Checkov/tflint job once image budget allows.
- Docs: SEO/canonical-redirect rationale section for the custom-domain path
  (why 301 "Moved", why one canonical host, search-console effects).

## Live deployment (owner approval required first)

- Approve cost quote in docs/COSTS.md, choose deployment path option 1/2/3,
  provide subscription, then execute docs/TEARDOWN.md-listed inventory apply.

## Design caveat (resolved in docs)

Private Storage cannot be uploaded to from an arbitrary GitHub-hosted runner;
the trusted deployment path options and recommendation are documented in
docs/ARCHITECTURE.md. Do not stop after planning: build/test locally.
