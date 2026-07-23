# Eucalypt Grove

> A grove of worked [eucalypt](https://github.com/curvelogic/eucalypt) projects —
> compact, reviewable models that generate, derive, validate and transform the
> verbose structured files people otherwise maintain by hand.

## What is this?

Eucalypt is a lazy functional language for generating, templating and transforming
structured data (YAML, JSON, TOML, XML, CSV, EDN, text). **Eucalypt
Grove** is a *contrib*-style collection of non-trivial, real-world
inspired examples of using it.

Almost every project here has the same shape:

> a small, human-authored declarative model → expand / derive / validate →
> a verbose, interlinked artefact that must stay consistent.

That shape recurs across infrastructure, creative tooling and security, which is why
one toolset can span such different domains. Each project takes a domain where people
hand-maintain large, repetitive, error-prone files and shows how a compact eucalypt
model can produce them instead.

Two jobs:

1. **Showcase** — substantial examples proving eucalypt is a general structured-data
   tool, not just an infra-YAML templater.
2. **Exercise** — real usage that stress-tests the language and prelude and acts as a
   living regression corpus.

See [`PLAN.md`](PLAN.md) for the full vision, the idea compendium, and the roadmap.

## Layout

```
eucalypt-grove/
├── README.md            # this file
├── CONTRIBUTING.md      # project layout + coding conventions
├── PLAN.md              # vision, idea compendium, roadmap (the seed brief)
├── lib/                 # shared eucalypt helpers (e.g. xml.eu)
├── _template/           # copy to start a new project
└── <project>/           # one directory per project
    ├── README.md
    ├── <project>.eu
    ├── examples/
    └── tests.eu
```

## Running

Install the `eu` binary — the grove tracks the **latest** eu release and now
needs **0.11+** (the XML-like operator syntax in `lib/xml.eu` relies on a parser
fix from 0.11); see the
[eucalypt releases](https://github.com/curvelogic/eucalypt/releases). Then, from a
project directory:

```sh
eu <project>.eu                 # render the default target (YAML)
eu -t <target> <project>.eu     # render a named target
eu list-targets <project>.eu    # list available targets
eu test tests.eu                # run the project's test-* targets
```

Wrap long renders in `timeout`. Examples that use IO need `--allow-io` / `-I`.

## Roadmap

The build proceeds in phases (see [`PLAN.md`](PLAN.md) §4 for detail and rationale):

- **Phase 0 — first showcase:** a self-contained "one model → many outputs" project
  (music: scales / chords / progressions → ABC + LilyPond).
- **Phase 1 — supply-chain security:** SBOM → CVSS → VEX, introducing the shared
  `lib/xml.eu` emitter.
- **Phase 2 — infrastructure:** Kubernetes manifests + overlays; monitoring mixins
  (Prometheus rules + Grafana from one model).
- **Phase 3 — diagrams, creative & GRC:** diagrams-as-code, game data / statblocks,
  OSCAL, Sigma.
- **Phase 4 — capstones:** Backstage catalog and threat-model-as-code, each
  "one model → the whole platform / threat model".

## Status

Pre-release. The repository goes public once at least one project is complete
end-to-end (see [`CONTRIBUTING.md`](CONTRIBUTING.md#acceptance-criteria)) and CI is
green on `main`.

## Continuous integration

CI installs the latest `eu` release and runs every
`*/tests.eu`. See [`.github/workflows/ci.yml`](.github/workflows/ci.yml).

## Licence

Licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or
  <http://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or
  <http://opensource.org/licenses/MIT>)

at your option.

Unless you explicitly state otherwise, any contribution intentionally submitted
for inclusion in the work by you, as defined in the Apache-2.0 licence, shall be
dual licensed as above, without any additional terms or conditions.
