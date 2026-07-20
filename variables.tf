# =============================================================================
# House-standard notes that apply across this whole file (target resource:
# google_service_networking_connection, providerDocID 12684150, verified
# against hashicorp/google 7.39.0 via BOTH the live provider schema's
# rendered docs page AND the schema-JSON fallback at
# C:\tmp\gcp_schema\schema.json — schema JSON wins wherever the two disagree,
# per house rule):
#
# 1. FULL LIVE ARGUMENT SET — confirmed identical across both sources.
# `network` (Required, string), `service` (Required, string),
# `reserved_peering_ranges` (Required, list(string) — confirmed a LIST via
# schema JSON type `["list","string"]`, not a single string despite prose
# that could be misread as singular), `deletion_policy` (Optional+Computed
# string, enum DELETE/ABANDON/PREVENT, docs text: "Defaults to \"DELETE\""),
# `update_on_creation_fail` (Optional bool, NOT computed — omitting it
# sends the Go zero value `false`, matching the docs' own framing: "When
# set to true, enforce an update..." implies false/omitted is the
# no-op state). No `project`/`region`/`zone` argument exists on this
# resource at all (it is a global, project-implicit resource) — consistent
# with this module suite's rule that this library never invents those variables
# regardless.
#
# 2. `network` ARGUMENT — TAKES THE `.id` FORM, NOT `.self_link`. CORRECTION
# TO THE ORIGINAL AUTHORING BRIEF, which assumed `.self_link`. The
# resource's own executable Example Usage block (confirmed against the live
# provider schema) sets:
# network = google_compute_network.peering_network.id
# even though the Argument Reference prose ("Name of VPC network connected
# with service producers using VPC peering") reads ambiguously, almost as
# if it wants a bare name. Per this library's standing "executable example
# wins over prose" rule (same resolution already applied to
# google_sql_database_instance.private_network in
# terraform-google-cloud-sql-instance and to google_redis_instance.authorized_network
# in terraform-google-redis-instance — both of which actually resolved to
# `.self_link`/`.id` respectively based on THEIR OWN worked examples, not a
# library-wide constant), `network` below documents `.id` as the confirmed
# form: `terraform-google-vpc-network`'s `id` output
# (`projects/{{project}}/global/networks/{{name}}`), never its `self_link`
# output.
#
# 3. `id` OUTPUT FORMAT — UNCONFIRMED, DOCUMENTED HONESTLY RATHER THAN
# GUESSED. The rendered docs page's Attributes Reference lists ONLY
# `peering` as a computed attribute — `id` does not appear there at all.
# The schema-JSON fallback confirms `id` exists (`"optional": true,
# "computed": true`) but, as with every resource in this provider, the
# JSON schema never encodes the literal string template a computed id
# resolves to. The Import section documents TWO accepted import-string
# forms without stating which one `.id` equals post-creation:
# {{peering-network}}:{{service}}
# projects/{{project}}/global/networks/{{peering-network}}:{{service}}
# No live-applied instance was available in a non-prod project during this
# authoring session to confirm which form `.id` actually resolves to (this
# library's plan-only posture means no `apply` is ever run from an
# authoring session in any case). outputs.tf's `id`
# description states this ambiguity plainly rather than asserting either
# import form as settled fact.
#
# 4. NO `self_link` ATTRIBUTE EXISTS ON THIS RESOURCE AT ALL. Confirmed
# absent from both the rendered Attributes Reference and the schema-JSON
# attribute list — `id` is the sole primary identity output, immediately
# followed by `peering` (Computed string — the underlying VPC Network
# Peering connection name, genuinely useful for troubleshooting/
# cross-referencing against `google_compute_network_peering`). Same
# house-sanctioned exemption already given to terraform-google-redis-instance
# and terraform-google-filestore-instance for the same reason — not an
# oversight.
#
# 5. NO `labels`/`user_labels` VARIABLE — universal-tail Rule 6 escape
# clause, precedent: terraform-google-log-sink, terraform-google-binary-authorization.
# Confirmed via the schema-JSON dump: the complete top-level attribute set
# for this resource is `deletion_policy`, `id`, `network`, `peering`,
# `reserved_peering_ranges`, `service`, `update_on_creation_fail` —
# nothing resembling a GCP label map. This is a genuine, total omission on
# this resource, not this module declining to model one.
#
# 6. `timeouts` DOES EXIST — A CONFIRMED DOCS-VS-SCHEMA DISCREPANCY, SCHEMA
# WINS. The rendered markdown docs page has no "## Timeouts" section at
# all (unlike most resources in this provider). The schema-JSON fallback,
# however, confirms a `timeouts` block DOES exist with `create`, `update`,
# and `delete` all present as optional string attributes, no documented
# default minutes anywhere (the docs omit the section entirely, so no
# figure can be cited). Per this module suite's own rule ("the binary schema is
# ground truth"), the full three-way `timeouts` block is modeled below —
# not skipped just because the rendered docs page under-documents it.
#
# 7. `service` — A DELIBERATE JUDGMENT CALL, DEFAULTED. The live schema marks
# `service` Required with no default of its own; strictly mirroring the
# schema would make this a plain required string. However, the schema's
# own description text states the only value Google-managed services
# (Cloud SQL, Memorystore for Redis, Filestore's own private-services-
# access-adjacent products, and every other producer this house's near-term
# catalog targets) ever use is the literal string
# "servicenetworking.googleapis.com" — the resource's own Example Usage
# block uses exactly this value with no variation. Rule 2 ("optional(...)
# with baked-in defaults everywhere the provider has a default") is
# extended here in spirit rather than to the letter: this module treats
# "the sole realistic value for our current and near-term producer set"
# as equivalent to a baked-in default, defaulting `service` to that string
# while still accepting an override for a hypothetical non-Google service
# producer. This is a documented per-module extension, not a verbatim
# house-style/schema default — flagged here rather than presented as a
# provider-native default.
#
# 8. THIS IS INHERENTLY A ONE-PER-NETWORK(+service) RESOURCE IN THE COMMON
# CASE. Creating a second `google_service_networking_connection` for the
# same network+service combination produces a conflicting/confusing state,
# not a meaningful second peering — every Cloud SQL/Redis/Filestore
# instance attached to the same VPC via Private Services Access shares
# this ONE peering and draws from the SAME reserved-range pool. See README
# Architecture Notes / Troubleshooting.
#
# 9. `reserved_peering_ranges` SIZING IS A REAL, COMMON UNDER-PROVISIONING
# MISTAKE. The reserved range(s) named here must be large enough for ALL
# current AND future private-service-connected resources sharing this one
# peering — resizing later is disruptive and not a simple in-place
# operation (the schema's own description warns: "invoking this method
# with a different range when connection is already established will not
# reallocate already provisioned service producer subnetworks"). See
# README Example Library for concrete /16 vs /24 sizing guidance.
#
# 10. COMPANION-RESOURCE GAP — `google_compute_global_address` IS NOT IN THIS
# MODULE AND NOT YET IN THE CATALOG. `reserved_peering_ranges` names
# one or more pre-existing `google_compute_global_address` resources with
# `purpose = "VPC_PEERING"` and `address_type = "INTERNAL"` (plus
# `prefix_length` and `network`) — confirmed via this resource's own
# Example Usage block. This module does NOT create that companion
# resource. The only existing `google_compute_global_address` usage
# anywhere in the current catalog, in terraform-google-http-load-balancer,
# is confirmed a DIFFERENT purpose entirely — no `purpose = "VPC_PEERING"`
# at all, just an `address_type` of EXTERNAL/INTERNAL (a module variable
# defaulting to EXTERNAL) used solely to reserve that module's own
# load-balancer frontend IP. The caller's own composition must create the
# `google_compute_global_address` with `purpose = "VPC_PEERING"` inline —
# see README Quick Start / Example Library, which show this explicitly
# since no sibling module supplies it.
#
# 11. IAM ROLE — INDEPENDENTLY RESEARCHED THIS SESSION, GENUINE AMBIGUITY
# DOCUMENTED RATHER THAN PICKED ARBITRARILY. The authoring brief seeded
# `roles/servicenetworking.networksAdmin` as a candidate; this could NOT
# be confirmed to exist against Google's own official Service Networking
# roles-and-permissions reference
# (docs.cloud.google.com/iam/docs/roles-permissions/servicenetworking),
# which lists only `roles/servicenetworking.admin` (Beta) and
# `roles/servicenetworking.editor` (Beta) as predefined Service Networking
# roles — `networksAdmin` does not appear on that page at all. Two
# candidates ARE independently confirmed real this session:
# - `roles/compute.networkAdmin` — Google's own Private Services Access
# how-to guide (cloud.google.com/vpc/docs/configure-private-services-access)
# states plainly: "Project owners and IAM members with the Compute
# Network Admin role (roles/compute.networkAdmin) can create
# allocated IP address ranges and manage private connections."
# - `roles/servicenetworking.admin` — confirmed on the official Service
# Networking roles-permissions reference page, and its listed
# permission set includes `servicenetworking.services.addPeering`,
# `servicenetworking.services.addSubnetwork`, and
# `servicenetworking.services.deleteConnection` — permissions that
# map directly onto this resource's create/update/delete operations.
# Genuine ambiguity remains over which is the intended least-privilege
# grant in practice (the how-to guide's audience is broader than
# Terraform automation, and `servicenetworking.admin` is still Beta launch
# stage). Both are documented in SCOPE.md with this caveat, per house
# standard, rather than presenting either as unambiguously settled.
#
# 12. API PREREQUISITE — `servicenetworking.googleapis.com`, already present
# in terraform-google-project-services' supported API surface (that module
# accepts any API name via a `for_each`, not a closed enum; confirmed by
# grep this session against its README examples) — no change needed
# there.
#
# 13. IAM PROPAGATION DELAY (up to ~60 seconds) applies as usual if this
# module's IAM grant and the connection's creation are composed in the
# same `apply` — documented as an operational note per house convention,
# not a bug to fix in code.
# =============================================================================

