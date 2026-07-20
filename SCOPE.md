# SCOPE.md — terraform-google-service-networking-connection

> Lightweight SCOPE.md for a standalone module (per this module suite's convention, drafted alongside
> the README rather than as a dedicated pre-authoring step). Derived from the actual
> `variables.tf`/`main.tf`/`outputs.tf` in this directory — nothing below is invented beyond what
> those files actually implement. Verified against `hashicorp/google` resolved to `7.39.0` via both
> the live provider schema's rendered docs page (providerDocID `12684150`) and the schema-JSON
> fallback at `C:\tmp\gcp_schema\schema.json`.

## Design intent

Provisions the single Private Services Access VPC peering connection
(`google_service_networking_connection.this`) between a caller-supplied VPC network and Google's
managed service-producer network. This is the exact resource that
`terraform-google-cloud-sql-instance`'s SCOPE.md and `terraform-google-redis-instance`'s SCOPE.md both
independently document as an out-of-scope, caller-must-already-exist prerequisite for private IP —
this module is what actually creates it, closing a gap flagged in two already-shipped modules
rather than a speculative addition.

Specifically:

- `terraform-google-cloud-sql-instance/SCOPE.md`, "Out of scope / consumed by id," states in part:
  *"`google_service_networking_connection` (private services access peering) is a known gap.
  Enabling `settings.ip_configuration.private_network` requires this peering to already exist
  between the target VPC and Google's service producer network. Out of scope for this module and
  not in the current Casey's catalog. Additionally confirmed during authoring: the
  `google_sql_database_instance` resource does not auto-interpolate a dependency on this peering —
  the consuming composition must add an explicit `depends_on` (see README Example 8), or instance
  creation can race the peering."*
- `terraform-google-redis-instance/SCOPE.md`, "Out of scope / consumed by id," the "Private service access
  peering" bullet, states in part: *"a caller-side prerequisite when `connect_mode =
  \"PRIVATE_SERVICE_ACCESS\"` is selected; this module does not create or manage that peering. The
  confirmed schema's own worked example establishes the peering via `google_compute_global_address`
  + `google_service_networking_connection` and an explicit `depends_on` before creating the Redis
  instance — the consuming composition is responsible for that ordering, not this module."*
- `terraform-google-filestore-instance/SCOPE.md` was checked for an equivalent assumption and does **not**
  document one — Filestore's own private networking model differs from Cloud SQL's and Redis's:
  its `networks.network` argument attaches directly to a VPC network by bare **name**, with no
  Private Services Access peering step named anywhere in that module's SCOPE.md, variables.tf, or
  README. Filestore is therefore **not** a downstream consumer of this module in practice — stated
  explicitly here rather than assumed to match the other two, per the authoring brief's own caution
  that Filestore's model "may differ."

This module exists specifically to close the Cloud SQL/Redis gap those two SCOPE.md files
independently flagged, not as a speculative addition to the catalog.

## In scope

- `google_service_networking_connection.this` (single keystone resource, no children — a true
  standalone module; this resource has no natural `for_each`-managed child collection).

## Out of scope / consumed by id

- **The target VPC network** (`network`) — owned by `terraform-google-vpc-network`; this module consumes
  its `id` output by reference and never creates the network itself. See Provider gotchas for the
  `.id`-vs-`.self_link` correction.
- **The reserved IP range(s)** (`reserved_peering_ranges`) — each name must refer to a pre-existing
  `google_compute_global_address` resource with `purpose = "VPC_PEERING"` and `address_type =
  "INTERNAL"`. **`google_compute_global_address` is NOT created by this module, and is NOT available
  anywhere else in the current Casey's catalog.** The only existing `google_compute_global_address`
  usage in this catalog, in `terraform-google-http-load-balancer`, is confirmed a different purpose
  entirely (an `EXTERNAL`/`INTERNAL` load-balancer frontend IP, `address_type` defaulting to
  `EXTERNAL`, no `purpose = "VPC_PEERING"` anywhere in that module). The caller's own composition
  must create the `google_compute_global_address` with `purpose = "VPC_PEERING"` inline — see README
  Quick Start / Example Library.
- **Downstream private-IP consumers** (`google_sql_database_instance`, `google_redis_instance`, and
  any future private-service-connected resource) — this module creates only the peering itself; it
  does not, and cannot, create a `depends_on` relationship inside a sibling module's own resource
  block. The consuming composition is responsible for ordering (see Provider gotchas and README
  Troubleshooting).
