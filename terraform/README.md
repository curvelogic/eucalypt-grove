# Terraform from Eucalypt

> A compact eucalypt model → verbose **Terraform JSON** (`*.tf.json`) that
> `terraform` plans and applies directly.

## The corpus

Terraform configuration: DNS records, WAF rulesets, and the rest of a
cloud estate. People author this as HCL, or — when generating it — as
`*.tf.json`, which Terraform reads natively. Both are large, repetitive
and interlinked, and they must stay consistent with each other.

## The pain

HCL is awkward to *author* at scale: looping needs `count` / `for_each`
gymnastics, `dynamic` blocks and modules stand in for real functions, and
there are no first-class data structures, so the same values get repeated
across hundreds of resources. Generating `*.tf.json` by hand is worse —
it is verbose and the cross-references between resources are
stringly-typed (`"${aws_vpc.main.id}"`), so a typo fails late.

## The eucalypt approach

Eucalypt replaces HCL *authoring*; Terraform keeps its runtime graph,
state and providers. The split is deliberate:

- Values known at **generation** time (names, counts, tags, CIDR maths,
  zone / region fan-out) are computed in eucalypt and emitted as literal
  JSON.
- Values that only exist after **apply** (resource ids, ARNs) stay as
  Terraform `${...}` references, emitted through *handles*.

A constructor returns a handle, and downstream attributes are read
through it — `zone.id` becomes `"${data.cloudflare_zone.main.id}"`, and a
typo (`zone.idd`) is a eucalypt error rather than a silently broken
string. For Cloudflare's WAF, wirefilter expressions are *composed* from
helpers rather than hand-written:

```eu
waf.all-of[
  waf.path-prefix("/admin"),
  waf.negate(waf.ip-in-cidrs(office-cidrs)),
]
# → (starts_with(http.request.uri.path, "/admin")) and (not (ip.src in {203.0.113.0/24 ...}))
```

## Modules

| File | |
|------|---|
| `tf.eu` | Provider-agnostic core: `ref` / handles, `resource` / `data` node constructors, `document` assembly, and the other top-level blocks (`provider`, `terraform-settings`, `variable`, `output`, `locals`). |
| `cloudflare.eu` | Cloudflare DNS — zone lookup and A/AAAA/CNAME/TXT/MX records (provider **v5**). |
| `cloudflare-waf.eu` | Cloudflare WAF / rate-limiting — `cloudflare_ruleset` constructors plus a wirefilter expression builder (`all-of`, `path-prefix`, `negate`, `country-in`, ...). |
| `cloudflare-workers.eu` | Cloudflare Workers dev platform — KV / R2 / D1 storage, a `cloudflare_workers_script` with typed `bindings` (KV / R2 / D1 / plain-text / secret / service), and `cloudflare_workers_route`. Bindings thread the storage handles' apply-time ids. |
| `github.eu` | GitHub (provider **v6**, `integrations/github`) — repositories, branch protection (by repo node id), teams + repository access, collaborators, and Actions secrets. The first non-Cloudflare provider — same `tf.eu` core, confirming it is genuinely provider-agnostic. |
| `aws.eu` | AWS (provider **v6**, `hashicorp/aws`) — the VPC networking stack: VPC, public + private subnets, internet gateway, NAT gateways with Elastic IPs, route tables / routes, associations, and security groups with `ingress` / `egress` (including SG-to-SG references). Exercises the handle pattern at scale, plus availability-zone fan-out and generation-time CIDRs — all on the same unchanged `tf.eu` core. |
| `aws-s3.eu` | AWS S3 (provider **v6**) — buckets plus the modern split-out config resources (`_versioning`, `_server_side_encryption_configuration`, `_public_access_block`, `_lifecycle_configuration`, `_policy`). One bucket handle wires every config resource — in HCL each repeats `bucket = aws_s3_bucket.x.id` — and policy documents are authored as eucalypt data, JSON-encoded with `render-as` at the boundary. `private-bucket` hardens a bucket in one call. |
| `aws-ec2.eu` | AWS EC2 (provider **v6**) — compute on a VPC: an `aws_ami` data source, key pairs, instances (in a subnet, by AMI handle), launch templates and autoscaling groups (across a list of subnet handles), and EBS volumes with attachments. Instances and the ASG reference subnets, security groups and the AMI by handle. |
| `aws-iam.eu` | AWS IAM (provider **v6**) — roles, service trust policies (`assume-role`), and managed-policy attachments. Policies are eucalypt data, JSON-encoded at the boundary; `service-role` assembles a role plus its attachments in one call. |
| `aws-eks.eu` | AWS EKS (provider **v6**) — a Kubernetes cluster with two kinds of compute: a managed `node-group` on EC2 and a `fargate-profile` for serverless pods. Pulls VPC subnets (`aws.eu`) and IAM roles (`aws-iam.eu`) together by handle — the cross-module story end to end. |
| `aws-rds.eu` | AWS RDS (provider **v6**) — a database instance in a VPC: a DB subnet group across private subnets, a parameter group, and an `aws_db_instance` wired to them by handle. The master password is left to RDS (`manage_master_user_password`), so no secret appears in the JSON. |
| `aws-cloudfront.eu` | AWS CloudFront (provider **v6**) — a CDN distribution in front of a private S3 bucket via an Origin Access Control. Origin domain, OAC id and distribution ARN are threaded by handle; `s3-origin` / `cache-behavior` helpers tame the deeply nested distribution, and the S3 bucket policy admits exactly this distribution by ARN. |
| `gcp.eu` | GCP networking (Google provider **v6**, `hashicorp/google`) — a global network, regional subnetworks, tag-targeted firewall rules, and Cloud NAT (router + NAT) for private egress. A second cloud, with a structurally different model (global net, regional subnets, network firewall by tag), on the same unchanged `tf.eu` core. |
| `gcp-storage.eu` | GCP Cloud Storage (Google provider **v6**) — a `google_storage_bucket` and an IAM member. A deliberate contrast with `aws-s3.eu`: GCS folds versioning, lifecycle and access controls *into* the bucket, so one constructor replaces S3's family of six. |
| `gcp-compute.eu` | GCP Compute Engine (Google provider **v6**) — a `google_compute_image` data source, instances, and a fleet (instance template + managed instance group), with `boot-disk` / `template-disk` helpers for the nested disk blocks. The GCE counterpart of `aws-ec2.eu`, composed onto `gcp.eu`. |
| `gcp-gke.eu` | GCP GKE (Google provider **v6**) — a `google_container_cluster` (default node pool removed) and `google_container_node_pool`. Notably simpler than EKS: GKE manages control-plane IAM itself, so a cluster needs only its network and subnet — no hand-wired service roles. |

