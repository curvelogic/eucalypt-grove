# supply-chain — CVSS scoring, SBOM and VEX

A connected supply-chain security pipeline: **score** vulnerabilities (CVSS) →
**inventory** components (SBOM) → **triage and publish** exploitability (VEX). It
is built in stages.

> **Status.** Stage 1 — **CVSS** v3.1 scoring and triage — and stage 2 — **SBOM**
> authoring and merging (CycloneDX 1.6 + SPDX 2.3) — are complete. VEX (OpenVEX,
> then CSAF / CycloneDX-VEX, which will introduce the shared `lib/xml.eu` emitter)
> follows. See the repository `PLAN.md` §4.2 (Phase 1).

## Layout

| File | Role |
|------|------|
| [`cvss.eu`](cvss.eu) | The CVSS v3.1 library: vector parsing + base / temporal / environmental scoring + severity. |
| [`sbom.eu`](sbom.eu) | The SBOM library: a canonical component model, merge-by-purl, and CycloneDX 1.6 / SPDX 2.3 emitters. |
| [`examples/triage.eu`](examples/triage.eu) | CVSS worked example: findings scored and ranked, exposing `:main` and `:report`. |
| [`examples/triage.md`](examples/triage.md) | The ranked triage report rendered from the example. |
| [`examples/inventory.eu`](examples/inventory.eu) | SBOM worked example: two dependency feeds merged, exposing `:main` (CycloneDX), `:spdx` and `:inventory`. |
| [`examples/orders-service.cdx.json`](examples/orders-service.cdx.json) · [`.spdx.json`](examples/orders-service.spdx.json) | The CycloneDX and SPDX documents rendered from the example. |
| [`tests.eu`](tests.eu) | CVSS scores asserted against known FIRST values; SBOM merge / emission / integrity invariants. |

---

## Stage 1 — CVSS scoring & triage

### Corpus & pain

A CVSS vector — `CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:C/C:H/I:H/A:H` — is a brittle,
information-dense string. People paste it into an online calculator and trust the
number. Worse, the **temporal** (is there a fix? a working exploit?) and
**environmental** (how exposed is *this* asset, how much do we care about its
confidentiality?) re-scoring that turns a generic CVSS into a *prioritised* list
for your organisation is rarely automated — so triage is done by eyeballing base
scores, which over- and under-states real risk.

### Why eucalypt fits

CVSS is arithmetic, and eucalypt is a computation engine — so the scoring becomes
a small, reviewable, **verifiable** model rather than a black-box calculator:
`parse-vector` turns the string into a metric map; `base-score` /
`temporal-score` / `environmental-score` implement the FIRST v3.1 formulas with
exact maths (`÷`, real `^`) and the spec's float-safe `roundup`; one model then
drives a **ranked triage report**. Every score in `tests.eu` is checked against
the official FIRST calculator.

### Running

```sh
eu examples/triage.eu             # the ranked findings as data (YAML)
eu -t report examples/triage.eu   # a markdown triage table
```

```eu
{ import: "cvss.eu" }
result: score("CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:C/C:H/I:H/A:H")
# => { base: 10.0, temporal: 10.0, environmental: 10.0, severity: :critical, ... }
```

Environmental re-scoring **reorders** the list. In the example, Heartbleed's base
score (7.5) is below Spring4Shell's (9.8) — but because Heartbleed guards a
secrets store (`CR:H`) it re-scores to **9.3**, while Spring4Shell has an official
fix (`RL:O`) and drops to **9.1**. Ranked by environmental score, Heartbleed is
remediated first — the per-org judgement a base-score list misses.

---

## Stage 2 — SBOM authoring & merging

### Corpus & pain

A software bill of materials is large, repetitive JSON (or XML) whose component
data is rarely complete from a single source: a **package manifest** knows
ecosystems, coordinates and declared licences; a **binary scanner** knows artefact
hashes. Assembling and de-duplicating those feeds by hand is fiddly and
error-prone, and consumers want *different* standards — CycloneDX here, SPDX
there — so the same inventory is maintained twice and drifts.

### Why eucalypt fits

This is import-transform-export with a computation core:

- one **canonical component model** (`component` normalises a raw record, deriving
  its [package URL](https://github.com/package-url/purl-spec));
- `merge-boms` groups the feeds **by purl** and unions them — deep-merging hash
  blocks and set-unioning licences — so each component ends up with *both* its
  licence (from the manifest) and its hash (from the scanner);
- the same merged model emits **CycloneDX 1.6** *and* **SPDX 2.3** from one source
  (`one model → many formats`);
- serial numbers / document namespaces are content-addressed with `str.sha256`, so
  output is deterministic and diffable;
- **integrity invariants** — every component is identified, purls are unique, and
  every dependency reference resolves.

### Running

```sh
eu -j examples/inventory.eu            # CycloneDX 1.6 (JSON)
eu -j -t spdx examples/inventory.eu    # SPDX 2.3 (JSON)
eu -t inventory examples/inventory.eu  # the merged canonical components (YAML)
```

```eu
{ import: "sbom.eu" }

manifest: [component({ ecosystem: :npm name: "lodash" version: "4.17.21" licenses: ["MIT"] })]
scan:     [component({ ecosystem: :npm name: "lodash" version: "4.17.21" hashes: { SHA-256: "…" } })]

merged: merge-boms([manifest, scan])   # lodash now carries both its licence and its hash
bom:    merged cyclonedx({ name: "my-app" version: "1.0.0" timestamp: "2026-06-09T12:00:00Z" })
```

The example merges five dependencies across two ecosystems (`maven`, `npm`) from a
manifest feed and a scanner feed; the rendered
[`orders-service.cdx.json`](examples/orders-service.cdx.json) and
[`orders-service.spdx.json`](examples/orders-service.spdx.json) are the two
standards produced from that one model.

---

## Tests

```sh
eu test tests.eu
```

The suite checks the CVSS scores (base, scope-changed and the 10.0 ceiling,
temporal reduction, environmental re-scoring, severity bands, float-safe
`roundup`, parsing) against known FIRST values; and for the SBOM, purl
construction, normalisation defaults, the merge (licence + hash union), the
CycloneDX / SPDX envelopes, a content-addressed **order-independent** serial, and
the integrity invariants (identified, unique purls, dependencies resolve).

## Roadmap (this project)

1. **CVSS** — done.
2. **SBOM** — done: merge dependency feeds by purl, emit CycloneDX 1.6 and SPDX 2.3.
3. **VEX** — one triage model → OpenVEX (JSON), then CSAF / CycloneDX-VEX (XML, via
   the shared `lib/xml.eu`), asserting every VEX statement references a real SBOM
   component. The CVSS scores feed the triage decisions here.
