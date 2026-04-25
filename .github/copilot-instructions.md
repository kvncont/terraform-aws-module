# Copilot Custom Instructions – PCI DSS 4.0 Terraform Module Standards

## Overview

These instructions guide GitHub Copilot when generating or suggesting Terraform code in this repository. They establish the conventions and security controls required to optionally comply with **PCI DSS 4.0** (Payment Card Industry Data Security Standard version 4.0).

PCI DSS compliance is **opt-in**. Every module must expose an `enable_pci` variable (default `false`). When set to `true`, Copilot must apply all PCI-relevant controls described below. When `false`, standard best-practice Terraform code is produced without the additional PCI constraints.

---

## 1. `enable_pci` Variable Convention

Every Terraform module **must** declare the following variable:

```hcl
variable "enable_pci" {
  description = "When true, enforces PCI DSS 4.0 controls on all resources created by this module."
  type        = bool
  default     = false
}
```

Use this variable as a feature flag to conditionally enable PCI controls:

```hcl
# Example: conditional encryption key deletion window
deletion_window_in_days = var.enable_pci ? 30 : 7
```

---

## 2. General Terraform Coding Standards

- Always pin provider versions with `~>` (pessimistic constraint operator).
- Always pin the Terraform binary version with `required_version`.
- Use `locals` to avoid repeating computed values.
- Tag every taggable resource with at least: `Environment`, `Owner`, `ManagedBy = "terraform"`.
- When `enable_pci = true`, add the tag `Compliance = "PCI-DSS-4.0"` to every taggable resource.
- Never hard-code secrets, passwords, or access keys in `.tf` files; use AWS Secrets Manager, SSM Parameter Store, or a `sensitive` variable.

---

## 3. PCI DSS 4.0 Controls by Domain

The following controls are applied **only when `enable_pci = true`** unless otherwise noted.

### 3.1 Network Security (Requirements 1 & 2)

| Control | Terraform Guidance |
|---|---|
| Default deny on Security Groups | All `aws_security_group` rules must default to deny-all ingress/egress; allow only explicitly required ports. |
| No public ingress on sensitive ports | Do not allow `0.0.0.0/0` or `::/0` on ports 22, 3389, 1433, 3306, 5432, 6379, 27017. |
| Network segmentation | Place cardholder data environment (CDE) resources in dedicated private subnets. |
| VPC Flow Logs | Enable `aws_flow_log` for every VPC; send logs to CloudWatch Logs or S3 with 90-day retention minimum. |
| WAF | Attach `aws_wafv2_web_acl` to any public-facing ALB or API Gateway. |

```hcl
resource "aws_flow_log" "this" {
  count           = var.enable_pci ? 1 : 0
  vpc_id          = var.vpc_id
  traffic_type    = "ALL"
  iam_role_arn    = aws_iam_role.flow_log[0].arn
  log_destination = aws_cloudwatch_log_group.flow_log[0].arn
}
```

### 3.2 Data Protection (Requirements 3 & 4)

| Control | Terraform Guidance |
|---|---|
| Encryption at rest | All storage (S3, EBS, RDS, DynamoDB, ElastiCache, Redshift, EFS) must use CMK (`aws_kms_key`), not AWS-managed keys. |
| KMS key rotation | Set `enable_key_rotation = true` on every `aws_kms_key`. |
| KMS key deletion window | Use a minimum of 30 days (`deletion_window_in_days = 30`). |
| S3 bucket encryption | Enforce `aws_s3_bucket_server_side_encryption_configuration` with AES-256 or `aws-kms`. |
| S3 public access | Always set `aws_s3_bucket_public_access_block` with all four flags set to `true`. |
| RDS encryption | Set `storage_encrypted = true` and supply a `kms_key_id`. |
| TLS in transit | Enforce HTTPS/TLS 1.2+ on all load balancers; set `ssl_policy = "ELBSecurityPolicy-TLS13-1-2-2021-06"` (or newer). |
| Secrets management | Use `aws_secretsmanager_secret` or `aws_ssm_parameter` (SecureString); never `aws_db_instance.password` as a plain variable. |

```hcl
resource "aws_kms_key" "this" {
  count                   = var.enable_pci ? 1 : 0
  description             = "CMK for ${var.name} – PCI DSS 4.0"
  enable_key_rotation     = true
  deletion_window_in_days = 30

  tags = {
    Compliance = "PCI-DSS-4.0"
  }
}
```

### 3.3 Access Control (Requirements 7 & 8)

| Control | Terraform Guidance |
|---|---|
| Least privilege IAM | IAM policies must not use `"*"` as `Action` or `Resource` in the same statement. Use specific ARNs and actions. |
| No inline policies | Use `aws_iam_policy` (managed) instead of `aws_iam_role_policy` (inline). |
| MFA enforcement | Attach an IAM policy that denies all actions except `iam:*MFADevice` when `aws:MultiFactorAuthPresent` is `false`. |
| Service Control Policies | When managing AWS Organizations, create SCPs that deny creation of non-compliant resources. |
| Password/credential rotation | Use `aws_secretsmanager_secret_rotation` with a Lambda rotation function. |

