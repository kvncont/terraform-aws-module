# terraform-aws-module

This repository serves as a template for creating reusable and modular Terraform configurations for AWS. It provides a structured approach to manage infrastructure as code, enabling consistency, scalability, and best practices.

## PCI DSS 4.0 Compliance

This module includes **optional** PCI DSS 4.0 compliance controls for AWS. Set `enabled_pci = true` to activate them.

When enabled, the module enforces:

| PCI DSS 4.0 Requirement | Control |
|---|---|
| Req 1 – Network Security | Block unrestricted ingress; enable VPC Flow Logs |
| Req 3 – Protect Stored Data | Encryption at rest with a customer-managed KMS key (CMK) |
| Req 4 – Protect Data in Transit | TLS 1.2+ enforced; minimum version `TLSv1.2_2021` |
| Req 6 – Secure Development | AWS Security Hub with PCI DSS standard enabled |
| Req 7 – Restrict Access | Block all public access on supported resources |
| Req 8 – Identify & Authenticate | MFA Delete enabled; IAM password policy hardened |
| Req 10 – Log & Monitor | Access and activity logging; minimum 365-day retention |
| Req 11 – Test Security | Amazon GuardDuty threat detection enabled |
| Req 12 – Security Policy | PCI traceability tags applied to every resource |

### Usage

**PCI DSS 4.0 enabled:**

```hcl
module "my_module" {
  source = "github.com/kvncont/tpl-aws-terraform-module.git?ref=<version>"

  enabled_pci     = true
  pci_kms_key_arn = "arn:aws:kms:us-east-1:123456789012:key/mrk-xxxxxxxx"

  tags = {
    Environment = "production"
    Team        = "platform"
  }
}
```

**Standard deployment (PCI DSS disabled):**

```hcl
module "my_module" {
  source = "github.com/kvncont/tpl-aws-terraform-module.git?ref=<version>"

  enabled_pci = false

  tags = {
    Environment = "development"
  }
}
```

### PCI DSS Variables

| Variable | Type | Default | Description |
|---|---|---|---|
| `enabled_pci` | `bool` | `false` | Master switch. Activates all PCI DSS 4.0 controls. |
| `pci_kms_key_arn` | `string` | `null` | **Required when `enabled_pci = true`.** Customer-managed KMS key ARN (Req 3.5). |
| `pci_enforce_tls` | `bool` | `true` | Enforce TLS in transit (Req 4.2). |
| `pci_minimum_tls_version` | `string` | `TLSv1.2_2021` | Minimum TLS version (`TLSv1.2_2019` or `TLSv1.2_2021`) (Req 4.2). |
| `pci_enable_logging` | `bool` | `true` | Enable access/activity logging (Req 10.2). |
| `pci_log_retention_days` | `number` | `365` | Log retention in days. Minimum 365 when PCI is on (Req 10.7). |
| `pci_cloudtrail_arn` | `string` | `null` | Existing CloudTrail trail ARN (Req 10.2). |
| `pci_enable_mfa_delete` | `bool` | `true` | Require MFA for destructive actions (Req 8.4). |
| `pci_deny_public_access` | `bool` | `true` | Block all public access (Req 1.3 / 7). |
| `pci_enable_guardduty` | `bool` | `true` | Enable Amazon GuardDuty (Req 11.5). |
| `pci_enable_security_hub` | `bool` | `true` | Enable AWS Security Hub PCI DSS standard (Req 6.3 / 11). |
| `pci_environment` | `string` | `in-scope` | PCI scope tag: `in-scope` or `out-of-scope` (Req 12.5.2). |
| `pci_data_classification` | `string` | `cardholder-data` | Data classification tag (Req 3.2). |
| `tags` | `map(string)` | `{}` | Additional tags merged with PCI DSS tags. |

### PCI DSS Outputs

| Output | Description |
|---|---|
| `pci_enabled` | Whether PCI DSS 4.0 controls are active. |
| `pci_tags` | PCI DSS 4.0 tags applied to all resources. |
| `merged_tags` | Final merged tags (user-supplied + PCI DSS). |

### Pre-built Locals for Resource Configuration

The module exposes pre-computed `local.*` maps for common AWS resource types:

| Local | Usage |
|---|---|
| `local.s3_pci_config` | S3 encryption, versioning, public-access block, MFA Delete |
| `local.rds_pci_config` | RDS encryption, multi-AZ, backup retention, TLS CA cert |
| `local.eks_pci_config` | EKS secrets encryption, control-plane logging, private endpoint |
| `local.alb_pci_config` | ALB SSL policy, drop invalid headers, deletion protection |
| `local.cloudfront_pci_config` | CloudFront TLS version, HTTPS-only |
| `local.iam_pci_config` | IAM password policy, MFA enforcement |
| `local.network_pci_config` | VPC Flow Logs, security-group ingress restrictions |
| `local.merged_tags` | Merged tags to pass to every `tags` argument |
