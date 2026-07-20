# ☁️ Google Cloud **Service Networking Connection** Terraform Module

> Provisions the single Private Services Access VPC peering connection
> (`google_service_networking_connection`) between a caller-supplied VPC network and Google's
> managed service-producer network. Targets `hashicorp/google ~> 7.0`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/google-~%3E7.0-4285F4?logo=googlecloud&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Module Type](https://img.shields.io/badge/type-Standalone-8957E5)
![Resource Count](https://img.shields.io/badge/resources-1%20resource-2E7D32)
![Posture](https://img.shields.io/badge/posture-plan--only-174EA6)

---

## 🧩 Overview

- 🔗 Declares a single `google_service_networking_connection.this` — the VPC peering connection
 Private Services Access uses to reach Google's managed service-producer network.
- 🧱 **Closes a real, already-flagged catalog gap.** `terraform-google-cloud-sql-instance` and
 `terraform-google-redis-instance` both independently document this exact resource in their own
 SCOPE.md files as an out-of-scope, caller-must-already-exist prerequisite for private IP. This
 module is what actually creates it.
- 🌐 Consumes `terraform-google-vpc-network`'s `id` output for `network` — **not** `self_link` (a
 confirmed correction against this resource's own executable example — see Schema notes that
 bite).
- 🕳️ **Companion-resource gap, documented not hidden.** `reserved_peering_ranges` requires one or
 more pre-existing `google_compute_global_address` resources (`purpose = "VPC_PEERING"`,
 `address_type = "INTERNAL"`) that no module in the current catalog creates — the caller's own
 composition must declare them inline (see Quick Start).
- 🔂 **One-per-network(+service) in the common case.** A second connection for the same
 network+service combination is a conflicting state, not a meaningful second peering.

> 💡 **Why it matters:** Cloud SQL, Memorystore for Redis, and any future private-IP-dependent GCP
> service producer all share this ONE peering per VPC. Getting its reserved-range sizing wrong, or
> deleting/recreating it without accounting for every resource that already depends on it, is a
> quiet, hard-to-diagnose failure mode — the consuming resources do not auto-interpolate a
> dependency on this connection and will not warn you before it breaks them.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits

```mermaid
flowchart LR
 GAP["google_compute_global_address<br/>(purpose=VPC_PEERING, no module yet)"]:::gap
 VPCN["terraform-google-vpc-network"]:::keystone
 THIS["terraform-google-service-networking-connection<br/>(this module)"]:::thismodule
 SQL["terraform-google-cloud-sql-instance"]:::external
 REDIS["terraform-google-redis-instance"]:::external
 FILESTORE["terraform-google-filestore-instance<br/>(NOT a consumer - see note)"]:::external

 VPCN -->|"id feeds var.network"| THIS
 GAP -.->|"name feeds var.reserved_peering_ranges (KNOWN GAP)"| THIS
 THIS -.->|"peering must exist before private_network/ip_configuration is enabled"| SQL
 THIS -.->|"peering must exist before connect_mode = PRIVATE_SERVICE_ACCESS"| REDIS

 classDef thismodule fill:#4285F4,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
 classDef keystone fill:#174EA6,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
 classDef external fill:#E8EAED,color:#202124,stroke:#9AA0A6,stroke-width:1px;
 classDef gap fill:#E8EAED,color:#202124,stroke:#EA4335,stroke-width:1px,stroke-dasharray: 3 3;
```

Validated via the Mermaid Chart MCP (`valid: true`).

`terraform-google-vpc-network` supplies the `id` this module attaches to. The dangling
`google_compute_global_address` node is drawn explicitly, not omitted, because
`reserved_peering_ranges` has no supplying module in the current catalog — see Cross-Module
Contract. `terraform-google-cloud-sql-instance` and `terraform-google-redis-instance` are drawn with dashed
edges because the dependency is **operational, not a Terraform resource reference**: neither
module's `private_network`/`authorized_network` argument consumes this module's `id`/`peering`
output directly — both instead take the VPC network's own identity. The peering must simply exist
and be established before those modules' own `apply` succeeds, ordered via an explicit
`depends_on` in the composing root module (see Example Library). `terraform-google-filestore-instance` is
drawn with **no edge at all**, deliberately: its own SCOPE.md documents no Private Services Access
dependency — Filestore attaches to a VPC network directly by bare name, a materially different
private-networking model from Cloud SQL's and Redis's.

---

## 🧬 What this builds

```mermaid
flowchart TD
 IN1["var.network (id)"]:::input
 IN2["var.service (default servicenetworking.googleapis.com)"]:::input
 IN3["var.reserved_peering_ranges (list, required)"]:::input
 IN4["var.deletion_policy (default DELETE)"]:::input
 IN5["var.update_on_creation_fail (default false)"]:::input
 IN6["var.timeouts"]:::input
 RES["google_service_networking_connection.this"]:::thismodule
 OUT1["id (format unconfirmed)"]:::output
 OUT2["peering"]:::output

 IN1 -->|"network ="| RES
 IN2 -->|"service ="| RES
 IN3 -->|"reserved_peering_ranges ="| RES
 IN4 -->|"deletion_policy ="| RES
 IN5 -->|"update_on_creation_fail ="| RES
 IN6 -->|"timeouts block"| RES
 RES -->|"emits"| OUT1
 RES -->|"emits"| OUT2

 classDef input fill:#E8EAED,color:#202124,stroke:#9AA0A6,stroke-width:1px;
 classDef thismodule fill:#4285F4,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
 classDef output fill:#2E7D32,color:#FFFFFF,stroke:#1B5E20,stroke-width:1px;
```

Validated via the Mermaid Chart MCP (`valid: true`).

**Resource inventory**: one resource, `google_service_networking_connection.this`. No child
collection — this is a standalone module with no natural `for_each`-managed child.

---

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/google` | `~> 7.0` (resolved to `7.39.0` during authoring/verification) |
| Provider configuration | Not declared in this module — the caller configures the `google` provider (project/region/zone/credentials all live there) |

**Schema notes that bite:**

- **`network` wants the `.id` form, not `.self_link`.** Confirmed against the resource's own
 executable Example Usage block (`network = google_compute_network.peering_network.id`), which
 overrides the Argument Reference prose's ambiguous wording. This module documents and expects
 `terraform-google-vpc-network`'s `id` output.
- **No `id` in the rendered Attributes Reference at all — only `peering` is listed there.** The
 schema-JSON fallback confirms `id` exists as a computed attribute, but neither source states the
 literal string format it resolves to. This module's `id` output description states that
 ambiguity plainly rather than asserting a format; see 🧠 Architecture Notes.
- **No `self_link` attribute exists on this resource.** Confirmed absent from both the rendered
 docs and the schema-JSON attribute list — `id` is the sole identity output.
- **No `labels`/`user_labels` surface exists at all.** Confirmed via the schema-JSON dump; the
 complete attribute set has nothing resembling a GCP label map.
- **`timeouts` DOES exist — a confirmed docs-vs-schema discrepancy.** The rendered docs page has no
 "## Timeouts" section at all; the schema-JSON fallback confirms `create`/`update`/`delete` are all
 present. Modeled in full per house rule ("the binary schema is ground truth").
- **`reserved_peering_ranges` is a `list(string)`, not a single string** — confirmed via schema
 JSON type `["list","string"]`, even though a single-range setup is the common case.

---

## 🔑 Required IAM Roles

Genuinely uncertain — independently researched this session rather than carried forward
unverified:

- The authoring brief's seeded candidate, `roles/servicenetworking.networksAdmin`, **could not be
 confirmed to exist.** Google's own Service Networking roles-and-permissions reference lists only
 `roles/servicenetworking.admin` (Beta) and `roles/servicenetworking.editor` (Beta) — no
 `networksAdmin` role appears there.
- **`roles/compute.networkAdmin`** — Google's own Private Services Access how-to guide names this
 role explicitly for creating allocated IP ranges and managing private connections.
- **`roles/servicenetworking.admin`** (Beta) — confirmed real on the official roles-and-permissions
 reference; its permission set includes `servicenetworking.services.addPeering`,
 `servicenetworking.services.addSubnetwork`, and `servicenetworking.services.deleteConnection`.
- Both are documented rather than one being picked arbitrarily — see SCOPE.md for the full caveat.
 Verify against your own project's IAM policy before relying on either name in a production
 pipeline.

---

## ☁️ GCP Prerequisites

- `servicenetworking.googleapis.com` enabled on the target project (via
 `terraform-google-project-services` — that module's API list is a free-form `for_each`, and this API
 name is already used in its own README examples).
- The target VPC network (`var.network`) must already exist.
- One or more `google_compute_global_address` resources (`purpose = "VPC_PEERING"`, `address_type =
 "INTERNAL"`) must already exist, named in `var.reserved_peering_ranges` — **this module does not
 create them, and no module in the current catalog does either.** See Quick Start.
- This is inherently a ONE-PER-NETWORK(+service) resource — do not plan to create a second instance
 of this module against the same network+service combination.
- No standard org policy is known to block this connection by default.

---

## 📁 Module Structure

```
terraform-google-service-networking-connection/
├── providers.tf # required_providers (hashicorp/google ~> 7.0) + required_version — no provider {} block
├── variables.tf # network, service, reserved_peering_ranges, deletion_policy, update_on_creation_fail, timeouts
├── main.tf # google_service_networking_connection.this
├── outputs.tf # id, peering
├── README.md # this file
├── SCOPE.md # lightweight cross-module contract
└── examples/ # runnable examples matching the Quick Start below
```

---

## ⚙️ Quick Start

`reserved_peering_ranges` requires a companion `google_compute_global_address` this module does not
create — the smallest real call shows it inline, since no sibling module in the current catalog
supplies it.

```hcl
resource "google_compute_global_address" "private_service_range" {
  name          = "psa-range"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = module.vpc_network.id
}

module "service_networking_connection" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network.id
  reserved_peering_ranges = [google_compute_global_address.private_service_range.name]
}
```

The caller configures the `google` provider (project, region/zone, and Application Default
Credentials or Workload Identity Federation) — this module accepts no `project`/`region`/`zone`/
`credentials` variables. `service` defaults to `"servicenetworking.googleapis.com"` — the sole
realistic value for every Google-managed producer this house's catalog targets — so it is omitted
above.

---

## 🔌 Cross-Module Contract

**Consumes:**

| Input | Type | Source module |
|---|---|---|
| `network` | `string` (`.id` form — **not** `.self_link`) | `terraform-google-vpc-network`'s `id` output |
| `reserved_peering_ranges` | `list(string)` (names) | Caller's own composition (`google_compute_global_address.name`) — **not** a module in the current catalog |

**Emits:**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Terraform-internal resource id — primary output (no `self_link` exists). **Exact format not independently confirmed** against a live applied instance this session — see Architecture Notes | No module in the current catalog consumes this directly today |
| `peering` | The underlying `google_compute_network_peering` connection name | Operational/troubleshooting cross-reference |

No module in the current Google Cloud catalog is a known downstream consumer of this module's
Terraform outputs yet — stated explicitly rather than inventing a fictional consumer.
`terraform-google-cloud-sql-instance` and `terraform-google-redis-instance`'s own SCOPE.md files name this exact
peering as an assumed, must-already-exist **operational** prerequisite: their `apply` will fail if
the peering does not already exist, but neither module's own arguments take this module's `id`/
`peering` output as a value — the relationship is ordering (`depends_on`), not a wired Terraform
reference. See the end-to-end composition example below.

---

## 📚 Example Library

<details><summary><strong>1 · Minimal connection, single reserved range</strong></summary>

```hcl
resource "google_compute_global_address" "private_service_range" {
  name          = "psa-range"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = module.vpc_network.id
}

module "psa_connection" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network.id
  reserved_peering_ranges = [google_compute_global_address.private_service_range.name]
}
```

> ℹ️ `service` defaults to `"servicenetworking.googleapis.com"` — the sole realistic value for
> every Google-managed producer this catalog targets.

</details>

<details><summary><strong>2 · Sizing the reserved range generously (the under-provisioning trap)</strong></summary>

```hcl
resource "google_compute_global_address" "private_service_range" {
  name          = "psa-range-prod"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16 # /16, not /24 — see callout
  network       = module.vpc_network_prod.id
}

