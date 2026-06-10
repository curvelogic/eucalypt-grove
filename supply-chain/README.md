# supply-chain — CVSS scoring, SBOM and VEX

A connected supply-chain security pipeline: **score** vulnerabilities (CVSS) →
**inventory** components (SBOM) → **triage and publish** exploitability (VEX). It
is built in stages.

> **Status.** All three Phase 1 stages are complete: **CVSS** v3.1 scoring and
> triage, **SBOM** authoring and merging (CycloneDX 1.6 + SPDX 2.3), and **VEX**
> (OpenVEX, CSAF 2.0 and CycloneDX-VEX from one triage model). See the repository
> `PLAN.md` §4.2 (Phase 1).
>
> The three VEX formats are all JSON-native (CSAF 2.0 is JSON, not XML), so the
> planned shared `lib/xml.eu` emitter is deferred to a genuinely XML-targeting
> project rather than built speculatively here.

## Layout

| File | Role |
|------|------|
| [`cvss.eu`](cvss.eu) | The CVSS v3.1 library: vector parsing + base / temporal / environmental scoring + severity. |
| [`sbom.eu`](sbom.eu) | The SBOM library: a canonical component model, merge-by-purl, and CycloneDX 1.6 / SPDX 2.3 emitters. |
| [`vex.eu`](vex.eu) | The VEX library: a canonical triage model and OpenVEX / CSAF 2.0 / CycloneDX-VEX emitters. |
| [`examples/triage.eu`](examples/triage.eu) · [`triage.md`](examples/triage.md) | CVSS worked example: findings scored and ranked (`:main`, `:report`), and the rendered report. |
| [`examples/inventory.eu`](examples/inventory.eu) | SBOM worked example: two dependency feeds merged (`:main` CycloneDX, `:spdx`, `:inventory`). |
| [`examples/vex.eu`](examples/vex.eu) | VEX worked example: the orders-service triage (`:main` OpenVEX, `:csaf`, `:cyclonedx`, `:audit`). |
| [`examples/orders-service.*.json`](examples/) | The rendered documents: CycloneDX / SPDX SBOMs and the OpenVEX / CSAF / CycloneDX-VEX advisories. |
| [`tests.eu`](tests.eu) | CVSS scores vs FIRST values; SBOM merge / emission / integrity; VEX multi-format rendering. |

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

## Stage 3 — VEX (exploitability triage)

### Corpus & pain

A scanner says a component *contains* a vulnerable dependency; VEX says whether
that vulnerability is actually *exploitable in this product* — so teams can
suppress the noise (most matches are `not_affected`). The catch is **three
competing formats** — OpenVEX, CSAF 2.0 and CycloneDX-VEX — each with its own
vocabulary for the same few facts, so the same judgement is re-encoded (and
drifts) per consumer.

### Why eucalypt fits

One canonical triage statement — `{ vuln, products, status, justification?,
impact?, action? }` — renders to all three:

- the format vocabularies genuinely differ, and the mapping tables make that
  explicit. The status `:fixed` is OpenVEX `fixed`, CycloneDX `resolved`, CSAF
  `fixed`; the justification `:vulnerable-code-not-in-execute-path` is OpenVEX
  `vulnerable_code_not_in_execute_path` but CycloneDX `code_not_reachable`;
- CSAF's internal `product_id` indirection (purls → `PROD-n`, referenced from
  `product_status` and `flags`) is generated, not hand-maintained;
- an **integrity invariant** checks every statement references a real SBOM
  component purl — so the advisory can't name a component that isn't shipped.

### Running

```sh
eu -j examples/vex.eu               # OpenVEX v0.2.0
eu -j -t csaf examples/vex.eu       # CSAF 2.0
eu -j -t cyclonedx examples/vex.eu  # CycloneDX-VEX
eu -t audit examples/vex.eu         # the triage as data + the integrity check
```

```eu
{ import: "vex.eu" }

statements: [
  { vuln: "CVE-2021-44228" products: ["pkg:maven/.../log4j-core@2.17.1"] status: :fixed },
  { vuln: "CVE-2016-1000027" products: ["pkg:maven/.../spring-core@5.3.21"]
    status: :not-affected justification: :vulnerable-code-not-in-execute-path }
]
advisory: statements openvex({ id: "https://…/vex/1" author: "…" timestamp: "…" })
```

The example triages four CVEs against the orders-service inventory — one per
status (`fixed`, `not-affected`, `under-investigation`, `affected`) — and the
rendered [`orders-service.openvex.json`](examples/orders-service.openvex.json),
[`.csaf.json`](examples/orders-service.csaf.json) and
[`.cyclonedx-vex.json`](examples/orders-service.cyclonedx-vex.json) are the three
advisories produced from that one model.

---

## Tests

```sh
eu test tests.eu
```

The suite checks the CVSS scores (base, scope-changed and the 10.0 ceiling,
temporal reduction, environmental re-scoring, severity bands, float-safe
`roundup`, parsing) against known FIRST values; for the SBOM, purl construction,
normalisation defaults, the merge (licence + hash union), the CycloneDX / SPDX
envelopes, a content-addressed **order-independent** serial, and its integrity
invariants; and for VEX, the OpenVEX envelope, the **per-format vocabulary
mapping** of one statement, CSAF product-id assignment, and the SBOM-reference
invariant (including that a dangling purl is caught).

## Roadmap (this project)

1. **CVSS** — done: parse a vector, score base / temporal / environmental, rank a triage.
2. **SBOM** — done: merge dependency feeds by purl, emit CycloneDX 1.6 and SPDX 2.3.
3. **VEX** — done: one triage model → OpenVEX, CSAF 2.0 and CycloneDX-VEX (all JSON),
   asserting every statement references a real SBOM component.

Phase 1 is complete. The shared `lib/xml.eu` emitter the original plan slated for
this cluster is unnecessary — all of CycloneDX, SPDX, OpenVEX and CSAF 2.0 are
JSON — and is better landed alongside a project whose target really is XML.