variable "network" {
 description = <<-EOT
 REQUIRED — the `id` of the VPC network this peering connection attaches to
 (`google_service_networking_connection.this.network`), e.g. the `id`
 output of `terraform-google-vpc-network`
 (`projects/{{project}}/global/networks/{{name}}`).

 See file header #2 for why this documents `.id` rather than `.self_link`
 as the confirmed form — the resource's own executable Example Usage block
 sets this from `google_compute_network.peering_network.id`, not
 `.self_link`, even though the Argument Reference prose reads ambiguously.

 **Force-new in practice.** This resource's `id` embeds the network
 reference (see file header #3); changing the target network is expected
 to require destroying and recreating this connection, which per file
 header #8/#9 can disrupt every already-provisioned private-IP-dependent
 resource sharing the peering. Treat this as an operationally immutable
 field.
 EOT
 type = string
}

variable "service" {
 description = <<-EOT
 Provider peering service managing peering connectivity for a service
 producer organization (`google_service_networking_connection.this.service`).
 Confirmed schema text: "For Google services that support this
 functionality it is 'servicenetworking.googleapis.com'."

 Defaults to `"servicenetworking.googleapis.com"` — see file header #7 for
 why this module bakes in a default here despite the live schema marking
 `service` Required with no provider-native default of its own: it is the
 sole realistic value for every Google-managed producer this house's
 current and near-term catalog targets (Cloud SQL, Memorystore for Redis,
 and any future private-IP-dependent producer). Override only if a
 genuinely different, non-Google service producer is ever introduced.
 EOT
 type = string
 default = "servicenetworking.googleapis.com"
}

variable "reserved_peering_ranges" {
 description = <<-EOT
 REQUIRED — list of names of pre-existing `google_compute_global_address`
 resources (each with `purpose = "VPC_PEERING"`, `address_type =
 "INTERNAL"`) reserved for this service producer
 (`google_service_networking_connection.this.reserved_peering_ranges`).
 Confirmed a LIST via the schema-JSON fallback (`["list","string"]`), not
 a single string, even though a single-range setup is the common case.

 **Companion-resource gap — see file header #10.** This module does NOT
 create the `google_compute_global_address` resource(s) these names refer
 to, and no module in the current catalog does either. The caller's
 own composition must create each `google_compute_global_address` with
 `purpose = "VPC_PEERING"` / `address_type = "INTERNAL"` / an explicit
 `prefix_length`, referencing this module's `var.network` value, before
 (or in the same apply, ordered via implicit reference) this module runs.
 See README Quick Start / Example Library.

 **Sizing gotcha — see file header #9.** The reserved range(s) named here
 must be large enough for ALL current AND future private-service-connected
 resources sharing this ONE peering (file header #8) — every Cloud
 SQL/Redis/Filestore instance attached to the same VPC via Private
 Services Access draws from the same reserved-range pool. A `/24` covers a
 handful of instances; a `/16` gives durable headroom for a VPC that will
 accumulate many private-IP resources over its lifetime. Resizing later is
 disruptive (the schema's own text: "invoking this method with a different
 range when connection is already established will not reallocate already
 provisioned service producer subnetworks") — size generously up front
 rather than treating this as an easy later adjustment.
 EOT
 type = list(string)

 validation {
 condition = length(var.reserved_peering_ranges) > 0
 error_message = "reserved_peering_ranges: must contain at least one google_compute_global_address name."
 }
}

variable "deletion_policy" {
 description = <<-EOT
 Terraform-destroy guard on `google_service_networking_connection.this`
 (confirmed schema enum, `Optional+Computed`, docs text: "Defaults to
 \"DELETE\""):

 DELETE — deleting the resource is allowed (provider default; this
 module's default too)
 ABANDON — removes the resource from Terraform management without
 updating or deleting it via the API
 PREVENT — a `terraform destroy`/`apply` that would delete the resource
 fails outright

 Left at the provider's own default (`"DELETE"`) rather than defaulted to
 `"PREVENT"`: unlike a Cloud SQL instance or GKE cluster, this resource has
 no separate house-mandated `deletion_protection` boolean to pair
 with — making `PREVENT` this module's only guard and defaulting it on
 would surprise a caller who has a legitimate, deliberate reason to
 decommission the peering (e.g. decommissioning an entire VPC). Per file
 header #8, deleting this resource while private-IP-dependent resources
 still reference the peering is a real operational hazard regardless of
 this setting — document that risk in the calling composition's own
 change-management process, not by silently blocking every destroy here.
 EOT
 type = string
 default = "DELETE"

 validation {
 condition = contains(["DELETE", "ABANDON", "PREVENT"], var.deletion_policy)
 error_message = "deletion_policy: must be one of \"DELETE\", \"ABANDON\", or \"PREVENT\"."
 }
}

variable "update_on_creation_fail" {
 description = <<-EOT
 When `true`, enforces an update of the reserved peering ranges on an
 existing service networking connection if a new connection creation
 attempt fails (confirmed schema text). This resource's schema marks this
 field plain `Optional` (not `Computed`) — omitting it sends the Go zero
 value, `false`, matching the docs' own framing that this is an opt-in
 recovery behavior, not a default-on one.

 Defaults to `false` (no special recovery behavior on a failed creation
 attempt) — set to `true` only if the calling composition specifically
 needs this resource to self-heal a partially-failed initial creation by
 retrying as an update.
 EOT
 type = bool
 default = false
}

# NO `labels` VARIABLE — see file header #5. `google_service_networking_connection`
# has no label surface at all in the live schema; this is a genuine gap on
# the resource itself, not this module declining to model one.

variable "timeouts" {
 description = <<-EOT
 Optional create/update/delete timeouts for
 `google_service_networking_connection.this`. See file header #6: the
 rendered provider docs page has no "## Timeouts" section at all, but the
 schema-JSON fallback confirms the full three-way block IS supported
 (`create`, `update`, `delete`, all optional strings) — modeled here in
 full per this module suite's "the binary schema is ground truth" rule, with no
 documented default minutes to cite (the docs omit the section entirely).
 EOT
 type = object({
 create = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = null
}