module "psa_connection_prod" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network_prod.id
  reserved_peering_ranges = [google_compute_global_address.private_service_range.name]
}
```

> ⚠️ **The single most common under-provisioning mistake on this resource.** Every Cloud SQL, Redis,
> and future private-service-connected instance attached to `vpc_network_prod` via Private Services
> Access draws from this ONE reserved range. A `/24` (256 addresses, some consumed by GCP-side
> overhead) covers a handful of small instances; a `/16` (65,536 addresses) gives a production VPC
> durable headroom across years of growth. Resizing later is disruptive — the schema's own text
> warns that invoking this resource "with a different range when connection is already established
> will not reallocate already provisioned service producer subnetworks." Size for the VPC's entire
> future private-IP footprint up front, not just today's instance count.

</details>

<details><summary><strong>3 · Multiple reserved ranges for a large, long-lived VPC</strong></summary>

```hcl
resource "google_compute_global_address" "psa_range_primary" {
  name          = "psa-range-primary"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = module.vpc_network_hub.id
}

resource "google_compute_global_address" "psa_range_overflow" {
  name          = "psa-range-overflow"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = module.vpc_network_hub.id
}

module "psa_connection_hub" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network = module.vpc_network_hub.id
  reserved_peering_ranges = [
    google_compute_global_address.psa_range_primary.name,
    google_compute_global_address.psa_range_overflow.name,
  ]
}
```

> 💡 `reserved_peering_ranges` is confirmed a `list(string)` in the live schema — a hub VPC
> expecting many private-service-connected resources across multiple teams can reserve additional
> ranges up front rather than exhausting a single one.

</details>

<details><summary><strong>4 · The one-per-network(+service) gotcha</strong></summary>

```hcl
# CORRECT — one connection per (network, service) pair.
module "psa_connection" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network.id
  reserved_peering_ranges = [google_compute_global_address.private_service_range.name]
}