- **IAM bindings** governing who may create/manage this connection — no dedicated
  `terraform-google-service-networking-connection-iam-bindings` aggregation module exists; see Required IAM
  Roles below for the roles a caller's own principal needs.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `network` | `string` (`.id` form — **not** `.self_link**`, see Provider gotchas) | `terraform-google-vpc-network` (`id` output) |
| `reserved_peering_ranges` | `list(string)` (names, not ids/self_links) | Caller's own composition (`google_compute_global_address.name`) — **not** a module in the current catalog; see companion-resource gap above |

## 🔑 Required IAM Roles

Genuinely uncertain — independently researched this session rather than carried forward
unverified, and documented with an explicit caveat per house standard:

- **The authoring brief's seeded candidate, `roles/servicenetworking.networksAdmin`, could NOT be
  confirmed to exist.** Google's own official Service Networking roles-and-permissions reference
  (`docs.cloud.google.com/iam/docs/roles-permissions/servicenetworking`) lists exactly two
  predefined Service Networking roles — `roles/servicenetworking.admin` (Beta) and
  `roles/servicenetworking.editor` (Beta) — and `networksAdmin` is not among them. This module does
  not use that role name.
- **`roles/compute.networkAdmin`** — confirmed via Google's own Private Services Access
  configuration guide (`cloud.google.com/vpc/docs/configure-private-services-access`), which states
  plainly: *"Project owners and IAM members with the Compute Network Admin role
  (`roles/compute.networkAdmin`) can create allocated IP address ranges and manage private
  connections."* This is the role Google's own how-to documentation for this exact operation names.
- **`roles/servicenetworking.admin`** — confirmed as a real, currently-Beta predefined role on the
  official Service Networking roles-and-permissions reference page. Its listed permission set
  includes `servicenetworking.services.addPeering`, `servicenetworking.services.addSubnetwork`, and
  `servicenetworking.services.deleteConnection` — permissions that map directly onto this resource's
  create/update/delete lifecycle.
- **Genuine ambiguity remains** over which of the two is the intended least-privilege grant for
  Terraform automation specifically: the how-to guide's audience is broader than infrastructure
  automation, and `servicenetworking.admin` is still Beta launch stage at the time of this
  authoring session. Both are documented here rather than picking one and presenting it as settled
  — a caller should verify against their own project's IAM policy which role (or a custom role
  combining the needed permissions) is actually granted before relying on either name in a
  production pipeline.

## ☁️ GCP Prerequisites

- `servicenetworking.googleapis.com` API enabled on the target project — already present in
  `terraform-google-project-services`' supported API surface (that module accepts any API name via
  `for_each`, not a closed enum; confirmed by grep this session against its README examples), no
  change needed there.
- The target VPC network (`network`) must already exist — see Out of scope above.
- One or more `google_compute_global_address` resources (`purpose = "VPC_PEERING"`, `address_type =
  "INTERNAL"`) must already exist, named in `reserved_peering_ranges` — this module cannot create,
  verify, or order against them beyond the implicit reference the caller's own composition supplies.
- **This is inherently a ONE-PER-NETWORK(+service) resource in the common case.** Creating a second
  `google_service_networking_connection` for the same network+service combination produces a
  conflicting/confusing state, not a meaningful second peering.
- **`reserved_peering_ranges` sizing must cover ALL current and future private-service-connected
  resources sharing this one peering** — every Cloud SQL/Redis instance attached to the same VPC via
  Private Services Access draws from the same reserved-range pool. Resizing later is disruptive: the
  live schema's own text states invoking this resource "with a different range when connection is
  already established will not reallocate already provisioned service producer subnetworks."
- No standard org policy is known to block this connection by default.
- IAM propagation delay (up to ~60 seconds) applies as usual if a role grant and this connection's
  creation are composed in the same `apply`.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Terraform-internal resource id — primary output (no `self_link` exists on this resource). **Exact format not independently confirmed against a live applied instance this session** — the rendered docs' Attributes Reference omits `id` entirely, and the Import section shows two possible string forms (`{{peering-network}}:{{service}}` and `projects/{{project}}/global/networks/{{peering-network}}:{{service}}`) without stating which one `.id` resolves to post-creation. Documented as an honest ambiguity rather than an asserted format. | No module in the current catalog consumes this output directly today |
| `peering` | The underlying `google_compute_network_peering` connection name GCP created as a side effect | Operational/troubleshooting use (cross-reference against `gcloud compute networks peerings list`) |

