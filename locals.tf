# ─────────────────────────────────────────────────────────────────────────────
# PCI DSS 4.0 – Computed locals
#
# All compliance-driven settings are derived here so that every resource in the
# module can simply reference local.<setting> without repeating conditional
# logic throughout the codebase.
# ─────────────────────────────────────────────────────────────────────────────

locals {
  # ─── Encryption (PCI DSS Req 3 & 4) ───────────────────────────────────────

  # When PCI mode is on, encryption at rest is mandatory.
  encryption_enabled = var.enabled_pci ? true : false

  # KMS key to use for encryption. Null when PCI is disabled (resources may
  # fall back to AWS-managed keys).
  kms_key_arn = var.enabled_pci ? var.pci_kms_key_arn : null

  # Enforce TLS in-transit only when PCI mode is active.
  enforce_tls         = var.enabled_pci ? var.pci_enforce_tls : false
  minimum_tls_version = var.enabled_pci ? var.pci_minimum_tls_version : "TLSv1.2_2021"

  # ─── Logging & Monitoring (PCI DSS Req 10) ────────────────────────────────

  logging_enabled    = var.enabled_pci ? var.pci_enable_logging : false
  log_retention_days = var.enabled_pci ? var.pci_log_retention_days : 90

  # ─── Access Control (PCI DSS Req 7 & 8) ──────────────────────────────────

  mfa_delete_enabled  = var.enabled_pci ? var.pci_enable_mfa_delete : false
  deny_public_access  = var.enabled_pci ? var.pci_deny_public_access : false

  # ─── Vulnerability & Threat Detection (PCI DSS Req 6 & 11) ───────────────

  guardduty_enabled    = var.enabled_pci ? var.pci_enable_guardduty : false
  security_hub_enabled = var.enabled_pci ? var.pci_enable_security_hub : false

  # ─── Resource Tagging (PCI DSS Req 12.5.2) ────────────────────────────────
  # PCI-specific tags are merged with any caller-supplied tags so that every
  # resource in scope is discoverable and auditable.

  pci_tags = var.enabled_pci ? {
    "pci-dss-version"     = "4.0"
    "pci-environment"     = var.pci_environment
    "pci-data-class"      = var.pci_data_classification
    "pci-encryption"      = "enabled"
    "pci-logging"         = local.logging_enabled ? "enabled" : "disabled"
    "pci-mfa-delete"      = local.mfa_delete_enabled ? "enabled" : "disabled"
    "pci-public-access"   = local.deny_public_access ? "blocked" : "allowed"
    "pci-guardduty"       = local.guardduty_enabled ? "enabled" : "disabled"
    "pci-security-hub"    = local.security_hub_enabled ? "enabled" : "disabled"
  } : {}

  # Final merged tags — use this in every resource's `tags` argument.
  merged_tags = merge(var.tags, local.pci_tags)

  # ─── S3-specific PCI DSS settings (Req 3, 4, 7) ──────────────────────────

  s3_pci_config = {
    server_side_encryption_algorithm = local.encryption_enabled ? "aws:kms" : "AES256"
    kms_master_key_id                = local.kms_key_arn
    block_public_acls                = local.deny_public_access
    block_public_policy              = local.deny_public_access
    ignore_public_acls               = local.deny_public_access
    restrict_public_buckets          = local.deny_public_access
    versioning_enabled               = var.enabled_pci ? true : false
    mfa_delete                       = local.mfa_delete_enabled ? "Enabled" : "Disabled"
    logging_enabled                  = local.logging_enabled
  }

  # ─── RDS-specific PCI DSS settings (Req 3, 4, 10) ────────────────────────

  rds_pci_config = {
    storage_encrypted        = local.encryption_enabled
    kms_key_id               = local.kms_key_arn
    deletion_protection      = var.enabled_pci ? true : false
    backup_retention_period  = var.enabled_pci ? 35 : 7
    enabled_cloudwatch_logs  = local.logging_enabled ? ["audit", "error", "general", "slowquery"] : []
    ca_cert_identifier       = var.enabled_pci ? "rds-ca-rsa4096-g1" : null
    multi_az                 = var.enabled_pci ? true : false
    auto_minor_version_upgrade = var.enabled_pci ? true : false
    publicly_accessible      = var.enabled_pci ? false : null
  }

  # ─── EKS-specific PCI DSS settings (Req 2, 6, 7, 10) ─────────────────────

  eks_pci_config = {
    secrets_encryption_key_arn    = local.kms_key_arn
    cluster_log_types             = local.logging_enabled ? ["api", "audit", "authenticator", "controllerManager", "scheduler"] : []
    endpoint_public_access        = var.enabled_pci ? false : true
    endpoint_private_access       = var.enabled_pci ? true : false
  }

  # ─── ALB / CloudFront – TLS policy (Req 4.2) ──────────────────────────────

  alb_pci_config = {
    ssl_policy        = var.enabled_pci ? "ELBSecurityPolicy-TLS13-1-2-2021-06" : "ELBSecurityPolicy-2016-08"
    drop_invalid_headers = var.enabled_pci ? true : false
    deletion_protection  = var.enabled_pci ? true : false
  }

  cloudfront_pci_config = {
    minimum_protocol_version = local.minimum_tls_version
    ssl_support_method       = var.enabled_pci ? "sni-only" : "sni-only"
    https_only               = var.enabled_pci ? true : false
  }

  # ─── IAM – Least-privilege baseline (Req 7 & 8) ──────────────────────────

  iam_pci_config = {
    # Deny iam:* and s3:DeleteObject unless MFA is present.
    require_mfa_for_sensitive_actions = var.enabled_pci ? true : false
    # Enforce IAM password policy minimums defined in PCI DSS Req 8.3.
    password_minimum_length          = var.enabled_pci ? 12 : 8
    password_require_uppercase       = var.enabled_pci ? true : false
    password_require_lowercase       = var.enabled_pci ? true : false
    password_require_numbers         = var.enabled_pci ? true : false
    password_require_symbols         = var.enabled_pci ? true : false
    password_max_age_days            = var.enabled_pci ? 90 : 0
    password_reuse_prevention        = var.enabled_pci ? 12 : 0
  }

  # ─── Network (VPC / Security Groups) – Req 1 ──────────────────────────────

  network_pci_config = {
    # Deny 0.0.0.0/0 ingress rules on security groups.
    deny_unrestricted_ingress = var.enabled_pci ? true : false
    # Require VPC Flow Logs to be enabled.
    enable_flow_logs          = var.enabled_pci ? true : false
    flow_logs_retention_days  = var.enabled_pci ? local.log_retention_days : 14
  }
}