# WRONG — do NOT declare a second instance of this module against the SAME network +
# the same (default) service value. This produces a conflicting state at the API level,
# not a second, independent peering.
# module "psa_connection_duplicate" {
# source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"
#
# network = module.vpc_network.id
# reserved_peering_ranges = [google_compute_global_address.another_range.name]
# }
```

> 🔒 This resource is inherently one-per-network(+service) in the common case. If a VPC needs more
> reserved-range capacity, add entries to the SAME module instance's `reserved_peering_ranges` list
> (see example 3) — never create a second module instance against the same network.

</details>

<details><summary><strong>5 · Overriding <code>service</code> for a non-Google producer</strong></summary>

```hcl
module "psa_connection_alternate_producer" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network.id
  service                 = "example-producer.services.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.producer_range.name]
}
```

> ℹ️ `service` defaults to `"servicenetworking.googleapis.com"` because that is the sole realistic
> value for our current and near-term catalog (Cloud SQL, Memorystore for Redis). Override this
> only if a genuinely different, non-Google service producer requires its own peering.

</details>

<details><summary><strong>6 · <code>deletion_policy = "PREVENT"</code> for a foundational, long-lived peering</strong></summary>

```hcl
module "psa_connection_prod_locked" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network_prod.id
  reserved_peering_ranges = [google_compute_global_address.private_service_range.name]

  deletion_policy = "PREVENT"
}
```

> 🔒 `deletion_policy` defaults to the provider's own `"DELETE"` (see 🧱 Design Principles for why
> this module does not default to `"PREVENT"`). A production VPC whose Cloud SQL/Redis instances
> already depend on this peering is a strong candidate for setting `"PREVENT"` explicitly — a
> `terraform destroy`/`apply` that would remove the connection fails outright instead of silently
> breaking every dependent resource.

</details>

<details><summary><strong>7 · <code>deletion_policy = "ABANDON"</code> during a VPC decommission</strong></summary>

```hcl
module "psa_connection_decommissioning" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network_legacy.id
  reserved_peering_ranges = [google_compute_global_address.legacy_range.name]

  deletion_policy = "ABANDON"
}
```

> ⚠️ `"ABANDON"` removes the resource from Terraform state without calling the delete API — use
> only when the entire VPC (and every dependent private-IP resource) is being decommissioned
> outside Terraform's control and a clean state removal is preferred over an API-level delete call.

</details>

<details><summary><strong>8 · <code>update_on_creation_fail</code> for self-healing retries</strong></summary>

```hcl
module "psa_connection_self_healing" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network.id
  reserved_peering_ranges = [google_compute_global_address.private_service_range.name]
  update_on_creation_fail = true
}
```

> ℹ️ Defaults to `false`. Set `true` only if the calling composition specifically needs this
> resource to retry as an update when an initial creation attempt partially fails.

</details>

<details><summary><strong>9 · Custom create/update/delete timeouts</strong></summary>

```hcl
module "psa_connection_extended_timeouts" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network.id
  reserved_peering_ranges = [google_compute_global_address.private_service_range.name]

  timeouts = {
    create = "20m"
    update = "20m"
    delete = "20m"
  }
}
```

> 💡 The rendered provider docs omit a Timeouts section entirely for this resource — no documented
> default minutes exist to cite. Extend these only if a specific project has shown
> slower-than-typical peering propagation.

</details>

<details><summary><strong>10 · Wiring into a Redis instance's <code>PRIVATE_SERVICE_ACCESS</code> mode</strong></summary>

```hcl
module "psa_connection" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network.id
  reserved_peering_ranges = [google_compute_global_address.private_service_range.name]
}