### 3.4 Logging & Monitoring (Requirements 10 & 12)

| Control | Terraform Guidance |
|---|---|
| CloudTrail | Enable `aws_cloudtrail` with `is_multi_region_trail = true`, `enable_log_file_validation = true`, and S3/CloudWatch destination. |
| CloudWatch Alarms | Create alarms for unauthorized API calls, root account usage, IAM policy changes, and Security Group changes. |
| Log retention | CloudWatch Log Groups must have `retention_in_days >= 365`. |
| GuardDuty | Enable `aws_guardduty_detector` with `enable = true`. |
| Security Hub | Enable `aws_securityhub_account` and subscribe to the PCI DSS standard via `aws_securityhub_standards_subscription`. |
| Config Rules | Enable `aws_config_configuration_recorder` and attach managed rules: `PCI_DSS` conformance pack. |

```hcl
resource "aws_cloudtrail" "this" {
  count                         = var.enable_pci ? 1 : 0
  name                          = "${var.name}-pci-trail"
  s3_bucket_name                = aws_s3_bucket.trail[0].id
  is_multi_region_trail         = true
  enable_log_file_validation    = true
  include_global_service_events = true
  cloud_watch_logs_group_arn    = "${aws_cloudwatch_log_group.trail[0].arn}:*"
  cloud_watch_logs_role_arn     = aws_iam_role.trail[0].arn

  tags = {
    Compliance = "PCI-DSS-4.0"
  }
}
```

### 3.5 Vulnerability Management (Requirements 5 & 6)

| Control | Terraform Guidance |
|---|---|
| Amazon Inspector | Enable `aws_inspector2_enabler` for EC2, ECR, and Lambda scanning. |
| ECR image scanning | Set `image_scanning_configuration { scan_on_push = true }` on every `aws_ecr_repository`. |
| Patch management | Use `aws_ssm_patch_baseline` and `aws_ssm_maintenance_window` to automate OS patching. |
| IMDSv2 enforcement | Set `metadata_options { http_tokens = "required" }` on every `aws_instance` and launch template. |
| ECS/EKS hardening | Disable `privileged` containers; set `readonlyRootFilesystem = true`; drop all Linux capabilities. |

### 3.6 Physical & Environmental (Requirement 9)

Terraform does not control physical security. Document the AWS Shared Responsibility Model in your module README.

---

## 4. Module Output Requirements

When `enable_pci = true`, modules should output the ARNs/IDs of compliance resources to allow downstream audit tooling:

```hcl
output "kms_key_arn" {
  description = "ARN of the CMK used for encryption (PCI DSS 4.0)"
  value       = var.enable_pci ? aws_kms_key.this[0].arn : null
}

output "cloudtrail_arn" {
  description = "ARN of the CloudTrail trail (PCI DSS 4.0)"
  value       = var.enable_pci ? aws_cloudtrail.this[0].arn : null
}
```

---

## 5. Variable Validation

Add validations where values must comply with PCI requirements:

```hcl
variable "log_retention_days" {
  description = "CloudWatch log retention in days."
  type        = number
  default     = 90

  validation {
    condition     = !var.enable_pci || var.log_retention_days >= 365
    error_message = "PCI DSS 4.0 requires log retention of at least 365 days."
  }
}

variable "tls_policy" {
  description = "ELB TLS security policy."
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-2021-06"

  validation {
    condition     = !var.enable_pci || can(regex("TLS13|TLS-1-2", var.tls_policy))
    error_message = "PCI DSS 4.0 requires TLS 1.2 or higher."
  }
}
```

---

## 6. Testing & Documentation

- Every module **must** include an example under `examples/` that demonstrates usage with `enable_pci = true`.
- Use `terraform validate` and `tflint` in CI for both PCI and non-PCI configurations.
- The module `README.md` must include a **PCI DSS 4.0 Compliance** section that lists which controls are enforced when `enable_pci = true`.

---

## 7. Quick-Reference Checklist for Copilot

When generating Terraform code for this repository, Copilot must:

- [ ] Declare `variable "enable_pci"` in every new module.
- [ ] Wrap every PCI-specific resource with `count = var.enable_pci ? 1 : 0` (or `for_each`).
- [ ] Use CMKs (`aws_kms_key`) with rotation enabled for all storage encryption when `enable_pci = true`.
- [ ] Never allow `0.0.0.0/0` ingress on administrative ports when `enable_pci = true`.
- [ ] Enable CloudTrail multi-region with log file validation when `enable_pci = true`.
- [ ] Enforce IMDSv2 (`http_tokens = "required"`) on all EC2 instances when `enable_pci = true`.
- [ ] Set `retention_in_days >= 365` on all CloudWatch Log Groups when `enable_pci = true`.
- [ ] Add `Compliance = "PCI-DSS-4.0"` tag to all resources when `enable_pci = true`.
- [ ] Use least-privilege IAM with no wildcard `Action` + `Resource` combinations when `enable_pci = true`.
- [ ] Enable GuardDuty and Security Hub with the PCI DSS standard when `enable_pci = true`.
