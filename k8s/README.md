# Kubernetes from Eucalypt

> A compact eucalypt model → multi-document Kubernetes **manifests** that
> `kubectl apply` takes directly.

## The corpus

A running app on Kubernetes is several objects that must agree — a
Deployment, a Service, a ConfigMap — repeated for every app and every
environment, as YAML.

## The pain

The objects cross-reference by *convention*, not by type. A Deployment's
pod labels must match its own `selector.matchLabels` **and** its Service's
`selector`; get one wrong and the Service silently routes to nothing.
Per-environment variants (dev / staging / prod) are managed by kustomize
overlays or templating tools bolted onto YAML. And YAML has no functions,
so the boilerplate — `apiVersion`, `kind`, `metadata` — is copied
everywhere.

## The eucalypt approach

- **Consistency by construction** — the labels are derived once from the
  workload name (`app-labels`) and wired into the Deployment metadata, its
  selector and its pod template, and into the Service's selector. The
  selector-doesn't-match-the-pods bug can't be written.
- **Overlays as a real merge** — a base resource plus a small block of
  per-environment differences, composed with `<<` (deep merge): the
  kustomize base/overlay pattern without a separate tool or
  strategic-merge YAML.
- **Real functions** — `deployment`, `service`, `configmap` are functions,
  so the boilerplate lives in one place.

Output is the `---`-separated multi-document YAML `kubectl apply -f`
accepts, produced with `eu -x text`.

## Modules

| File | |
|------|---|
| `k8s.eu` | `app-labels` (the shared label block), `container`, `deployment` (labels wired to selector + pod template), `service` (selector wired to the workload's labels), `configmap`, and `manifest` (render a list of resources to multi-document YAML). |

## Running

From this directory:

```sh
eu test tests.eu                                     # run the invariants
eu check --strict *.eu examples/*.eu                 # type-check
eu -x text examples/web-app.eu | kubectl apply -f -  # apply a manifest
eu -x text examples/web-app.eu > web-app.yaml        # ... or write it out
eu examples/overlays.eu                              # a dev/prod map of manifests
```

## Examples

- `examples/web-app.eu` — a Deployment, a Service and a ConfigMap for one
  app: the labels are derived once and wired into the Deployment's selector
  and pod template and the Service's selector (so they cannot drift), and
  the ConfigMap name is computed once and reused in the Deployment's
  `envFrom`.
- `examples/overlays.eu` — one base Deployment + Service, specialised into
  `dev` and `prod` by deep-merging a small overlay onto the base spec
  (replicas, rollout strategy) — the kustomize base/overlay pattern as a
  plain merge, with `map-values` rendering one manifest per environment.

## Not Terraform, not cloud-init

Like Terraform, these manifests cross-reference (labels ↔ selectors); like
cloud-init, the output is YAML with no apply-time handles. The lever here
is a third one: **derivation** — computing the labels once and wiring them
everywhere, so consistency is structural rather than checked. Same toolkit
(blocks, functions, a real merge), a different failure mode designed out.
