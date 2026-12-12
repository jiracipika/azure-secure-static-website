# Registrar-delegation runbook (Azure DNS zone for the custom domain)

Status: **offline documentation — no live DNS operations were performed.**
Every command below is the exact procedure to run at an approved deployment;
example outputs shown are typical and labeled as such.

## What delegation is

A bought domain answers from the registrar's default name servers until the
parent zone (the TLD) is told to resolve it from YOUR name servers. Nothing
this repository creates — zone, `afdverify` TXT, CNAME, apex ALIAS, custom
domains, certificates — is reachable by the public resolver hierarchy until
delegation lands. Domain validation and managed-certificate issuance for the
apex depend on it.

## Prerequisites

- An approved deployment (`deploy_enabled = true` with a real
  `dns_zone_name`) — until then `terraform output` yields nulls and there is
  nothing to delegate.
- A domain purchased at a registrar whose NS records you can edit.
- `dig` (any machine) or an equivalent lookup tool.

## Procedure

1. **Save the registrar's current NS set (rollback anchor).** Before touching
   anything, record the existing name servers exactly as shown:
   `dig NS <your-domain> +short` — paste the output into this file's git
   history (a commit in a private notes location) or your password manager.
2. **Read the zone's assigned name servers:**
   `terraform -chdir=infra/terraform output dns_zone_name_servers`
   — the module assigns them at zone creation; there is no way to choose them.
3. **Replace the NS set at the registrar** with the full list from step 2.
   Exact hostnames; do not add or drop entries; trailing-dot differences are
   usually tolerated but don't rely on that.
4. **Wait out the TTL.** Parent-zone NS TTLs are commonly up to 48 hours
   (often minutes in practice). There is nothing to speed up from your side.
5. **Verify delegation:**
   ```sh
   dig NS <your-domain> +short          # must list only the Azure name servers
   dig SOA <your-domain> +short         # mname must be one of them
   dig afdverify.<your-domain> TXT +short  # the ownership token answers
   ```
6. **Verify serving records** (typical outputs, labeled):
   ```sh
   dig www.<your-domain> +short   # CNAME chain to the <endpoint>.z01.azurefd.net host
   dig A <your-domain> +short     # Front Door edge IPs — only when apex serving (enable_apex) is on
   ```

## How apex ALIAS interacts with delegation

The apex `azurerm_dns_a_record` (`enable_apex`) is an ALIAS record: it
resolves like a CNAME but sits legally at the zone root (a root cannot be a
CNAME, RFC 1912). It answers ONLY from the Azure-hosted zone, so before
delegation lands it resolves to nothing anywhere. Order of events: delegation
→ `afdverify` TXT answers → Front Door validates ownership (automatic via the
in-zone `dns_zone_id` wiring) → managed certificate issues for the apex →
apex traffic flows. Certificate stuck in "Submitting"/Pending almost always
means step 5's first command doesn't show the Azure name servers yet.

## If DNS must stay at an external provider

This module assumes the zone lives in the Azure DNS zone it creates (the
`dns_zone_id` wiring is what makes validation automatic). For a domain whose
DNS stays at an external provider, use the module's `validation_token` output
and create the `afdverify` TXT record manually there; the rest of the
procedure is unchanged. This path is documentation-only — the module does not
manage external records.

## Troubleshooting matrix

| Symptom | First check | Then |
|---|---|---|
| Domain validation stuck / token mismatch | `dig NS <zone> +short` — Azure name servers? | Fix delegation; wait TTL; re-check |
| Managed certificate "Submitting" forever | `dig afdverify.<zone> TXT +short` answers? | Same as above; ownership must resolve first |
| `www` resolves, apex does not | `custom_domain_apex_enabled = true` in the tfvars? | Apex is a separate gate; flip only with owner approval |
| Everything works from one network, not another | Resolvers cache the old NS set | Wait the full TTL; don't "fix" anything else |

## Rollback

Replace the registrar's NS records with the set saved in step 1. The old TTL
applies again (up to 48 h). Azure resources are unaffected — the zone and its
records simply stop being referenced by the public hierarchy. Teardown of the
Azure side itself follows docs/TEARDOWN.md and requires the same explicit
owner authorization as deployment.
