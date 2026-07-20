# Basic example — matches the README Quick Start.
#
# The caller's root module is responsible for configuring the `google` provider (ADC, WIF, or a
# service-account key per our authentication model); this example intentionally omits a
# `provider "google" {}` block for the same reason the module itself omits one.
#
# reserved_peering_ranges requires a companion google_compute_global_address this module does not
# create — the confirmed catalog gap (see README/SCOPE.md) — so it is declared inline here too.

terraform {
 required_version = ">= 1.12.0"

 required_providers {
 google = {
 source = "hashicorp/google"
 version = "~> 7.0"
 }
 }
}

# Stand-in for terraform-google-vpc-network's `id` output in a real composition — a literal value is
# used here only so this example is self-contained.
locals {
 vpc_network_id = "projects/casey-prod-networking/global/networks/casey-prod-vpc"
}

resource "google_compute_global_address" "private_service_range" {
 name = "psa-range"
 purpose = "VPC_PEERING"
 address_type = "INTERNAL"
 prefix_length = 16
 network = local.vpc_network_id
}

module "service_networking_connection" {
 source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

 network = local.vpc_network_id
 reserved_peering_ranges = [google_compute_global_address.private_service_range.name]
}

output "psa_connection_id" {
 value = module.service_networking_connection.id
}

output "psa_peering_name" {
 value = module.service_networking_connection.peering
}
