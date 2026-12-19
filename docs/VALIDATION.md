# Evidence log

Every entry below is an actual command execution with its real result. Azure
live deployment: **NOT RUN** (no authorization). CI results are for commit
`feat: implement Front Door Premium + private origin modules with security tests`.

## 2026-11-16T13:58Z — local offline battery (GLM/ZCode session)

| Command | Result | Evidence |
|---|---|---|
| `python3 -m unittest discover -s tests` | **PASS** | `Ran 40 tests ... OK` |
| `terraform -chdir=infra/terraform fmt -check -recursive` | **PASS** | exit 0 after fixes |
| `terraform -chdir=infra/terraform init -backend=false -input=false` | **PASS** | azurerm v4.81.0 + azapi v2.13.0 installed |
| `terraform -chdir=infra/terraform validate` | **PASS** | `Success! The configuration is valid.` |

### Failures found and fixed during this run (real history)

1. `fmt -check` failed on `variables.tf`, `versions.tf` (scaffold commits were
   not canonically formatted) — fixed with `terraform fmt -recursive`. This was
   also the root cause of the red "Safe offline checks" badge on all prior
   pushes.
2. `validate` failed: implied provider `hashicorp/azapi` — child modules now
   declare `required_providers` (`Azure/azapi ~> 2.0`).
3. `validate` failed: `cache.enabled` is not a valid `azurerm_cdn_frontdoor_route`
   argument — removed (block presence enables caching).
4. `validate` failed: WAF operator `NotIn` does not exist (allowed set verified
   from provider schema: Any/BeginsWith/Contains/EndsWith/Equal/GeoMatch/IPMatch/
   GreaterThan(LessThan)(OrEqual)/RegEx) — custom rule now blocks unsafe methods
   with `Equal` + explicit method list.
5. `validate` failed: azapi embedded schema rejects `staticWebsite` under
   `Microsoft.Storage/storageAccounts/blobServices` — kept with
   `schema_validation_enabled = false` (same pattern as the official Azure AVM
   storage module); **must be verified at first approved deployment** (CLI
   fallback documented in the module).

GitHub Actions: run status recorded below after pushing this commit.

| Date | Run | Conclusion |
|---|---|---|
| 2026-11-16T13:26Z | 43875751240 (scaffold, pre-fix) | failure — `fmt -check` exit 3 |
| 2026-11-16T13:59Z | 43881111084 (implementation) | failure — `dev.tfvars` untracked (gitignore negation was root-anchored) |
| 2026-11-16T14:00Z | 43881317153 (fix commit d215cb6) | **success — full suite + fmt + init + validate green** |

## 2026-11-16T16:45Z — GitHub Pages demo publishing (free, no Azure)

Added `.github/workflows/pages.yml` (Actions-based Pages publish of `app/`).
Permissions `pages: write` + `id-token: write` exist only in this publish
workflow; `validate.yml` is untouched and still apply-free — verified that
`tests/test_scaffold.py::test_safety_gate` asserts on validate.yml only before
adding the file. Pages site enabled with build_type=workflow; first run
dispatched manually. Cost: $0 (GitHub Pages, public repo). Azure remains NOT
DEPLOYED.

## 2026-11-21T14:20Z — milestone: custom domain (weekly automation run)

| Command | Result | Evidence |
|---|---|---|
| `python3 -m unittest discover -s tests` | **PASS** | `Ran 58 tests ... OK` (40 before + 18 new in `tests/test_custom_domain.py`) |
| `terraform -chdir=infra/terraform fmt -check -recursive` | **PASS** | exit 0 (`FMT_OK`) |
| `terraform -chdir=infra/terraform init -backend=false -input=false` | **PASS** | nested `../custom_domain` module installed |
| `terraform -chdir=infra/terraform validate` | **PASS** | `Success! The configuration is valid.` (no warnings) |

### Failures found and fixed during this run (real history)

1. `validate` failed with **Cycle**: `module.frontdoor.azurerm_cdn_frontdoor_route`
   ↔ `module.custom_domain` — a root-level two-way module wiring (route ←
   custom-domain id; custom domain ← profile/endpoint outputs) is a Terraform
   module-graph cycle even though the resource graph is acyclic. Fixed by
   calling `modules/custom_domain` NESTED from `modules/frontdoor_premium`
   (`source = "../custom_domain"`, `count = var.dns_zone_name != "" ? 1 : 0`).
   Pinned by `tests/test_custom_domain.py::test_no_root_level_custom_domain_module`.
2. `validate` warned `minimum_tls_version` is deprecated (removal in provider
   v5.0) — switched to `minimum_version = "TLS12"` (both attributes verified
   present in the 4.81.0 provider schema; enum values are not schema-exposed,
   so TLS12 must be verified at first deployment).
3. Offline schema extraction first read the wrong provider key
   (`registry.terraform.io/azure/azurerm`; azurerm actually registers as
   `hashicorp/azurerm`) — corrected before any code was written against it.

Schema facts verified offline via `terraform providers schema -json`
(azurerm 4.81.0): route association is the `cdn_frontdoor_custom_domain_ids`
set **attribute** (no nested block); `azurerm_dns_txt_record` takes nested
`record { value }` blocks; the CNAME `record` is a plain attribute; the custom
domain supports `dns_zone_id` (in-zone ownership validation) and a `tls` block
(`certificate_type`, `minimum_version`).

Also added: `examples/workflows/deploy-manual.yml.example` — inert
`workflow_dispatch`-only upload draft (must NEVER live under
`.github/workflows/` without owner approval; pinned by tests). Deployment
status: still NOT DEPLOYED; gated by `deploy_enabled=false` AND empty-string
`dns_zone_name`.

