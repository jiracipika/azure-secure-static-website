"""Registrar-delegation runbook assertions.

The runbook (docs/DNS_DELEGATION.md) is an operational document, but it is
still a control surface: it must keep documenting the steps that make the
custom-domain path safe to operate. Regex-based for the usual reason —
reflowing docs (and `terraform fmt` on anything quoted) rots exact strings.
"""

from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
DOTALL = re.DOTALL


class DelegationRunbook(unittest.TestCase):
    def setUp(self):
        self.src = (ROOT / "docs" / "DNS_DELEGATION.md").read_text()

    def test_runbook_exists_and_declares_offline_status(self):
        self.assertRegex(
            self.src,
            r"offline documentation — no live DNS operations were performed",
        )

    def test_save_original_ns_before_switching(self):
        self.assertRegex(
            self.src,
            re.compile(
                r"Save the registrar's current NS set.*?rollback anchor",
                DOTALL,
            ),
        )

    def test_uses_module_output_for_name_servers(self):
        self.assertRegex(self.src, r"terraform.*?output dns_zone_name_servers")

    def test_dig_ns_verification_step(self):
        self.assertRegex(self.src, r"dig NS <your-domain> \+short")

    def test_documents_ttl_patience(self):
        self.assertRegex(self.src, r"up to 48 hours")

    def test_apex_alias_delegation_interaction(self):
        self.assertRegex(
            self.src,
            re.compile(r"ALIAS.*?resolves like a CNAME.*?zone root", DOTALL),
        )

    def test_external_provider_path_uses_validation_token(self):
        self.assertRegex(self.src, r"validation_token")

    def test_troubleshooting_prioritizes_delegation(self):
        self.assertRegex(
            self.src,
            re.compile(
                r"Troubleshooting matrix.*?dig NS.*?Fix delegation",
                DOTALL,
            ),
        )

    def test_rollback_section_present(self):
        self.assertRegex(self.src, r"Rollback")