## Running

From this directory:

```sh
eu test tests.eu                               # run the invariants
eu check --strict *.eu examples/*.eu           # type-check the modules
eu -j examples/cloudflare-dns.eu > dns.tf.json # render an example to Terraform JSON
eu -j examples/cloudflare-waf.eu > waf.tf.json
eu -j examples/cloudflare-workers.eu > workers.tf.json
eu -j examples/github.eu > github.tf.json
eu -j examples/aws-vpc.eu > vpc.tf.json
eu -j examples/aws-s3.eu > s3.tf.json
eu -j examples/aws-ec2.eu > ec2.tf.json
eu -j examples/aws-eks.eu > eks.tf.json
eu -j examples/aws-rds.eu > rds.tf.json
eu -j examples/aws-cloudfront.eu > cloudfront.tf.json
eu -j examples/gcp-network.eu > gcp-network.tf.json
eu -j examples/gcp-storage.eu > gcp-storage.tf.json
eu -j examples/gcp-compute.eu > gcp-compute.tf.json
eu -j examples/gcp-gke.eu > gcp-gke.tf.json
terraform init && terraform validate           # offline; no credentials needed
```

Credentials are read from the provider's standard environment
(`CLOUDFLARE_API_TOKEN`, `GITHUB_TOKEN`, `AWS_PROFILE` / `AWS_ACCESS_KEY_ID`,
GCP Application Default Credentials) at apply time; no secrets appear in
the generated JSON.

## Examples

- `examples/cloudflare-dns.eu` — a handful of records defined once and
  fanned across every zone: two domains × eight records → sixteen
  `cloudflare_dns_record` resources, each wired to the right zone handle.
- `examples/cloudflare-waf.eu` — an edge-security baseline (WAF custom
  rules + a rate-limit rule) as `cloudflare_ruleset` resources across
  every zone, with expressions composed from the wirefilter helpers.