module "redis_instance" {
  source = "git::https://github.com/microsoftexpert/terraform-google-redis-instance.git?ref=v1.0.0"

  name               = "app-cache"
  memory_size_gb     = 4
  authorized_network = module.vpc_network.id
  connect_mode       = "PRIVATE_SERVICE_ACCESS"

  depends_on = [module.psa_connection]
}
```

> ⚠️ `terraform-google-redis-instance`'s own SCOPE.md documents that Terraform does not auto-interpolate
> this dependency — the explicit `depends_on` above is required, or instance creation can race the
> peering.

</details>

<details><summary><strong>11 · Wiring into a Cloud SQL instance's private IP</strong></summary>

```hcl
module "psa_connection" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network.id
  reserved_peering_ranges = [google_compute_global_address.private_service_range.name]
}

module "cloud_sql_instance" {
  source = "git::https://github.com/microsoftexpert/terraform-google-cloud-sql-instance.git?ref=v1.0.0"

  #...additional resources omitted for brevity

  settings = {
    ip_configuration = {
      ipv4_enabled    = false
      private_network = module.vpc_network.self_link
    }
  }

  depends_on = [module.psa_connection]
}
```

> ⚠️ `terraform-google-cloud-sql-instance`'s own SCOPE.md documents the identical gap: the
> `google_sql_database_instance` resource does not auto-interpolate a dependency on this peering —
> the consuming composition must add this explicit `depends_on`, or instance creation can race the
> peering. Note Cloud SQL's `private_network` takes the VPC network's `self_link`, a different form
> from this module's own `network` input (`id`) — see that module's own SCOPE.md.

</details>

<details><summary><strong>12 · Troubleshooting an unestablished peering via the <code>peering</code> output</strong></summary>

```hcl
module "psa_connection" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network.id
  reserved_peering_ranges = [google_compute_global_address.private_service_range.name]
}