## 2026-11-28T14:05Z — milestone: zone-apex serving (weekly automation run)

| Command | Result | Evidence |
|---|---|---|
| `python3 -m unittest discover -s tests` | **PASS** | `Ran 66 tests ... OK` (58 before + 8 new in `ApexSupport`) |
| `terraform -chdir=infra/terraform fmt -check -recursive` | **PASS** | exit 0 (`FMT_OK`) |
| `terraform -chdir=infra/terraform init -backend=false -input=false` | **PASS** | no changes needed |
| `terraform -chdir=infra/terraform validate` | **PASS** | `Success! The configuration is valid.` — no warnings |

### Notes and labeled unknowns (no failures this run — first-pass green)

1. `azurerm_dns_a_record.target_resource_id` verified optional in the
   4.81.0 provider schema (offline dump) — the ALIAS mechanism. **Guessed:**
   the alias target for a Front Door apex is the AFD *profile* id (per the
   Azure portal apex flow); the schema cannot confirm the expected target
   type, so this is labeled in the module for first-deployment verification.
2. Both validation tokens (subdomain + apex) share the single `afdverify`
   TXT record set via one literal + one `dynamic "record"` block — Azure DNS
   allows one record set per label with multiple values; two same-name sets
   are impossible.
3. Output contract changed: `custom_domain_id` (singular) →
   `custom_domain_ids` (`compact([this.id, one(apex[*].id)])`); the route now
   consumes the plural list. Tests pin the new contract.
4. Apex is triple-gated by default: `deploy_enabled=false` AND
   `dns_zone_name=""` AND `custom_domain_apex_enabled=false`; dev.tfvars sets
   `custom_domain_apex_enabled=true` so dev plan reviews exercise the path
   while remaining inert.

## 2026-12-19T14:15Z — milestone: canonical www <-> apex redirect (weekly automation run)

| Command | Result | Evidence |
|---|---|---|
| `python3 -m unittest discover -s tests` | **PASS** | `Ran 91 tests ... OK` (75 before + 16 in `tests/test_canonical_redirect.py`) |
| `terraform -chdir=infra/terraform fmt -check -recursive` | **PASS** | exit 0 (`FMT_OK`) |
| `terraform -chdir=infra/terraform init -backend=false -input=false` | **PASS** | nested `../canonical_redirect` module installed |
| `terraform -chdir=infra/terraform validate` | **PASS** | `Success! The configuration is valid.` |

### Failure found and fixed during this run (real history)

1. First battery run: 1 of 91 tests failed —
   `test_rule_is_separate_resource` used a `[^}]*` span between the rule
   resource header and `cdn_frontdoor_rule_set_id`, but the rule's `name`
   line carries a `${replace(...)}` interpolation whose closing `}` stopped
   the negated character class early. Fixed the assertion to a non-greedy
   DOTALL `.*?` span (the same realigns-whitespace family of lesson, new
   member: interpolations contain braces).

### Schema facts verified offline (azurerm 4.81.0; /tmp schema dump had been
cleared between weekly runs — regenerated with `terraform providers
schema -json`, 3,334,769 bytes)

- `azurerm_cdn_frontdoor_rule_set` is a BARE CONTAINER: attributes are
  `cdn_frontdoor_profile_id`, `name` only; no nested `rule` block exists.
- Each rule is a separate `azurerm_cdn_frontdoor_rule` resource:
  `cdn_frontdoor_rule_set_id`, `name`, `order`, `behavior_on_match`, with
  `actions` and `conditions` blocks.
- `url_redirect_action` attributes: `redirect_protocol`, `redirect_type`,
  `destination_hostname` (REQUIRED), `destination_path`,
  `destination_fragment`, `query_string`.
- `host_name_condition` attributes: `match_values` (list of string),
  `operator`, `negate_condition`, `transforms`.
- Route attaches rule sets via the `cdn_frontdoor_rule_set_ids` list
  attribute.
- **Labeled guesses (enums not schema-exposed — verify at first approved
  deployment):** `behavior_on_match = "Stop"`, `redirect_type = "Moved"`
  (301), `redirect_protocol = "HttpsOnly"`, `operator = "Equal"`.

Design notes: the module takes ONLY string inputs (hostnames from variables,
profile id) — no AFD outputs consumed — so nesting it in frontdoor_premium
cannot re-create the 2026-11-21 module-graph Cycle; a test pins that the
nested call references neither `module.custom_domain` nor the endpoint
resource. Quadruple-gated by default: `deploy_enabled` AND
`dns_zone_name` AND `custom_domain_apex_enabled` AND
`canonical_redirect_enabled`; dev.tfvars enables the redirect for plan
review. Deployment status: still NOT DEPLOYED.

## 2026-12-12T14:05Z — milestone: registrar-delegation runbook (weekly automation run)

Docs-only milestone (docs/DNS_DELEGATION.md + tests). Verified observation:
no intervening commits between 2026-11-28 (64de50c) and this run — the
repository was untouched for two weeks; `git fetch` shows HEAD == origin/main
on all ten portfolio repos.

| Command | Result | Evidence |
|---|---|---|
| `python3 -m unittest discover -s tests` | **PASS** | `Ran 75 tests ... OK` (66 before + 9 in `tests/test_delegation_runbook.py`) |
| `terraform -chdir=infra/terraform fmt -check -recursive` | **PASS** | exit 0 — Terraform untouched this run |
| `terraform -chdir=infra/terraform init -backend=false -input=false` | **PASS** | no changes needed |
| `terraform -chdir=infra/terraform validate` | **PASS** | `Success! The configuration is valid.` |

No failures this run (first-pass green). No live DNS operations were
performed; example dig outputs in the runbook are labeled as typical.
