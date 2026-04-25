output "pci_enabled" {
  description = "Indicates whether PCI DSS 4.0 compliance controls are active."
  value       = var.enabled_pci
}

output "pci_tags" {
  description = "PCI DSS 4.0 compliance tags applied to all resources."
  value       = local.pci_tags
}

output "merged_tags" {
  description = "Final merged tags (user-supplied + PCI DSS tags)."
  value       = local.merged_tags
}
