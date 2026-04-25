# ─────────────────────────────────────────────────────────────────────────────
# PCI DSS 4.0 – Optional compliance controls
# When enabled_pci = true every resource created by this module MUST meet the
# PCI DSS 4.0 requirements described in locals.tf.
# ─────────────────────────────────────────────────────────────────────────────

variable "enabled_pci" {
  description = "When true, enforces PCI DSS 4.0 compliance controls on all resources managed by this module."
  type        = bool
  default     = false
}

# ─────────────────────────────────────────────────────────────────────────────
# PCI DSS – Encryption (Requirement 3 & 4)
# ─────────────────────────────────────────────────────────────────────────────

variable "pci_kms_key_arn" {
  description = <<-EOT
    (PCI DSS Req 3.5) ARN of a customer-managed KMS key used to encrypt data at
    rest. Required when enabled_pci = true; ignored otherwise.
  EOT
  type        = string
  default     = null

  validation {
    condition = (
      var.enabled_pci == false ||
      (var.pci_kms_key_arn != null && can(regex("^arn:aws[a-z-]*:kms:", var.pci_kms_key_arn)))
    )
    error_message = "pci_kms_key_arn must be a valid KMS key ARN when enabled_pci = true."
  }
}

variable "pci_enforce_tls" {
  description = <<-EOT
    (PCI DSS Req 4.2) Enforce TLS 1.2+ for all data in transit.
    Defaults to true when enabled_pci = true.
  EOT
  type        = bool
  default     = true
}

variable "pci_minimum_tls_version" {
  description = <<-EOT
    (PCI DSS Req 4.2) Minimum TLS protocol version to accept.
    Allowed values: TLSv1.2_2019, TLSv1.2_2021.
  EOT
  type        = string
  default     = "TLSv1.2_2021"

  validation {
    condition     = contains(["TLSv1.2_2019", "TLSv1.2_2021"], var.pci_minimum_tls_version)
    error_message = "pci_minimum_tls_version must be TLSv1.2_2019 or TLSv1.2_2021."
  }
}

# ─────────────────────────────────────────────────────────────────────────────
# PCI DSS – Logging & Monitoring (Requirement 10)
# ─────────────────────────────────────────────────────────────────────────────

variable "pci_enable_logging" {
  description = <<-EOT
    (PCI DSS Req 10.2) Enable access and activity logging for all resources.
    Defaults to true when enabled_pci = true.
  EOT
  type        = bool
  default     = true
}

variable "pci_log_retention_days" {
  description = <<-EOT
    (PCI DSS Req 10.7) Number of days to retain logs. PCI DSS 4.0 requires at
    least 12 months of log availability (3 months immediately accessible).
    Minimum accepted value: 365.
  EOT
  type        = number
  default     = 365

  validation {
    condition = (
      var.enabled_pci == false ||
      var.pci_log_retention_days >= 365
    )
    error_message = "pci_log_retention_days must be >= 365 when enabled_pci = true (PCI DSS Req 10.7)."
  }
}

variable "pci_cloudtrail_arn" {
  description = <<-EOT
    (PCI DSS Req 10.2) ARN of an existing CloudTrail trail. When provided the
    module will use this trail for audit logging instead of creating a new one.
  EOT
  type        = string
  default     = null
}

# ─────────────────────────────────────────────────────────────────────────────
# PCI DSS – Access Control (Requirement 7 & 8)
# ─────────────────────────────────────────────────────────────────────────────

variable "pci_enable_mfa_delete" {
  description = <<-EOT
    (PCI DSS Req 8.4) Require MFA for destructive actions (e.g. S3 MFA Delete).
    Defaults to true when enabled_pci = true.
  EOT
  type        = bool
  default     = true
}

variable "pci_deny_public_access" {
  description = <<-EOT
    (PCI DSS Req 1.3 / 7) Block all public access to resources that support it
    (e.g. S3 Block Public Access). Defaults to true when enabled_pci = true.
  EOT
  type        = bool
  default     = true
}

# ─────────────────────────────────────────────────────────────────────────────
# PCI DSS – Vulnerability Management (Requirement 6 & 11)
# ─────────────────────────────────────────────────────────────────────────────

variable "pci_enable_guardduty" {
  description = <<-EOT
    (PCI DSS Req 11.5) Enable Amazon GuardDuty threat detection.
    Defaults to true when enabled_pci = true.
  EOT
  type        = bool
  default     = true
}

variable "pci_enable_security_hub" {
  description = <<-EOT
    (PCI DSS Req 6.3 / 11) Enable AWS Security Hub with the PCI DSS standard.
    Defaults to true when enabled_pci = true.
  EOT
  type        = bool
  default     = true
}

# ─────────────────────────────────────────────────────────────────────────────
# PCI DSS – Tagging (traceability across the cardholder data environment)
# ─────────────────────────────────────────────────────────────────────────────

variable "pci_environment" {
  description = <<-EOT
    (PCI DSS Req 12.5.2) Identifies whether the resource is in scope for PCI DSS.
    Allowed values: in-scope, out-of-scope.
  EOT
  type        = string
  default     = "in-scope"

  validation {
    condition     = contains(["in-scope", "out-of-scope"], var.pci_environment)
    error_message = "pci_environment must be 'in-scope' or 'out-of-scope'."
  }
}

variable "pci_data_classification" {
  description = <<-EOT
    (PCI DSS Req 3.2) Data classification label applied as a resource tag.
    Common values: cardholder-data, sensitive-authentication-data, non-cardholder-data.
  EOT
  type        = string
  default     = "cardholder-data"
}

variable "tags" {
  description = "Additional tags to apply to all resources. PCI DSS tags are merged automatically when enabled_pci = true."
  type        = map(string)
  default     = {}
}