No module in the current Casey's Google Cloud catalog is a known downstream consumer of this module's
Terraform outputs yet. `terraform-google-cloud-sql-instance` and `terraform-google-redis-instance`'s own
SCOPE.md files name this exact peering as an assumed, must-already-exist prerequisite — consumed
operationally (the peering must exist and be `ACTIVE` before their own `apply` succeeds), not via a
Terraform output reference, since neither module's `private_network`/`authorized_network` argument
takes this module's `id`/`peering` output as its value (both take the VPC network's own `id`/
`self_link`, not this connection's identity).

## Provider gotchas

- **`network` takes the `.id` form, not `.self_link`.** CORRECTION to the original authoring brief,
  which assumed `.self_link`. The resource's own executable Example Usage block sets `network =
  google_compute_network.peering_network.id`, even though the Argument Reference prose ("Name of VPC
  network connected with service producers using VPC peering") reads ambiguously. Per this library's
  standing "executable example wins over prose" rule, this module documents `.id` as the confirmed
  form.
- **No `self_link` output exists on this resource at all** — confirmed absent from both the
  rendered Attributes Reference and the schema-JSON attribute list. `id` is the sole identity
  output, same house-sanctioned exemption already given to `terraform-google-redis-instance` and
  `terraform-google-filestore-instance`.
- **No `labels`/`user_labels` surface exists on this resource at all** — confirmed via the
  schema-JSON dump: the complete top-level attribute set is `deletion_policy`, `id`, `network`,
  `peering`, `reserved_peering_ranges`, `service`, `update_on_creation_fail` — nothing resembling a
  GCP label map. This module does not declare a `labels` variable, mirroring the precedent already
  set in `terraform-google-log-sink` / `terraform-google-binary-authorization`.
- **`timeouts` DOES exist — a confirmed docs-vs-schema discrepancy, schema wins.** The rendered
  docs page has no "## Timeouts" section at all; the schema-JSON fallback confirms a `timeouts`
  block with `create`/`update`/`delete` all present as optional strings. Modeled in full per
  this module suite's "the binary schema is ground truth" rule.
- **This is inherently a ONE-PER-NETWORK(+service) resource in the common case.** A second
  connection for the same network+service combination is a conflicting state, not a meaningful
  second peering.
- **Deleting/recreating this resource can silently break every already-provisioned private-IP
  Cloud SQL/Redis instance that depends on the peering.** These consumer resources do not
  auto-interpolate a dependency on this peering — per both `terraform-cloud-sql-instance`'s and
  `terraform-google-redis-instance`'s own SCOPE.md language quoted above, the *consuming* composition must
  add an explicit `depends_on`, or instance creation can race the peering. This module's own
  `id`/`peering` outputs are the mechanism a composition uses to build that `depends_on` reference
  (see README end-to-end composition example).
- **`reserved_peering_ranges` sizing is a real, common under-provisioning mistake.** Must cover ALL
  current and future private-service-connected resources sharing this one peering; resizing later
  is disruptive, not a simple in-place operation.
- **Companion-resource gap.** `google_compute_global_address` (`purpose = "VPC_PEERING"`,
  `address_type = "INTERNAL"`) is required by `reserved_peering_ranges` and is not created by this
  module nor available anywhere else in the current Casey's catalog.
- **`id` output format not independently confirmed** — see Emits table above.
- IAM propagation delay (up to ~60 seconds) applies as usual if this module's IAM grant and its own
  creation are composed in the same `apply`.

## Design decisions

- `service` is defaulted to `"servicenetworking.googleapis.com"` even though the live schema marks
  it Required with no provider-native default — the sole realistic value for every Google-managed
  producer this house's current and near-term catalog targets. A caller can still override it for a
  genuinely different, non-Google service producer.
- `deletion_policy` is left at the provider's own default (`"DELETE"`) rather than defaulted to
  `"PREVENT"` — this resource has no separate house-mandated `deletion_protection` boolean to
  pair with, so defaulting `deletion_policy` to `"PREVENT"` would make it this module's only guard;
  the real operational hazard (breaking dependent private-IP resources) is a change-management
  concern documented in Troubleshooting, not one this module silently blocks via a stacked default.
- `update_on_creation_fail` defaults to `false` (the schema's own Go zero value when the field is
  omitted, since it is plain `Optional` rather than `Optional+Computed`) — no special self-healing
  retry behavior unless a caller's composition specifically needs it.
