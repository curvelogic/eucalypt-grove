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
terraform init && terraform validate           # offline; no credentials needed
```

Credentials are read from the provider's standard environment
(`CLOUDFLARE_API_TOKEN`, `GITHUB_TOKEN`, `AWS_PROFILE` / `AWS_ACCESS_KEY_ID`)
at apply time; no secrets appear in the generated JSON.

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
  `aws:SecureTransport` condition key built with `block` + `sym`, the
  document JSON-encoded). 10 resources.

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
subnet with no CIDR fails `check`. `aws-s3.eu` leans on the same handles,
and on `render-as(:json)` to turn a policy *document* into the string the
provider wants — so a bucket policy is ordinary eucalypt data, checked
like any other value, not an opaque blob.

## Roadmap

**Next:**

- More AWS — EC2, EKS / Fargate, then IAM and RDS. (`aws-vpc.eu` covers
  public + private subnets; `aws-s3.eu` covers buckets and their config
  resources.)
- More Cloudflare — Zero Trust / Access, load balancing, account / ops.

With Cloudflare, GitHub and AWS all sharing one unchanged `tf.eu` core,
the provider-agnostic claim holds in practice — adding a provider is
mostly constructor data entry. `aws-s3.eu` is the latest: it leans on the
same handle pattern to wire S3's many split-out config resources to a
single bucket, and on `render-as(:json)` to author policy documents as
data rather than opaque strings.

**Possible improvements** (raised, not scheduled):

- A `merge-with` / `deep-merge-with` prelude primitive, and a
  collision-detecting `document` — a duplicate resource address should be
  a typed error, not a silently dropped resource.
- `terraform validate` in CI, against the real provider schemas.
