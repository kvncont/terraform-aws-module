# ─────────────────────────────────────────────────────────────────────────────
# Example A – PCI DSS 4.0 ENABLED
# Pass enabled_pci = true and supply a customer-managed KMS key ARN to activate
# all PCI DSS 4.0 compliance controls.
# ─────────────────────────────────────────────────────────────────────────────
module "example_pci_enabled" {
  source = "../.."

  # ── PCI DSS 4.0 controls ──────────────────────────────────────────────────
  enabled_pci     = true
  pci_kms_key_arn = var.kms_key_arn # Required when enabled_pci = true

  # Optional overrides (defaults shown)
  pci_enforce_tls         = true
  pci_minimum_tls_version = "TLSv1.2_2021"
  pci_enable_logging      = true
  pci_log_retention_days  = 365
  pci_enable_mfa_delete   = true
  pci_deny_public_access  = true
  pci_enable_guardduty    = true
  pci_enable_security_hub = true
  pci_environment         = "in-scope"
  pci_data_classification = "cardholder-data"

  tags = {
    Environment = "production"
    Team        = "platform"
  }
}

# ─────────────────────────────────────────────────────────────────────────────
# Example B – PCI DSS 4.0 DISABLED (standard deployment)
# ─────────────────────────────────────────────────────────────────────────────
module "example_pci_disabled" {
  source = "../.."

  enabled_pci = false # default – no PCI DSS controls are applied

  tags = {
    Environment = "development"
    Team        = "platform"
  }
}