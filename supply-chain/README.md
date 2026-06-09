# supply-chain — CVSS scoring, SBOM and VEX

A connected supply-chain security pipeline: **score** vulnerabilities → inventory
components (SBOM) → triage and publish exploitability (VEX). It is built in
stages; this first stage is the **CVSS v3.1 calculator and triage report**.

> **Status.** Stage 1 — CVSS — is complete. SBOM (CycloneDX JSON) and VEX
> (OpenVEX, then CSAF/CycloneDX-VEX, which will introduce the shared
> `lib/xml.eu` emitter) follow. See the repository `PLAN.md` §4.2 (Phase 1).

## Corpus & pain

A CVSS vector — `CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:C/C:H/I:H/A:H` — is a brittle,
information-dense string. People paste it into an online calculator and trust the
number. Worse, the **temporal** (is there a fix? a working exploit?) and
**environmental** (how exposed is *this* asset, how much do we care about its
confidentiality?) re-scoring that turns a generic CVSS into a *prioritised* list
for your organisation is rarely automated — so triage is done by eyeballing base
scores, which over- and under-states real risk.

## Why eucalypt fits

CVSS is arithmetic, and eucalypt is a computation engine — so the scoring becomes
a small, reviewable, **verifiable** model rather than a black-box calculator:

- `parse-vector` turns the string into a metric map;
- `base-score` / `temporal-score` / `environmental-score` implement the FIRST
  v3.1 formulas with exact maths (`÷`, real `^`) and the spec's float-safe
  `roundup`;
- one model then drives a **ranked triage report** — the same findings as data
  (YAML) or a markdown table — ranked by the per-organisation environmental
  score, not the generic base.

Every score in `tests.eu` is checked against the official FIRST calculator.

## Layout

| File | Role |
|------|------|
| [`cvss.eu`](cvss.eu) | The CVSS v3.1 library: vector parsing + base / temporal / environmental scoring + severity. Functions only. |
| [`examples/triage.eu`](examples/triage.eu) | A worked example: a list of findings scored and ranked, exposing `:main` and `:report`. |
| [`examples/triage.md`](examples/triage.md) | The ranked report rendered from the example. |
| [`tests.eu`](tests.eu) | Scores asserted against known FIRST values, plus invariants. |

## Running

```sh
eu examples/triage.eu             # the ranked findings as data (YAML)
eu -t report examples/triage.eu   # a markdown triage table
eu list-targets examples/triage.eu
```

Score a single vector with a two-line file:

```eu
{ import: "cvss.eu" }
result: score("CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:C/C:H/I:H/A:H")
# => { base: 10.0, temporal: 10.0, environmental: 10.0, severity: :critical, ... }
```

### What the triage demonstrates

Environmental re-scoring **reorders** the list. In the example, Heartbleed's base
score (7.5) is below Spring4Shell's (9.8) — but because Heartbleed guards a
secrets store (`CR:H`) it re-scores to **9.3**, while Spring4Shell has an official
fix (`RL:O`) and drops to **9.1**. Ranked by environmental score, Heartbleed is
remediated first. That per-org judgement is exactly what a base-score list misses.

## Targets

`examples/triage.eu` exposes:

| Target | Format | Output |
|--------|--------|--------|
| `main` | YAML | The findings, each merged with its base / temporal / environmental scores and severity, ranked by environmental score. |
| `report` | text | A markdown triage table. |

## Using the library

```eu
{ import: "cvss.eu" }

s: score("CVSS:3.1/AV:N/AC:L/PR:N/UI:R/S:C/C:L/I:L/A:N")
b: base-score(parse-vector("CVSS:3.1/AV:L/AC:L/PR:L/UI:N/S:U/C:H/I:H/A:H"))  # 7.8
rating: severity(b)                                                          # :high
```

Pitches are CVSS v3.1 metric codes as symbols; absent temporal/environmental
metrics default to *Not Defined* (so a base-only vector scores identically for
all three).

## Tests

```sh
eu test tests.eu
```

The suite checks base scores (including scope-changed and the 10.0 ceiling),
temporal reduction, environmental re-scoring (modified impact up, modified
exploitability down, security-requirement weighting), the severity bands, the
float-safe `roundup`, vector parsing, and an **integrity invariant** — every
score lies within [0, 10].

## Roadmap (this project)

1. **CVSS** — done.
2. **SBOM** — import dependency data, normalise and merge into CycloneDX JSON.
3. **VEX** — one triage model → OpenVEX (JSON), then CSAF / CycloneDX-VEX (XML,
   via the shared `lib/xml.eu`), asserting every VEX statement references a real
   SBOM component. CVSS scores feed the triage decisions here.
