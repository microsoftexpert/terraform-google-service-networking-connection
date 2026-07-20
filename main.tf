# No `project`/`region`/`zone` argument set here — this resource has none of
# these on its own schema at all (it is a global, project-implicit resource),
# and even if it did, they would be provider/caller concerns per this module suite's conventions,
# never invented as module variables. See variables.tf's file-level header
# comments for the full set of house-standard notes (no self_link, no
# labels, network's.id-vs-.self_link decision, the id-format ambiguity, the
# docs-vs-schema timeouts discrepancy, the one-per-network nature, the
# reserved_peering_ranges sizing gotcha, and the companion-resource gap) that
# ground every argument below.

resource "google_service_networking_connection" "this" {
 network = var.network
 service = var.service

 reserved_peering_ranges = var.reserved_peering_ranges

 deletion_policy = var.deletion_policy
 update_on_creation_fail = var.update_on_creation_fail

 dynamic "timeouts" {
 for_each = var.timeouts != null ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}