output "psa_peering_name" {
  value = module.psa_connection.peering
}
```

> ℹ️ Cross-reference `psa_peering_name` against `gcloud compute networks peerings list
> --network=<network-name>` to confirm the underlying `google_compute_network_peering` reached
> `ACTIVE` — a private-IP resource that intermittently fails to create is often traced back to a
> peering that never finished establishing.

</details>

<details><summary><strong>13 · Per-environment peerings (dev / staging / prod)</strong></summary>

```hcl
module "psa_connection_dev" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network_dev.id
  reserved_peering_ranges = [google_compute_global_address.psa_range_dev.name]
}

module "psa_connection_staging" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network_staging.id
  reserved_peering_ranges = [google_compute_global_address.psa_range_staging.name]
}

module "psa_connection_prod" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network_prod.id
  reserved_peering_ranges = [google_compute_global_address.psa_range_prod.name]

  deletion_policy = "PREVENT"
}
```

> 💡 Because this is a one-per-network resource (example 4), each environment's own VPC gets its
> own module instance — never a single shared instance across environments.

</details>

<details><summary><strong>14 · Why Filestore does NOT need this module</strong></summary>

```hcl
# terraform-google-filestore-instance attaches directly to a VPC network by bare NAME —
# it does not use Private Services Access at all, and its own SCOPE.md documents
# no google_service_networking_connection prerequisite.
module "filestore_instance" {
  source = "git::https://github.com/microsoftexpert/terraform-google-filestore-instance.git?ref=v1.0.0"

  #...additional resources omitted for brevity