- `examples/cloudflare-workers.eu` — a Worker wired to a KV namespace, an
  R2 bucket and a D1 database by handle (each binding threads the
  resource's apply-time id), plus a secret from a Terraform variable and a
  route tying the script to a zone.
- `examples/github.eu` — a repository with everything wired to it by
  handle: branch protection by the repo's node id, a team's access by the
  team id and repo name, a collaborator, and an Actions secret from a
  Terraform variable.
- `examples/aws-vpc.eu` — a two-tier VPC across three AZs: public subnets
  (internet gateway + route) and private subnets (a per-AZ NAT gateway +
  Elastic IP for outbound egress), plus web and app security groups (the
  app tier wired to the web SG by handle). Every CIDR and AZ is computed at
  generation time and the whole per-AZ fan-out is an ordinary `map`; it
  renders to 30 resources.
- `examples/aws-s3.eu` — two buckets: a `logs` bucket with versioning,
  encryption, a locked public-access block and lifecycle rules spelt out
  as individual resources, and an `assets` bucket hardened in one
  `private-bucket` call, plus a TLS-only bucket policy (the
  `aws:SecureTransport` condition key written as a single-quoted
  identifier, the document JSON-encoded). 10 resources.
- `examples/aws-ec2.eu` — an app tier on a VPC: an AMI lookup, a key pair,
  a web fleet (launch template + autoscaling group across two AZs, with
  `user_data` base64-encoded at generation time), and a stateful instance
  with an attached EBS volume — all compute wired to the network by handle.
  10 resources + 2 data sources.
- `examples/aws-eks.eu` — an EKS cluster composed from three modules: a VPC
  and subnets (`aws.eu`), three IAM service roles (`aws-iam.eu`), and the
  cluster with a managed node group and a Fargate profile (`aws-eks.eu`),
  every ARN and subnet id threaded by handle. 14 resources + 1 data source.
- `examples/aws-rds.eu` — a PostgreSQL instance on a VPC: a DB subnet group
  across two AZs, a parameter group and a security group, all wired into
  the instance by handle, with the master password managed by RDS (none in
  the JSON). 7 resources + 1 data source.
- `examples/aws-cloudfront.eu` — a private S3 site fronted by CloudFront
  through an Origin Access Control, with a bucket policy admitting exactly
  that distribution by ARN — the bucket / OAC / distribution triangle wired
  entirely by handle. 7 resources.
- `examples/gcp-network.eu` — the AWS-VPC example's GCP counterpart: a
  global network, one regional subnet (no per-AZ fan-out), tag-targeted
  firewall rules, and Cloud NAT — the same handle wiring against a
  different network model. 6 resources.
- `examples/gcp-storage.eu` — a versioned, lifecycle-managed data-lake
  bucket as a single `google_storage_bucket` (config inline, unlike S3),
  with a service account granted access by handle. 2 resources.
- `examples/gcp-compute.eu` — the AWS-EC2 example's GCP counterpart: a
  Debian image by data source, a bastion instance, and a web fleet
  (instance template + managed instance group) with a plain-text startup
  script computed at generation time. 6 resources + 1 data source.
- `examples/gcp-gke.eu` — a VPC-native GKE cluster and node pool, with pods
  and services in named secondary ranges on the subnet and — unlike the EKS
  example — no hand-wired IAM roles. 4 resources.

## Types

The modules are type-annotated and checked with `eu check --strict`
(eu 0.8). Prose shape descriptions are now checked types: `Node` and
`Document` in `tf.eu`; `Expr` and `Rule` in the WAF module. Enum-like
fields are **symbol unions** — `Action` and `Phase` (WAF), `BindingType`
(Workers), `Permission` (GitHub), and `VersioningStatus` (S3). Symbols are Eucalypt's enum idiom, and they
render to the strings Terraform expects at the JSON boundary
(`:block` → `"block"`), so the source stays idiomatic and a typo is caught
before `terraform` ever sees it:

```eu
waf.rule(:blvck, { ... })                              # type error: not an Action
waf.ruleset(n, s, { phase: :http_ratelimited, ... })  # type error: not a Phase
w.kv-binding wired as type :kv_nmspace                 # type error: not a BindingType
```

CI type-checks the project alongside the tests, so the annotations stay
honest. The unions are defined as `types:` aliases (e.g.
`Action: ":block | :log"`).

Not every domain has enums: `aws.eu` networking is free-form CIDRs and
ports, so its safety comes from the `Node` handle types (a mistyped
cross-reference is an error) and from required opts fields — `vpc` and
`subnet` annotate their options as `{{cidr_block: string, ..}}`, so a
subnet with no CIDR fails `check`. `aws-s3.eu` and `aws-iam.eu` lean on the
same handles, and on `render-as(:json)` to turn a policy *document* into
the string the provider wants — so a bucket policy or an IAM trust policy
is ordinary eucalypt data, checked like any other value, not an opaque
blob.

## Roadmap

**Next:**

- More GCP — Cloud SQL, load balancing, and IAM service accounts.
  (Networking, storage, Compute Engine and GKE now mirror the AWS estate.)
- More AWS — ECS / Fargate services, ElastiCache, Route 53, and deeper IAM
  (inline policies, OIDC).
- More Cloudflare — Zero Trust / Access, load balancing, account / ops.
- Beyond Terraform — non-Terraform targets such as cloud-init and Tailscale
  ACLs: a different kind of output for the same compact models.

With Cloudflare, GitHub, AWS and now GCP all sharing one unchanged `tf.eu`
core, the provider-agnostic claim holds in practice — and GCP is the
sharpest test yet, since its model differs from AWS in *shape* (global
networks, regional subnets, tag-targeted firewalls, Cloud NAT), not just
in resource names. Adding a provider is still mostly constructor data
entry. The compute modules push further on *composition*: `aws-eks.eu`
pulls a VPC (`aws.eu`), IAM roles (`aws-iam.eu`) and the cluster's own
node-group and Fargate compute into one model, every cross-reference
threaded by handle rather than written out as a matching ARN string. GCP
now spans the same breadth — networking, storage, Compute Engine and GKE —
and `gcp-gke.eu` makes the simpler case: GKE manages its own IAM, so its
cluster composes just a network and a subnet.

**Possible improvements** (raised, not scheduled):

- A `merge-with` / `deep-merge-with` prelude primitive, and a
  collision-detecting `document` — a duplicate resource address should be
  a typed error, not a silently dropped resource.
- `terraform validate` in CI, against the real provider schemas.
