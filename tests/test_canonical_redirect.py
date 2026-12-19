"""Canonical-redirect milestone assertions.

Pins the www <-> apex 301 redirect: an AFD rule set + one rule, attached to
the route. Regex-based as always (terraform fmt realigns whitespace).

Schema facts verified offline (azurerm 4.81.0, providers schema -json):
azurerm_cdn_frontdoor_rule_set is a BARE CONTAINER (profile id + name only);
each rule is a separate azurerm_cdn_frontdoor_rule resource. The rule's
enums (redirect_type/redirect_protocol/operator/behavior_on_match) are NOT
schema-exposed — values are labeled for first-deployment verification.
"""

from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
TF = ROOT / "infra" / "terraform"
DOTALL = re.DOTALL


def read(rel: str) -> str:
    return (TF / rel).read_text()


class CanonicalRedirectModule(unittest.TestCase):
    def setUp(self):
        self.src = read("modules/canonical_redirect/main.tf")

    def test_module_declares_azurerm_provider(self):
        self.assertRegex(
            read("modules/canonical_redirect/versions.tf"),
            r'source\s*=\s*"hashicorp/azurerm"',
        )

    def test_rule_set_is_bare_container(self):
        # azurerm 4.x: the rule set resource carries profile + name only.
        self.assertRegex(
            self.src,
            re.compile(
                r'resource\s+"azurerm_cdn_frontdoor_rule_set"\s+"this"\s*\{[^}]*'
                r'cdn_frontdoor_profile_id\s*=\s*var\.frontdoor_profile_id',
                DOTALL,
            ),
        )

    def test_rule_is_separate_resource(self):
        # Non-greedy DOTALL, not [^}]*: the rule's name line carries a
        # ${replace(...)} interpolation whose closing brace would stop a
        # negated character class early.
        self.assertRegex(
            self.src,
            re.compile(
                r'resource\s+"azurerm_cdn_frontdoor_rule"\s+"canonical"\s*\{.*?'
                r"cdn_frontdoor_rule_set_id\s*=\s*azurerm_cdn_frontdoor_rule_set\.this\.id",
                DOTALL,
            ),
        )

    def test_rule_stops_after_match(self):
        self.assertRegex(self.src, r'behavior_on_match\s*=\s*"Stop"')

    def test_redirect_is_301(self):
        self.assertRegex(self.src, r'redirect_type\s*=\s*"Moved"')

    def test_redirect_is_https_only(self):
        self.assertRegex(self.src, r'redirect_protocol\s*=\s*"HttpsOnly"')

    def test_destination_is_canonical_fqdn(self):
        self.assertRegex(
            self.src,
            r"destination_hostname\s*=\s*local\.canonical_fqdn",
        )

    def test_condition_matches_non_canonical_host(self):
        self.assertRegex(
            self.src,
            re.compile(
                r"host_name_condition\s*\{[^}]*match_values\s*=\s*"
                r"\[local\.redirect_from_fqdn\]",
                DOTALL,
            ),
        )

    def test_locals_compose_both_hostnames(self):
        self.assertRegex(
            self.src,
            re.compile(
                r'www_hostname\s*=\s*"\$\{var\.subdomain\}\.\$\{var\.dns_zone_name\}"',
                DOTALL,
            ),
        )
        self.assertRegex(self.src, r"apex_hostname\s*=\s*var\.dns_zone_name")

    def test_canonical_host_validated(self):
        self.assertRegex(
            read("modules/canonical_redirect/variables.tf"),
            re.compile(
                r'validation\s*\{[^}]*contains\(\["www",\s*"apex"\],\s*var\.canonical_host\)',
                DOTALL,
            ),
        )


class RouteAndGating(unittest.TestCase):
    """Attachment and the (now quadruple) gate keep the feature inert."""

    def test_route_consumes_rule_set_ids(self):
        self.assertRegex(
            read("modules/frontdoor_premium/main.tf"),
            r"cdn_frontdoor_rule_set_ids\s*=\s*one\(module\.canonical_redirect\[\*\]\.rule_set_id\)",
        )

    def test_nested_module_requires_both_domains(self):
        self.assertRegex(
            read("modules/frontdoor_premium/main.tf"),
            re.compile(
                r'module\s+"canonical_redirect"\s*\{[^}]*count\s*=\s*'
                r'var\.dns_zone_name\s*!=\s*""\s*&&\s*'
                r"var\.custom_domain_apex_enabled\s*&&\s*"
                r"var\.canonical_redirect_enabled",
                DOTALL,
            ),
        )

    def test_nested_module_takes_no_afd_outputs(self):
        # String inputs only: keeps the module graph acyclic (Cycle, 2026-11-21).
        call = re.search(
            r'module\s+"canonical_redirect"\s*\{(.*?)\n\}',
            read("modules/frontdoor_premium/main.tf"),
            DOTALL,
        ).group(1)
        self.assertNotIn("module.custom_domain", call)
        self.assertNotIn("azurerm_cdn_frontdoor_endpoint", call)

    def test_root_passes_both_flags(self):
        root = read("main.tf")
        self.assertRegex(root, r"canonical_redirect_enabled\s*=\s*var\.canonical_redirect_enabled")
        self.assertRegex(root, r"canonical_host\s*=\s*var\.canonical_host")

    def test_redirect_disabled_by_default(self):
        self.assertRegex(
            read("variables.tf"),
            r'"canonical_redirect_enabled"\s*\{[^}]*default\s*=\s*false',
        )

    def test_output_gated(self):
        self.assertRegex(
            read("outputs.tf"),
            r'output\s+"canonical_redirect_target"[^}]*one\(module\.frontdoor\[\*\]\.canonical_redirect_target\)',
        )