  networks = {
    network = module.vpc_network.name # bare name, NOT this module's network id/peering output
  }
}
```

> ℹ️ Documented here to prevent a common false assumption: not every GCP service that attaches to a
> VPC network uses Private Services Access. Filestore's networking model is direct VPC attachment
> by name — confirmed by reading `terraform-google-filestore-instance/SCOPE.md` in full, which contains
> no mention of this resource at all. Only Cloud SQL and Redis (in the current catalog) document
> this peering as a prerequisite.

</details>

<details><summary><strong>15 · 🏗️ End-to-end composition</strong></summary>

Wires `terraform-google-vpc-network`'s `id` output into this module's `network` input, creates the
required companion `google_compute_global_address` inline (the confirmed catalog gap), and shows
the explicit `depends_on` a downstream Cloud SQL-style consumer needs — matching the exact ordering
caveat `terraform-google-cloud-sql-instance`'s own SCOPE.md/README already documents.

```hcl
module "vpc_network_prod" {
  source = "git::https://github.com/microsoftexpert/terraform-google-vpc-network.git?ref=v1.0.0"

  network_name = "prod-vpc"

  subnetworks = {
    "prod-app-use1" = {
      ip_cidr_range = "10.10.1.0/24"
      region        = "us-east1"
    }
  }
}

# Companion resource this module does not create — confirmed catalog gap, declared inline.
resource "google_compute_global_address" "private_service_range" {
  name          = "prod-psa-range"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16 # sized for ALL current + future private-IP resources on this VPC
  network       = module.vpc_network_prod.id
}

module "service_networking_connection_prod" {
  source = "git::https://github.com/microsoftexpert/terraform-google-service-networking-connection.git?ref=v1.0.0"

  network                 = module.vpc_network_prod.id
  reserved_peering_ranges = [google_compute_global_address.private_service_range.name]

  deletion_policy = "PREVENT" # this VPC has dependent private-IP resources — see example 6
}

module "cloud_sql_instance_prod" {
  source = "git::https://github.com/microsoftexpert/terraform-google-cloud-sql-instance.git?ref=v1.0.0"

  #...additional resources omitted for brevity

  settings = {
    ip_configuration = {
      ipv4_enabled    = false
      private_network = module.vpc_network_prod.self_link
    }
  }

  # REQUIRED — google_sql_database_instance does not auto-interpolate a dependency on this
  # peering (confirmed in terraform-google-cloud-sql-instance's own SCOPE.md); omitting this depends_on
  # lets instance creation race the peering.
  depends_on = [module.service_networking_connection_prod]
}

output "psa_peering_name" {
  value = module.service_networking_connection_prod.peering
}
```

> 🔒 `reserved_peering_ranges` above is sized `/16`, not `/24` — this one peering is shared by
> every current AND future private-IP resource on `prod-vpc`, and resizing it later is disruptive
> (see example 2). Deleting or recreating `service_networking_connection_prod` after
> `cloud_sql_instance_prod` exists can silently break that instance's private connectivity — this
> composition sets `deletion_policy = "PREVENT"` specifically to guard against that.

</details>

---

## 📥 Inputs

| Variable | Type | Default | Notes |
|---|---|---|---|
| `network` | `string` (`.id` form) | — (required) | Force-new in practice; `terraform-google-vpc-network`'s `id` output |
| `service` | `string` | `"servicenetworking.googleapis.com"` | House-defaulted judgment call — see Architecture Notes |
| `reserved_peering_ranges` | `list(string)` | — (required) | Names of pre-existing `google_compute_global_address` resources; sizing gotcha — see Example 2 |
| `deletion_policy` | `string` enum | `"DELETE"` | One of `DELETE` / `ABANDON` / `PREVENT`; `validation {}` enforced |
| `update_on_creation_fail` | `bool` | `false` | Opt-in creation-failure self-heal |
| `timeouts` | `object({ create, update, delete })` (all optional strings) | `null` | No documented provider default minutes exist to cite |

No `labels` variable — this resource has no tag-equivalent argument in the live schema (see
🧠 Architecture Notes).

<details><summary>Full <code>variables.tf</code> schema</summary>

```hcl
variable "network" {
  type = string
}

variable "service" {
  type    = string
  default = "servicenetworking.googleapis.com"
}

variable "reserved_peering_ranges" {
  type = list(string)

  validation {
    condition     = length(var.reserved_peering_ranges) > 0
    error_message = "reserved_peering_ranges: must contain at least one google_compute_global_address name."
  }
}

