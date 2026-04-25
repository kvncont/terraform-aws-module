# ─────────────────────────────────────────────────────────────────────────────
# Module resources
#
# Add your AWS resources here.
# Reference local.merged_tags for tagging and the pci_* locals for
# compliance-driven settings.
#
# Example:
#
# resource "aws_s3_bucket" "this" {
#   bucket = "my-bucket"
#   tags   = local.merged_tags
# }
#
# resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
#   bucket = aws_s3_bucket.this.id
#   rule {
#     apply_server_side_encryption_by_default {
#       sse_algorithm     = local.s3_pci_config.server_side_encryption_algorithm
#       kms_master_key_id = local.s3_pci_config.kms_master_key_id
#     }
#   }
# }
#
# resource "aws_s3_bucket_public_access_block" "this" {
#   bucket                  = aws_s3_bucket.this.id
#   block_public_acls       = local.s3_pci_config.block_public_acls
#   block_public_policy     = local.s3_pci_config.block_public_policy
#   ignore_public_acls      = local.s3_pci_config.ignore_public_acls
#   restrict_public_buckets = local.s3_pci_config.restrict_public_buckets
# }
# ─────────────────────────────────────────────────────────────────────────────
