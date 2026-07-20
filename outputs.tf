output "id" {
 description = <<-EOT
 Primary output — this resource's Terraform-internal resource id
 (`google_service_networking_connection.this.id`). No `self_link` exists
 on this resource (see variables.tf file header #4); `id` is the sole
 identity output.

 **Exact format UNCONFIRMED — documented honestly rather than asserted.**
 The rendered provider docs page's Attributes Reference does not list
 `id` at all (only `peering`, below). The Import section documents two
 accepted import-string forms without stating which one `.id` equals
 post-creation:
 {{peering-network}}:{{service}}
 projects/{{project}}/global/networks/{{peering-network}}:{{service}}
 No live-applied instance was available to confirm which form this
 resolves to during this (plan-only) authoring session — see variables.tf
 file header #3 and README Architecture Notes. Treat this value as an
 opaque identity handle rather than parsing it for either embedded form
 until independently confirmed against a real applied instance.
 EOT
 value = google_service_networking_connection.this.id
}

output "peering" {
 description = <<-EOT
 The name of the underlying `google_compute_network_peering` connection
 that GCP created as a side effect of this resource
 (`google_service_networking_connection.this.peering`). Useful for
 cross-referencing this connection against the VPC network's own peering
 list (e.g. `gcloud compute networks peerings list`) when troubleshooting
 a private-IP resource that cannot reach its peered service producer.
 EOT
 value = google_service_networking_connection.this.peering
}