variable "deletion_policy" {
  type    = string
  default = "DELETE"

  validation {
    condition     = contains(["DELETE", "ABANDON", "PREVENT"], var.deletion_policy)
    error_message = "deletion_policy: must be one of \"DELETE\", \"ABANDON\", or \"PREVENT\"."
  }
}

variable "update_on_creation_fail" {
  type    = bool
  default = false
}

variable "timeouts" {
  type = object({
    create = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}
```

Full description heredocs (schema rationale, force-new notes, and the honesty caveats on `id`'s
format and `service`'s defaulting rationale) live in the real `variables.tf` — this block shows
structure only.

</details>

---

## 🧾 Outputs

| Output | Description | Sensitive? |
|---|---|---|
| `id` | Terraform-internal resource id — primary output (no `self_link` exists). **Exact format unconfirmed** — see Architecture Notes | No |
| `peering` | The underlying `google_compute_network_peering` connection name | No |

---

## 🧠 Architecture Notes

- **`network` takes the `.id` form, not `.self_link`.** Confirmed against the resource's own
 executable example, overriding ambiguous Argument Reference prose.
- **`id`'s exact format is not independently confirmed against a live applied instance.** The
 rendered Attributes Reference omits `id` entirely (only `peering` is listed); the Import section
 shows two possible string forms without stating which one `.id` resolves to post-creation. This
 library's plan-only posture (no `apply` is ever run from an authoring session) means this could
 not be settled this session — treat `id` as an opaque handle, not a parseable string, until an
 applied instance confirms the format.
- **No `self_link` output, no `labels` variable.** Both confirmed absent from the live schema —
 same house-sanctioned exemption already applied to `terraform-google-redis-instance` and
 `terraform-google-filestore-instance` (no self_link) and `terraform-google-log-sink`/
 `terraform-google-binary-authorization` (no labels).
- **`timeouts` docs-vs-schema discrepancy.** The rendered docs page has no Timeouts section; the
 schema-JSON fallback confirms the full `create`/`update`/`delete` block exists. Modeled per house
 rule that the binary schema is ground truth.
- **This is inherently a ONE-PER-NETWORK(+service) resource.** A second connection for the same
 network+service combination is a conflicting state, not a meaningful second peering — see Example
 4.
- **`reserved_peering_ranges` sizing must cover ALL current and future private-service-connected
 resources sharing this one peering.** Every Cloud SQL/Redis instance attached to the same VPC via
 Private Services Access draws from the same pool; resizing later is disruptive per the schema's
 own text. See Example 2.
- **No auto-interpolated `depends_on` for consumers.** Neither `google_sql_database_instance` nor
 `google_redis_instance` (in `PRIVATE_SERVICE_ACCESS` mode) auto-detects a dependency on this
 peering — the consuming composition must add an explicit `depends_on`, per both modules' own
 SCOPE.md language quoted in this module's own SCOPE.md. `terraform-google-filestore-instance` is not
 affected — see Example 14.
- **Companion-resource gap.** `google_compute_global_address` (`purpose = "VPC_PEERING"`,
 `address_type = "INTERNAL"`) is required and not created by this module nor any sibling module in
 the current catalog.
- **Deleting/recreating this resource can silently break every already-provisioned private-IP
 Cloud SQL/Redis instance that depends on the peering.** These consumers do not automatically
 re-establish the connection. Treat any change to an existing, in-use `network` or
 `reserved_peering_ranges` value as a deliberate, coordinated change-management event, not a
 routine update.
- **IAM propagation delay** (up to ~60 seconds) applies if a role grant and this connection's
 creation are composed in the same `apply`.

---

## 🧱 Design Principles

| Concern | Secure default | Opt-out (explicit) |
|---|---|---|
| `service` | Defaulted to `"servicenetworking.googleapis.com"` — the sole realistic value for this catalog's current/near-term producers | Caller overrides for a non-Google service producer |
| `deletion_policy` | Provider default `"DELETE"` — left as-is; this resource has no separate `deletion_protection` boolean to pair with, so a stacked `"PREVENT"` default would surprise a caller with a legitimate decommission need | Caller sets `"PREVENT"` explicitly once dependent private-IP resources exist (see Example 6) |
| `update_on_creation_fail` | `false` — no self-healing retry unless requested | Caller sets `true` explicitly |
| `labels` | N/A — this resource's live schema has no label/tag-equivalent argument at all; not this module declining to model one | N/A |
| `reserved_peering_ranges` cardinality | Type system requires at least one entry (`validation {}`); the caller must consciously choose sizing (no module-invented default range) | N/A — this is a structural safety check, not a security opt-out |

This module suite has no pre-existing Secure-by-default row for `google_service_networking_connection` —
every row above is a documented per-module extension decided during this module's authoring, per this
module suite's own convention to extend the house table when a resource isn't already covered.

---

## 🚀 Runbook

```powershell
cd terraform-google-service-networking-connection
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin `?ref=v1.0.0` in every `source` reference — never a branch. This library is plan-only; a human
applies from CI with valid Workload Identity Federation or ADC credentials.

---

## 🧪 Testing

`terraform validate` and `terraform fmt -check` confirm internal type/reference consistency and
canonical formatting — they cannot catch GCP API-level rejections this resource is particularly
prone to: a second connection conflicting with an existing one for the same network+service pair,
reserved-range quota exhaustion, an overlapping/invalid CIDR on the referenced
`google_compute_global_address`, or a downstream Cloud SQL/Redis `apply` racing this peering because
the consuming composition omitted its own `depends_on`. Only a real `terraform plan`/`apply` with
valid credentials against a real project exercises those. A clean `plan`/`apply` here also does not,
by itself, prove the peering reached a usable state for a downstream consumer — verify via the
`peering` output and `gcloud compute networks peerings list` (Example 12).

---

## 💬 Example Output

```
$ terraform output

id = "prod-vpc:servicenetworking.googleapis.com"
peering = "servicenetworking-googleapis-com"
```

> ℹ️ The `id` value shown here reflects ONE of the two documented import-string forms
> (`{{peering-network}}:{{service}}`) as a plausible illustration only — this module does not
> assert this is the confirmed post-creation format (see 🧠 Architecture Notes). Do not parse `id`
> for either embedded component in production code until independently confirmed.

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Consumer resource (Cloud SQL/Redis) private-IP creation fails intermittently | Peering not yet established / no `depends_on` in the consuming composition | Add an explicit `depends_on` referencing this module in the consuming composition (see Examples 10, 11, 15) |
| `apply` fails with a range-exhaustion or overlapping-allocation error | `reserved_peering_ranges` was sized too small for the number of private-IP resources sharing the peering | Add an additional `google_compute_global_address`/range entry (Example 3) going forward; resizing an existing range in place is not supported by this resource — plan capacity generously up front (Example 2) |
| `apply` fails saying a connection already exists for this network+service | A second module instance was declared against the same network+service pair | Remove the duplicate instance; add entries to the existing instance's `reserved_peering_ranges` instead (Example 4) |
| `plan` shows an "Unsupported argument" or similar structural error on `google_compute_global_address` | The companion resource was omitted, since no sibling module in this catalog creates it | Declare `google_compute_global_address` (`purpose = "VPC_PEERING"`, `address_type = "INTERNAL"`) inline in the calling composition (Quick Start) |
| A Cloud SQL/Redis instance that was working suddenly loses private connectivity | This connection was deleted or recreated (e.g. `network`/`reserved_peering_ranges` changed) without accounting for existing dependents | Treat any change to an in-use connection's `network` or `reserved_peering_ranges` as a coordinated change-management event; consider `deletion_policy = "PREVENT"` (Example 6) for VPCs with live dependents |
| A grant of `roles/compute.networkAdmin`/`roles/servicenetworking.admin` was just made and `apply` still fails with permission-denied | IAM propagation delay (up to ~60 seconds) | Re-run `apply`; do not treat this as a code defect |
| Filestore instance creation fails and this module is suspected | Misdiagnosis — Filestore does not depend on this peering (Example 14) | Check `terraform-google-filestore-instance`'s own SCOPE.md/Troubleshooting instead |

---

## 🔗 Related Docs

- [`google_service_networking_connection` resource reference](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_networking_connection)
- [Configure Private Services Access](https://cloud.google.com/vpc/docs/configure-private-services-access)
- `terraform-google-vpc-network` — the source of this module's `network` input
- `terraform-google-cloud-sql-instance` — a documented downstream consumer of this peering (operationally, via `depends_on`)
- `terraform-google-redis-instance` — a documented downstream consumer of this peering when `connect_mode = "PRIVATE_SERVICE_ACCESS"`
- This module's [`SCOPE.md`](./SCOPE.md)
