# Eucalypt Grove — Project Plan & Idea Compendium

> **Purpose of this document.** This is a self-contained seed brief for a new
> Claude Code session that will build out `curvelogic/eucalypt-grove`: a monorepo
> of non-trivial, real-world [eucalypt](https://github.com/curvelogic/eucalypt)
> example projects. It captures (a) what eucalypt is good for, (b) the full set of
> candidate project ideas with their argumentation, (c) the selected projects and
> why, and (d) a concrete repository scaffolding plan. A fresh session should be
> able to execute from this file alone.

---

## 0. How to use this document (session seed instructions)

**Start the new session with the right repo scope.** The blocker that produced
this document was that a Claude Code session has a *fixed repository allow-list*
that the agent cannot widen from inside the session. App-level access ("Claude"
GitHub app can see all repos) is necessary but **not sufficient**. The new
session must be created with scope that includes:

- `curvelogic/eucalypt-grove` (to push the work)
- `curvelogic/eucalypt` (handy for the language docs under `docs/`)

If the agent gets `Access denied: repository "…" is not configured for this
session`, the scope is wrong and must be fixed at session-creation time.

**`eu` is already installed.** The grove environment installs the `eu` binary
(pinned to `0.7.0.1851`) in its startup steps, so it is on `PATH` from the start.
Just confirm:

    eu version   # => eu - Eucalypt v0.7.0.1851

> CI is separate — GitHub Actions runners still install `eu` themselves (see §5.5).
> Verified release facts (tag, asset URL, checksum) are in Appendix A, kept in sync
> with the environment's startup pin.

**Read the language docs before writing `.eu`.** In the `curvelogic/eucalypt`
checkout, read first: `docs/reference/agent-reference.md`,
`docs/appendices/syntax-gotchas.md`, `docs/eucalypt-style.md`. The precedence and
prelude traps in §2.7 catch everyone.

**First actions for the new session:**
1. Confirm repo scope and that `eu version` works (installed by the environment).
2. Push the scaffold (already prepared; see §5 — a tarball was produced, or
   recreate from the inlined files in §5.4).
3. Build the first selected project end-to-end (see §4).
4. Wire up CI pinned to the verified release (see §5.5).
5. Hold the public flip until a few examples are complete (revised — see §5.7);
   keep building on a feature branch with green CI.

---

## 1. Vision & rationale

**eucalypt-grove** is a grove of worked eucalypt projects. Each takes a domain
where people hand-maintain large, repetitive, error-prone structured files
(YAML / JSON / XML / bespoke text DSLs) and shows how a compact, reviewable
eucalypt model can generate, derive, validate or transform them instead.

Two jobs:

1. **Showcase** — substantial examples that demonstrate what eucalypt is genuinely
   good for, beyond toy snippets. The portfolio should prove eucalypt is a
   *general structured-data tool*, not just an infra-YAML templater.
2. **Exercise** — real usage that stress-tests the language and prelude, surfaces
   ergonomic gaps, and acts as a living regression corpus.

**The recurring shape.** Almost every project here is the same shape:

> a small, human-authored declarative model → expand / derive / validate →
> a verbose, interlinked, must-stay-consistent artefact.

That shape recurs across infrastructure, creative tooling and security alike,
which is why the grove can span such different domains with one toolset.

**Positioning vs the competition.** Jsonnet (templating/boilerplate removal),
CUE (validation/constraints), Dhall (typed, safe imports) and Style Dictionary
(token translation) each own a slice. eucalypt's distinctive angles:

- **Templating *in place*** — it can embed expressions directly into a YAML file
  (a la templating), which Jsonnet/CUE/Dhall do not.
- **Computation + correctness** — it is a real lazy functional language, so it can
  *compute* outputs (colour ramps, CVSS scores, SRI hashes, GTFS timetables), not
  just stamp templates.
- **One model → many formats** via render targets, including arbitrary text DSLs.
- **Gradual typing** — `eu check` adds schema-style validation in the *same* tool
  that does the generation (Jsonnet can't validate; CUE can't template in place).

---

## 2. Eucalypt capability brief

What the building session needs to know about the tool. Verified against the docs
and `eu` 0.7.0.1851.

### 2.1 Formats

- **Import:** YAML, JSON, JSON Lines (+ streaming), TOML, EDN, XML, CSV
  (+ streaming), plain text (+ streaming), and `.eu`.
- **Export:** YAML (default), JSON (`-j` / `-x json`), TOML (`-x toml`),
  EDN (`-x edn`), Text (`-x text`), Eucalypt (`-x eu`), plus HTML / "markup" /
  "table" exporters.
- **Critical gap:** **XML is import-only.** To *emit* XML (OSCAL, EPUB/OPF, CSAF,
  MusicXML, MARCXML, RSS/Atom, KML/GPX, SVG, TMX) you build the markup as text via
  the text exporter (string building) or via the markup/HTML exporter. This is why
  a **shared `lib/xml.eu` emission helper** is a high-leverage enabler (see §3.4).

### 2.2 Output model & multi-file

- A single `eu` run renders **one target → one output stream**. Multi-file
  fan-out is done with `-t <target>` (one invocation per target) driven by a thin
  Makefile/build wrapper, **or** by emitting a single document that is itself a
  list/stream of resources (e.g. a YAML list `kubectl apply -f -` accepts).
- Render targets are declared with metadata: `` ` :target-name `` (any bare symbol
  is a target shortcut), `` ` :main `` marks the default. `eu list-targets file.eu`
  enumerates them; `eu -t name file.eu` renders one.

### 2.3 Layering / overrides

- `merge(a,b)` shallow-merges; `a << b` (deep-merge) recursively merges nested
  blocks (lists are replaced wholesale). Catenation `a b` of two blocks also
  merges. This is the mechanism for base + environment/brand overlays.
- Nested edits: `alter`, `update`, `merge-at`, `deep-merge-at` on key paths.

### 2.4 Core expressiveness

- Curried functions; sections `(+ 1)`; expression/block/string **anaphora**
  (`_`, `•`, `{}`); generalised lookup `.(expr)`, `.[list]`, `."str"`, `.{block}`;
  `deep-transform` for recursive rewrites; `map-values`, `map-keys`,
  `map-elements`, `bimap`; `group-by`, `sort-by-num`, `qsort`; sets for membership;
  `deep-find`/`deep-query` for nested extraction; infinite lists (`iterate`,
  `ints-from`, `repeat`). String interpolation `"{expr}"` with format specifiers
  `{n:%06d}`; regex via `str.*`; `str.sha256`, `str.base64-encode` (native — useful
  for SRI/SBOM hashes).

### 2.5 Typing

- Gradual structural type system; annotate via `type:` metadata; `eu check` /
  `eu check --strict`. Row polymorphism, literal types, partial types `T?`,
  flow-sensitive narrowing, user-defined monads. Use it to give projects
  schema-style guarantees.

### 2.6 IO

- IO monad (`io.shell`, `io.exec`, `io.shell-with`, `{ :io … }` blocks), gated by
  `--allow-io` / `-I`. Whole-buffered, not streaming. Good for invoking external
  validators/CLIs (zip an EPUB, run `kubectl --dry-run`, call a linter) — **not**
  for large data pipelines. eucalypt is "not a scripting language"; keep IO at the
  edges.

### 2.7 Gotchas the building session must respect

1. Catenation precedence is **low (20)** — all infix operators bind tighter.
2. Dot `.` binds **tight (90)**: `list head.name` = `list (head.name)`.
3. No lambda/arrow; `->` is `const`. Use sections / anaphora / named functions.
4. Each `_` is a *new* param; reuse one param with `_0`.
5. Backtick `` ` `` is metadata, not a comment; `#` is a comment.
6. `/` is floor division; use `÷` for exact.
7. Many "obvious" functions don't exist (`str.trim`, `flatten`, `even?`). Check
   agent-reference §5.11. `str.replace/contains?/starts-with?/ends-with?`, `abs`
   **do** exist.
8. `has`/`deep-find`/`lookup-or` take **symbols** (`:key`), not strings.
9. `str.split-on` is **regex** (`"[.]"` not `"."`).
10. No whitespace before `(` in a call.
11. Multiple imports go in **one** block: `{ import: ["a.eu","b.eu"] }`.
12. `keys` returns symbols already.
13. A binding that references a prelude function of the *same name* recurses
    forever (shadowing) — rename the binding (e.g. `total: items count`, not
    `count: items count`).

### 2.8 Testing convention (verified)

`eu test` finds targets named `test-*`, renders each to YAML, parses it back, and
checks for `RESULT: PASS`. Tests needing IO set `requires-io: true` in target
metadata (skipped gracefully without `--allow-io`). Assertion/expectation operators
(`//=`, `//=?`, `//=?>`, `//!`) validate values in pipelines. A verified example is
inlined in §5.4.

### 2.9 Import resolution

Relative imports resolve **source-relative first** (the importing file's
directory), then the lib path (`-L`, CWD), transitively. So a project can
`{ import: "../lib/xml.eu" }` and helpers can import their own neighbours.

---

## 3. The idea compendium

Each idea: **Corpus & pain** (what people maintain by hand, why it hurts) ·
**Why eucalypt fits** · **What to build** · notes/stretch. Grouped by domain.
Nothing here is binding; §4 selects from it.

### 3.1 Infrastructure & platform

**I1. Kubernetes manifest library** *(flagship infra)*
- *Corpus & pain:* Sprawling `Deployment`/`Service`/`Ingress`/`ConfigMap` YAML;
  Helm's Go-template-over-YAML and `nindent` indentation wrangling is the canonical
  complaint (the community is even inventing "KYAML" to escape it).
- *Why eucalypt fits:* Constructors like `deployment(name,image,opts)` returning
  blocks; `<<` for per-env overlays; one target renders a YAML *list* of resources
  that `kubectl apply -f -` accepts; typing can encode required fields.
- *Build:* `lib/k8s/` constructors for the ~20 core kinds, label/selector helpers,
  a `namespace()` wrapper, an overlay pattern. Biggest audience; best deep-merge
  demo.

**I2. Kustomize-style overlays / Helm-chart replacement**
- *Pain:* kustomize strategic-merge patches and Helm `values.yaml` hierarchies are
  a weak patch DSL.
- *Fits:* deep-merge *is* the overlay mechanism, expressed in real code; targets
  produce per-environment renders from shared bases.
- *Build:* a "release" abstraction (base components + environment selectors) on top
  of I1.

**I3. AWS CloudFormation / CDK-like library** *(revive the stale prior art)*
- *Pain:* Huge JSON/YAML `Resources`, repetitive intrinsics (`Fn::GetAtt`, `Ref`),
  cross-stack wiring.
- *Fits:* functions model resources; cross-references become ordinary variables
  resolved at generation time; metadata carries resource docs.
- *Build:* resource constructors for common services (VPC/S3/IAM/Lambda/ECS), an
  intrinsic-function helper module, a stack-assembly pattern.

**I4. Terraform (JSON syntax) modules**
- *Pain:* `*.tf.json` is accepted but awkward to hand-generate; teams already
  generate TF via Jsonnet.
- *Fits:* emit provider/resource/module/variable blocks; loop over accounts/regions
  to fan out.
- *Build:* constructors for a couple of providers (AWS, GitHub) + `for_each`-style
  expansion helpers.

**I5. Docker Compose generation**
- *Pain:* Multi-service `docker-compose.yml` with shared networks/volumes/env and
  near-duplicate service blocks across dev/test/prod.
- *Fits:* a `service()` constructor; `x-` anchors replaced by real function reuse;
  env overlays via `<<`.
- *Build:* `service`/`network`/`volume` constructors + a compose assembler. Small,
  relatable "first real example."

**I6. GitHub Actions / CI workflow generator**
- *Pain:* Matrix builds, reusable-workflow fragments copied across repos, the
  "secrets-as-strings vs YAML coercion" footgun, org-wide CI drift.
- *Fits:* job/step constructors; programmatic matrix expansion (`map` over a version
  list → `include:` entries); shared step libraries; one source → workflows for many
  repos via targets.
- *Build:* `workflow`/`job`/`step` constructors + a "standard pipeline" composer;
  optionally emit GitLab CI / CircleCI from the *same* model.

**I7. Ansible playbooks & inventory**
- *Pain:* Inventories and group_vars get large and duplicative.
- *Fits:* generate inventory/playbook YAML from a host/role model; `group-by` to
  bucket hosts; derive vars by composition.
- *Build:* host/group/role model → inventory + playbook renderers. (Ansible's own
  Jinja competes.)

**I8. Envoy / Nginx / Caddy config**
- *Pain:* Envoy bootstrap JSON/YAML is famously verbose/nested; Nginx is repetitive
  text across vhosts.
- *Fits:* Envoy → structured YAML/JSON via constructors (listeners/clusters/routes
  from a service map); Nginx/Caddy → **text exporter** emitting the DSL from a vhost
  list. Demonstrates structured *and* text generation.
- *Build:* route/cluster constructors for Envoy; a text template module for Nginx.

**I9. systemd units / cloud-init**
- *Pain:* Fleets of near-identical unit files and cloud-init user-data.
- *Fits:* cloud-init is YAML (great fit); systemd units are INI-ish text (text
  exporter). One unit per service from a list.
- *Build:* unit + cloud-init constructors.

**I10. Monitoring mixins: Prometheus rules + Grafana dashboards from one model**
*(strongest cross-artefact demo)*
- *Corpus & pain:* The Prometheus "monitoring mixin" pattern and Grafonnet are *the*
  established jsonnet use case; documented pains include manual panel coordinate
  maths and library gaps.
- *Fits:* define a service's SLOs/metrics *once*; derive (a) Prometheus
  `alerting`/`recording` rules YAML, (b) Grafana dashboard JSON, (c) a docs table —
  three targets, one source. Auto-compute panel grid positions in code (attacking the
  known pain directly).
- *Build:* a metric/SLO model, a dashboard layout/grid-packing engine, a rule
  generator, a Grafonnet-equivalent panel constructor set.

**I11. OpenTelemetry Collector config**
- *Pain:* `receivers/processors/exporters/pipelines` YAML duplicated across
  deployments.
- *Fits:* compose pipelines from reusable component blocks; env overlays for
  sampling/endpoints.
- *Build:* component constructors + pipeline assembler.

**I12. OpenAPI spec generation**
- *Corpus & pain:* Large OpenAPI files duplicate schemas/parameters/responses; the
  recommended fix is "extract shared schemas and `$ref` them" — exactly what a real
  language does natively.
- *Fits:* schemas/paths as eucalypt values reused by reference; generate `$ref`s;
  multiple spec versions (v1/v2) from shared cores; typing mirrors schema shapes.
- *Build:* path/operation/schema constructors, a `$ref` registry helper,
  response/error catalogues. Pairs with I13/I14.

**I13. JSON Schema authoring & management**
- *Pain:* Hand-written JSON Schema is verbose and repetitive (`required`,
  `properties`, nested `$defs`).
- *Fits:* terse constructors (`object(props)`, `array(of)`, `string(opts)`) compiling
  to JSON Schema; shared `$defs`. eucalypt's own gradual types could even be
  *projected* to JSON Schema (a neat meta-example).
- *Build:* schema-builder DSL + emitter.

**I14. AsyncAPI / event-catalog generation**
- *Corpus & pain:* Event-driven shops duplicate message schemas between AsyncAPI and
  OpenAPI; unifying on shared JSON Schema is the recommended approach.
- *Fits:* one message/channel model emits AsyncAPI *and* reuses the I13 schema builder
  so REST + events share definitions.
- *Build:* channel/message/operation constructors over a shared schema core.

**I15. IAM / RBAC policy generation (AWS IAM + Kubernetes RBAC)**
- *Pain:* IAM policy JSON and k8s `Role`/`RoleBinding` YAML are error-prone,
  repetitive, security-sensitive. (See also security S11.)
- *Fits:* high-level role definitions → least-privilege documents; generate AWS IAM
  JSON and k8s RBAC YAML from the *same* permission model; typing adds safety.
- *Build:* permission/role abstractions + dual emitters.

**I16. SBOM / supply-chain documents (CycloneDX / SPDX)** — *see security S1; lives in
the security cluster.*

**I17. Open Policy Agent data / policy bundles & conftest fixtures**
- *Pain:* OPA bundles need generated `data.json`; policy-test fixtures are repetitive.
- *Fits:* generate the structured `data` documents OPA consumes; or generate config +
  policy-test fixtures together so they can't drift.
- *Build:* data-document generators. Pairs with I1 (validate k8s output against policy).

**I18. Diagrams-as-code: one model → Mermaid + Graphviz DOT + D2** *(text-exporter
showcase; visually compelling)*
- *Corpus & pain:* Mermaid/PlantUML/D2/Graphviz each have their own syntax; the
  acknowledged win is *programmatically generated* diagrams (schemas, dependency
  graphs, topologies) from structured data.
- *Fits:* model a graph/topology once; render to Mermaid, DOT, and D2 via the text
  exporter — same source, multiple renderers; can draw *other* grove data (the I1 k8s
  topology, the I3 CFN stack).
- *Build:* a graph model + per-syntax text emitters; helpers to derive diagrams from
  other eu data.

**I19. C4 / Structurizr-style architecture model → views + docs**
- *Corpus & pain:* Structurizr's selling point is "model once, generate many views,
  keep in sync" — but its DSL is a walled garden.
- *Fits:* define systems/containers/components/relationships once; generate multiple
  C4 view diagrams (via I18) plus a docs page (HTML/markdown) plus a catalog entry.
- *Build:* a C4 model + view selectors + diagram/doc emitters. Builds on I18.

**I20. Backstage software catalog (`catalog-info.yaml`)** *(capstone)*
- *Corpus & pain:* Internal developer portals need lots of `catalog-info.yaml` per
  service/API/component, kept consistent with reality.
- *Fits:* generate entities from a single service registry; derive relationships,
  owners, links; one entity per service via targets. Tie it together: the same service
  model feeds I1 (k8s), I10 (dashboards), I12 (OpenAPI), I20 (catalog) — a "one model,
  the whole platform" demo.
- *Build:* entity constructors (Component/API/System/Resource) + a
  registry-to-catalog renderer.

### 3.2 Creative & general

**C1. Design tokens → multi-platform (W3C DTCG / Style-Dictionary alternative)**
*(flagship creative; purest "one model → many platforms")*
- *Corpus & pain:* The W3C Design Tokens spec just hit its first stable version; Style
  Dictionary exists to translate one token file into CSS vars, iOS (RGBA), Android
  (`AARRGGBB` XML), Flutter, JS, docs. Teams maintain large token sets across
  multi-brand × multi-platform matrices.
- *Why eucalypt fits:* near-perfect — token tree as eucalypt data; targets emit
  CSS/SCSS/JS/Android-XML/iOS from one source; `<<` handles brand/theme overlays;
  references (`{color.brand.primary}`) resolve at generation time; math derives scales;
  typing enforces token shape.
- *Build:* a DTCG importer, reference resolver, and platform formatters. Modern, big
  audience, best targets demo.

**C2. Algorithmic colour palette / tonal-scale / theme generator**
- *Pain:* designers hand-tune full tonal ramps (50–950), semantic roles, dark-mode
  variants — tedious, error-prone.
- *Fits:* pure-function generation — base hues + a curve → the whole ramp via numeric
  ops; contrast checks via assertions. Shows eucalypt as a *computation* engine.
- *Build:* colour-space helpers (HSL/OKLCH maths), scale generators, contrast gates.
  Feeds C1.

**C3. SVG generation — icons, data-viz, generative art**
- *Pain/why:* programmatically generated diagrams/charts/icon sets from structured
  data is a recognised "art/diagrams as code" sweet spot.
- *Fits:* model shapes/scene as data; emit SVG (XML) via text/markup exporter; derive
  charts directly from imported CSV/JSON. Visually striking; uses the XML helper.
- *Build:* an SVG element vocabulary (`rect`/`path`/`g`/`text`), a tiny layout/scale
  helper, one worked example (bar chart from CSV, or generative grid).

**C4. Music theory → notation (LilyPond / ABC / MusicXML)** *(the delightful example)*
- *Corpus & pain:* LilyPond/ABC/MusicXML are explicitly designed to be
  machine-generated for algorithmic composition; people build scales, chord voicings,
  progressions by hand.
- *Why eucalypt fits:* encode pitch/interval/chord theory as functions (a major scale
  is a fold over an interval pattern); render the *same* musical model to ABC, LilyPond
  (text — easy) and MusicXML (XML — exercises the XML helper). Three renderers, one
  model; computation + multi-format in a domain nobody expects a config tool to touch.
- *Build:* note/interval/scale/chord model + per-format emitters.
- *Status: built (Phase 0, `music/`).* Pitch/scale/chord model → ABC + LilyPond
  (each renderer in its own namespace); triads **and** seventh chords with derived
  qualities (`maj7`, `7`, `m7`, `m7b5`, `dim7`, `mMaj7`); modes of the melodic
  minor and Messiaen's mode 3 for a jazz vocabulary. MusicXML still pending the
  XML helper.
- *Future directions:* practice-routine / ear-training generators (the most
  immediately useful application — scales and arpeggios across keys and modes
  rendered to playable/printable form); and encoding **jazz song forms** using
  the vocabulary of Conrad Cork's *A New Guide to Harmony with LEGO Bricks* (and
  the wider "bricks" community) — naming recurring harmonic cells (turnarounds,
  cadences, the "Lego bricks") and assembling standards/forms from them, which
  the chord/progression model is well placed to grow into.

**C5. Chord charts, fretboard & tablature diagrams**
- *Pain:* guitar/uke chord libraries and tab are repetitive; big chord dictionaries
  maintained by hand.
- *Fits:* compute fingerings from theory; render fretboard diagrams as SVG (C3) and tab
  as text. A focused sub-project of C4.
- *Build:* fretboard model + SVG/ASCII renderers.

**C6. Game data tables with balance derivation (items / enemies / loot)**
- *Corpus & pain:* Data entry is a "hidden bottleneck"; designers maintain
  item/enemy/loot JSON/YAML, and *balance* (stats scaling with level/tier/rarity) is
  duplicated and drifts.
- *Why eucalypt fits:* define base archetypes + scaling *formulas*; generate the full
  populated tables (every level × rarity) as engine-loadable JSON — the core "derive
  verbose data from a compact rule set." Comments + assertions keep designers safe.
- *Build:* archetype/scaling DSL, loot-table weighting helpers, JSON emitters.

**C7. Dialogue trees & narrative (Yarn / Ink / Twee) generation + validation**
- *Corpus & pain:* branching dialogue stored as structured JSON/custom formats; writers
  want human-friendly source, engines want structured data; broken links/dead ends are
  common.
- *Fits:* author conversations as nested blocks; emit Yarn/Twee text or engine JSON; use
  assertions to *validate* the graph (every node referenced, no orphans).
- *Build:* dialogue model + link-integrity checker + format emitters.

**C8. Tabletop RPG statblocks (D&D 5e) → VTT + print**
- *Corpus & pain:* a whole ecosystem of statblock makers (Monsterbrew, 5e Monster Maker,
  Open5e); homebrew maintained as JSON with derived values (proficiency bonus, save DCs,
  CR) computed by hand.
- *Fits:* author the creature concisely; *compute* derived stats from rules; emit
  Open5e-compatible JSON, a Roll20/Foundry import, and an HTML/markdown statblock —
  multi-target, beloved corpus.
- *Build:* 5e ruleset helpers (ability mods, CR maths), statblock model, JSON + HTML
  emitters.

**C9. Tiled tilemaps / procedural level data (TMX / TMJ)**
- *Pain:* Tiled maps are XML/JSON; procedural/templated levels are awkward to hand-edit.
- *Fits:* generate tilemap layers/objects from a compact description or algorithm; emit
  TMJ (JSON) or TMX (XML). Procedural-generation showcase.
- *Build:* tilemap/layer/object model + emitters.

**C10. EPUB / ebook generation (OPF, NCX, XHTML — all XML)** *(strongest publishing
example; motivates the XML helper)*
- *Corpus & pain:* EPUB is "a ZIP of XML/XHTML"; the manifest (`content.opf`), spine and
  nav are tedious, interrelated XML hand-maintained or tool-converted.
- *Fits:* define the book (chapters, metadata, reading order) once; generate the OPF
  manifest, nav, and per-chapter XHTML — the derived consistency across interlinked files
  is exactly what breaks by hand. Pair with `io.shell` to zip.
- *Build:* book model + OPF/NCX/XHTML emitters + an `io` packaging step.

**C11. Citations & bibliography (BibTeX ↔ CSL-JSON)**
- *Corpus & pain:* 1,700+ CSL styles; people juggle BibTeX and CSL-JSON and maintain
  shared `.bib` databases.
- *Fits:* a canonical reference model → emit BibTeX *and* CSL-JSON (import-transform-
  export); eucalypt as a format bridge.
- *Build:* reference schema + BibTeX/CSL-JSON emitters + importer.

**C12. Library/archive & digital-humanities metadata (Dublin Core / MARC / TEI)**
- *Corpus & pain:* libraries maintain MARC/MODS/Dublin Core records; DH projects
  hand-write TEI XML.
- *Fits:* author records compactly; emit Dublin Core XML / MARCXML / a TEI header; map
  one source to multiple standards.
- *Build:* a record model + standard-specific XML emitters.

**C13. Structured web data: JSON-LD / Schema.org + RSS/Atom + sitemaps**
- *Corpus & pain:* sites maintain JSON-LD (`Recipe`/`Article`/`Product`), RSS/Atom feeds
  and sitemaps — derivable from one content inventory but usually maintained separately
  and inconsistently.
- *Fits:* one content model → JSON-LD (JSON), feed (XML), sitemap (XML), HTML index —
  "single source, four artefacts" for web/SEO.
- *Build:* content model + emitters.

**C14. Anki / spaced-repetition deck generation**
- *Pain:* learners generate large decks (vocab, anatomy, code) from structured source
  data by hand.
- *Fits:* transform a CSV/YAML knowledge source into card data; emit Anki-importable
  TSV/JSON; derive reverse cards automatically.
- *Build:* card-templating helpers + importer/exporter.

**C15. iCalendar (.ics) schedules & timetables**
- *Corpus & pain:* conference schedules, class timetables, sports fixtures, recurring
  events (RFC 5545 `RRULE`) are fiddly text to generate correctly.
- *Fits:* model events/recurrence compactly; emit `.ics` text; eucalypt's date/time
  prelude (`t"…"`, calendar functions) is directly relevant and otherwise
  under-exercised. One source → schedule + HTML agenda.
- *Build:* VEVENT/RRULE helpers + `.ics` text emitter.

**C16. GTFS transit feeds**
- *Corpus & pain:* a ZIP of interrelated CSVs (`stops`, `routes`, `trips`, `stop_times`,
  `calendar`) used by 10,000+ agencies; keeping cross-references consistent by hand is
  brutal.
- *Fits:* model a network (lines, stops, frequencies) compactly; *expand* into the full
  CSV set with consistent IDs and generated `stop_times` from headways — the canonical
  "explode a compact model into verbose cross-linked tables"; emit CSV; `io.shell` to
  zip; referential-integrity assertions.
- *Build:* network model + per-file CSV generators + integrity checks. Civic-tech appeal.

**C17. Geospatial: GeoJSON / KML / GPX**
- *Pain:* maps/routes/overlays authored as GeoJSON (JSON) or KML/GPX (XML); deriving
  styled layers from data is common.
- *Fits:* transform tabular/structured location data into GeoJSON or KML/GPX; compute
  derived geometry. Pairs with C3 (render an SVG map).
- *Build:* feature/geometry model + emitters.

**C18. Home Assistant automations + Lovelace dashboards**
- *Corpus & pain:* power users maintain huge YAML automation and Lovelace dashboard
  files; the community reaches for templating/`lovelace_gen` and version control; generic
  error messages make hand-editing painful.
- *Fits:* generate repetitive entity cards/automations from a device inventory; `<<` for
  per-room/per-floor overlays; one source → multiple dashboard YAMLs via targets.
- *Build:* card/automation constructors + a room/device model. Relatable, immediately
  useful.

**C19. Parametric CAD / hardware (OpenSCAD, KiCad netlists, or Wokwi `diagram.json`)**
- *Pain:* parametric models and circuit/board descriptions are repetitive; Wokwi/KiCad
  use JSON/netlist text.
- *Fits:* generate OpenSCAD source (text) or Wokwi `diagram.json` from a parametric
  component model; compute positions/wiring. Maker-flavoured.
- *Build:* a component/placement model + text/JSON emitter (OpenSCAD-as-text is the
  lowest-friction entry).

**C20. OpenType feature files (`.fea`) for fonts/emoji**
- *Corpus & pain:* `.fea` files (ligatures, GSUB/GPOS, emoji sequences) are verbose,
  repetitive text compiled by AFDKO/FontTools.
- *Fits:* generate ligature/substitution rules from a glyph/mapping table — e.g. expand
  an emoji-sequence list into `sub … by …` rules. Pure text generation from structured
  data; unusual, eye-catching for typography folk.
- *Build:* a feature/rule model + `.fea` text emitter.

### 3.3 Security

All defensive / config-generation / authorised-testing in nature.

**S1. SBOM authoring & merging (CycloneDX / SPDX)** *(supply-chain hub; the idea that
sparked the security trawl)*
- *Corpus & pain:* SBOMs are large JSON/XML; assembling/merging component data from
  multiple sources is fiddly.
- *Fits:* import dependency data (CSV/JSON/`syft` output), normalise, merge components
  from multiple sources, emit CycloneDX JSON or SPDX. Import-transform-export, the
  centre of a graph.
- *Build:* importers/adapters + CycloneDX/SPDX emitters.

**S2. VEX documents (OpenVEX / CSAF / CycloneDX-VEX)** *(natural SBOM companion)*
- *Corpus & pain:* VEX declares "is this CVE exploitable *in my product*"; there are
  **three** competing formats and teams need several for different consumers/compliance.
- *Fits:* maintain a single triage model (component × CVE × status × justification);
  render OpenVEX *and* CSAF *and* CycloneDX-VEX via targets — textbook "one source, N
  incompatible formats." Assertion-check that every VEX statement references an SBOM
  component.
- *Build:* triage model + three emitters + integrity checks.

**S3. CVSS scoring + vulnerability report generation**
- *Pain:* people paste CVSS vectors and trust calculators; environmental/temporal
  re-scoring per-org is rarely automated.
- *Fits:* eucalypt as a *calculator* — parse a CVSS v3.1/v4.0 vector, compute
  base/temporal/environmental scores with numeric ops, generate a ranked triage report
  (HTML/markdown). Computation + reporting; feeds S2's status decisions; verifiable
  against the official calculator.
- *Build:* CVSS metric tables + scoring formulas + report templates.

**S4. SLSA provenance / in-toto attestations**
- *Pain:* build provenance and signed attestations are verbose JSON predicates that must
  match artefact reality.
- *Fits:* generate in-toto/SLSA predicate JSON from build metadata; derive
  subjects/digests (`str.sha256` native). Topical (supply-chain mandates).
- *Build:* predicate constructors.

**S5. OSCAL (NIST compliance-as-code)** *(heavyweight GRC flagship)*
- *Corpus & pain:* OSCAL is the NIST standard for catalogs, **profiles**, SSPs,
  assessment plans — replacing Word/Excel control management. Deeply nested; comes in
  **three** serialisations (JSON/XML/YAML). The core operation, **profile resolution**,
  *selects and merges* controls from one or more catalogs into a baseline.
- *Why eucalypt fits:* unusually good — profile resolution *is* `filter` + deep-merge
  over imported catalog data; SSPs reference controls by ID (generation-time references
  stay consistent); emit all three serialisations from one model (JSON/YAML native; XML
  via the helper). Serious federal/regulated audience.
- *Build:* a profile-resolution engine (import 800-53 catalog → select/tailor → resolved
  catalog), SSP constructors, JSON/YAML/XML emitters.

**S6. Compliance framework crosswalks (NIST 800-53 ↔ ISO 27001 ↔ SOC 2 ↔ CIS ↔ PCI)**
- *Corpus & pain:* GRC teams maintain enormous control-mapping spreadsheets; gap analysis
  ("which ISO controls have no SOC 2 evidence?") is manual.
- *Fits:* model the mappings once; use **set operations** for gap analysis; generate
  per-framework matrices, coverage reports, an evidence checklist. Pure transform/query —
  a great non-generation showcase.
- *Build:* mapping model + crosswalk/gap functions + matrix (table/HTML) output.

**S7. CIS hardening benchmarks → audit + remediation**
- *Fits:* from one benchmark model, derive an audit config *and* remediation
  (Ansible/script) *and* a docs table — keeping check and fix in lockstep. Ties into
  I1/I7.
- *Build:* benchmark model + dual emitters.

**S8. Sigma rules → multiple SIEM backends** *(detection "one model → many renders")*
- *Corpus & pain:* Sigma is the open detection standard ("Snort for logs"); rules are
  YAML, and backends/converters translate each rule into Splunk/Elastic/Sentinel/QRadar
  query languages (Uncoder covers 30+ targets).
- *Fits:* author/normalise detections as eucalypt data; emit SIEM-specific query strings
  via text emitters — a miniature pySigma — and *generate families* of related rules from
  a parameterised template.
- *Build:* a Sigma model + per-backend query emitters + a rule-family generator.

**S9. MITRE ATT&CK Navigator layers** *(coverage heatmaps)*
- *Corpus & pain:* teams hand-build Navigator layer JSON to visualise detection/mitigation
  coverage; keeping it in sync with the detection inventory is manual.
- *Fits:* import the inventory, map to ATT&CK technique IDs, compute a colour-graded
  coverage layer (JSON), emit gap reports. Generation + viz from one source.
- *Build:* technique-mapping model + Navigator-layer emitter + scoring.

**S10. YARA / Suricata / Falco / Nuclei template management**
- *Fits:* generate/parameterise families of YARA rules, Suricata signatures, Falco rules
  (YAML) or Nuclei templates (YAML) from a structured indicator/pattern set — expand an
  IOC list into matching rules. Defensive detection-engineering / authorised pentest
  tooling.
- *Build:* indicator model + per-format text emitters.

**S11. Authorisation policy from one entitlement model (Cedar / OPA-data / AWS IAM / k8s
RBAC)**
- *Corpus & pain:* the same access intent is re-expressed across AWS IAM JSON, k8s RBAC
  YAML, Cedar and OPA data — by hand, with drift and over-permissioning.
- *Fits:* define roles/entitlements once; generate least-privilege IAM JSON *and* k8s RBAC
  *and* Cedar from it; typing/assertions add real safety. (Security-grade I15.)
- *Build:* entitlement model + multi-engine policy emitters + invariant checks.

**S12. Network security policy from a segmentation model (firewall / SG / k8s
NetworkPolicy)**
- *Fits:* model allowed flows once; emit AWS Security Groups, nftables/iptables text, k8s
  `NetworkPolicy` — with a generated allow-matrix and "default-deny" assertions.
- *Build:* flow/segmentation model + multi-target emitters.

**S13. Threat-model-as-code (Threagile-style)** *(ties security to diagrams; capstone)*
- *Corpus & pain:* Threagile already models architecture/assets as declarative YAML, runs
  risk rules, and outputs data-flow diagrams + a risk register + JSON/Excel.
- *Fits:* author the system model in eucalypt; run risk-rule functions over assets/flows;
  emit a DFD (via I18), a risk register (HTML/table), and a MITRE ATT&CK Navigator layer
  (S9) — one model, the full threat-modelling deliverable set. Unifies generation,
  computation and diagrams.
- *Build:* asset/flow/trust-boundary model + a risk-rule library + diagram/report
  emitters.

**S14. Email/DNS security records (SPF / DKIM / DMARC / MTA-STS / CAA / DNSSEC) +
`security.txt`**
- *Corpus & pain:* syntactically brittle DNS TXT records where one typo silently breaks
  mail auth; hand-crafted.
- *Fits:* compute correct, validated records from a high-level policy (senders, alignment,
  reporting addresses); emit zone-file text + a `security.txt` (RFC 9116). Avoiding syntax
  footguns is exactly eucalypt's value. Small, high-utility, demoable.
- *Build:* record builders + validators + zone-file/text output.

**S15. Content Security Policy + SRI + security headers from an asset inventory**
- *Fits:* derive a CSP header (and Subresource Integrity hashes via `str.sha256`) from the
  actual list of scripts/styles/origins a site uses — instead of a brittle hand-maintained
  header. Emit the header set for nginx/Cloudflare/meta tags. SRI is native (eucalypt has
  `sha256`/`base64`).
- *Build:* asset model + CSP/SRI/header emitters.

### 3.4 Cross-cutting enabler & honourable mentions

**Enabler — `lib/xml.eu` (XML/markup emission helper).** eucalypt *imports* XML but its
exporters are non-XML; many high-value targets are XML (OSCAL, EPUB/OPF, CSAF, MusicXML,
MARCXML, RSS/Atom, KML/GPX, SVG, TMX). A small, well-tested shared emitter (elements,
attributes, nesting, escaping, optional pretty-printing) retroactively unlocks C3, C4, C9,
C10, C12, C13, C17, C20, S2, S5. Build it alongside the first XML-targeting project, not
speculatively. (A native XML exporter in eucalypt itself is a possible upstream outcome
this work could motivate.)

**Honourable mentions (viable, not detailed):** Argo Workflows / AWS Step Functions ASL;
dbt `schema.yml` + model docs; Airflow/Dagster DAGs; JSON Resume → HTML; i18n/localisation
bundles; Kafka Connect configs; Datadog monitors-as-code; MJML responsive email; recipe
management (Schema.org `Recipe` → HTML + shopping list); SCXML/XState state machines; QTI
assessment banks; Tracery grammars; subtitle formats (SRT/WebVTT/TTML); Rasa NLU/stories;
tournament brackets/fixtures; knowledge graphs (Turtle/JSON-LD); SFZ sampler instrument
mappings.

---

## 4. Selected projects & roadmap

### 4.1 Selection criteria

1. **Breadth of proof** — across YAML/JSON/XML/text outputs, and across templating vs
   computation vs import-transform.
2. **Audience spread** — developer, designer, security, hobbyist.
3. **Connectedness** — prefer a small set that tells one coherent story over many
   disconnected toys.
4. **Path to the public gate** — the *first* complete project should be small and
   self-contained. (The public flip itself is now held until several examples
   exist — see revised §5.7 — but the first project should still be the small,
   self-contained one that proves the pipeline.)
5. **Honour the owner's stated interests** — strong interest in **SBOM/supply-chain
   security** and in moving **beyond infra** into creative domains.

### 4.2 Recommended selection (the build list)

Organised in phases. Phases are roughly ordered; within a phase, projects are
independent unless noted.

**Phase 0 — First complete project (to reach the public gate).**
Pick **one** self-contained "one model → many outputs" showcase that needs no XML helper:
- **C1 design-tokens** *(primary recommendation)* — modern, broad audience, the cleanest
  targets demo (CSS/iOS/Android/JS/docs from one token tree, brand overlays via `<<`,
  references resolved at gen time). With **C2 colour-scale** folded in as the computation
  flourish.
- **C4 music** *(alternative / strong second)* — the surprising, delightful one
  (scales/chords/progressions → ABC + LilyPond now; MusicXML once the XML helper lands).

*Deliverable:* a complete project directory (README, model, emitters, `eu test` targets,
examples) + green CI. This is what makes the repo public-ready.

**Phase 1 — Supply-chain security cluster (the owner's lead interest).**
A single connected pipeline:
- **S1 sbom** → **S3 cvss** → **S2 vex**. Generate an SBOM, score vulnerabilities, triage
  them, emit VEX in OpenVEX/CSAF/CycloneDX. Uses import-transform-export *and* computation;
  CSAF/SPDX-XML motivates the **`lib/xml.eu`** enabler, which is built here.

**Phase 2 — Infra flagship + cross-artefact derivation.**
- **I1 kubernetes** + **I2 overlays** — the biggest-audience deep-merge demo.
- **I10 monitoring-mixin** — the most impressive single-source → Prometheus rules + Grafana
  + docs derivation.

**Phase 3 — Diagrams + a creative second + GRC heavyweight (pick to taste).**
- **I18 diagrams** (text-exporter showcase) and, building on it, **I19 C4**.
- **C6 game-data** *or* **C8 D&D statblocks** — "derive verbose data from compact rules"
  for a creative audience.
- **S5 OSCAL** — the serious GRC flagship (profile resolution = filter + deep-merge;
  tri-format output).
- **S8 sigma** — detection "one rule → many SIEMs."

**Phase 4 — Capstones (tie the story together).**
- **I20 Backstage catalog** — one service model drives k8s (I1) + dashboards (I10) +
  OpenAPI (I12) + catalog (I20): "one model, the whole platform."
- **S13 threat-model-as-code** — one system model → DFDs (I18) + risk register + ATT&CK
  Navigator (S9): "one model, the whole threat model."

### 4.3 Decisions still to confirm at session start

- **Phase 0 first project:** design-tokens (recommended) vs music. *Owner leaning to be
  confirmed.*
- Whether to pull **S5 OSCAL** earlier (most "enterprise serious" but larger), given the
  strong security interest.
- These selections are a recommended plan, not locked; the building session should confirm
  Phase 0 and proceed.

### 4.4 Per-selected-project acceptance criteria

A grove project is "complete" when:
- `<project>/README.md` covers corpus, pain, eucalypt approach, how-to-run, targets.
- The model + emitters render correct output for at least one realistic example under
  `<project>/examples/`.
- `<project>/tests.eu` has `test-*` targets that pass under `eu test`, including at least
  one **integrity/invariant** assertion (e.g. "every reference resolves", "output is
  non-empty", "round-trips").
- `eu fmt` clean; `eu check` run where the project annotates types.
- Shared logic factored into `lib/` rather than copied.

---

## 5. Repository scaffolding plan

### 5.1 Layout

    eucalypt-grove/
    ├── README.md            # vision, layout, roadmap, going-public criteria
    ├── CONTRIBUTING.md      # project layout + coding conventions
    ├── PLAN.md              # this document (the seed brief)
    ├── .gitignore
    ├── .github/workflows/ci.yml
    ├── lib/                 # shared eucalypt helpers (e.g. xml.eu) + lib/README.md
    ├── _template/           # copy to start a new project (README, project.eu, tests.eu)
    └── <project>/           # one directory per project, added as built
        ├── README.md
        ├── <project>.eu
        ├── examples/
        └── tests.eu

### 5.2 Conventions

- **Docs-first:** read `agent-reference.md`, `syntax-gotchas.md`, `eucalypt-style.md`
  before writing `.eu`.
- **Format:** `eu fmt --write` before commit.
- **Type-check** public model shapes where valuable (`eu check`).
- **UK English** in comments and docs (colour, optimise, normalise).
- **Idioms:** `when` over `if`; pipelines/catenation over deep nesting; `<<` for layering;
  sets for membership; `deep-transform` for recursive rewrites; `bimap`/`map-elements` for
  point-free block transforms.
- **No secrets;** examples use synthetic or public sample data only.
- **Commit style:** conventional, present-tense, scoped per project (e.g.
  `design-tokens: add Android XML formatter`).

### 5.3 Testing & CI strategy

- Each project exposes `test-*` targets so `eu test <project>/tests.eu` exercises it.
- CI installs the pinned `eu` release and runs every `*/tests.eu`. Pin to the exact asset
  URL + checksum that is verified working (do **not** rely on `releases/latest` — it
  rate-limited during preparation).

### 5.4 Scaffold files (already written and verified)

The scaffold below was created and **run-tested with `eu` 0.7.0.1851** (template renders
correct YAML; `eu test` → PASS). It was delivered as a tarball (`eucalypt-grove.tgz`);
recreate from these if needed.

`_template/project.eu` (verified):

    # Template project — replace with a real model and renderers.
    title: "template"
    items: [1, 2, 3]
    # `count` is a prelude function; name the binding differently to avoid shadowing
    # it (a self-referential binding would recurse forever — see syntax-gotchas).
    total: items count

`_template/tests.eu` (verified — `eu test` → PASS):

    { import: "project.eu" }
    ` { target: :test-template }
    test: { RESULT: (total = 3) then(:PASS, :FAIL) }

`.gitignore`:

    /out/
    */out/
    *.rendered.*
    *.tmp
    .result/
    **/.result/
    .DS_Store
    *.swp
    *~
    .idea/
    .vscode/

`README.md`, `CONTRIBUTING.md`, `_template/README.md`, `lib/README.md` are prose (full text
in the tarball); their content is summarised in §1, §4.4 and §5.2.

### 5.5 CI workflow (corrected, pin before enabling)

The draft below replaces the "latest"-guessing version with the verified pinned asset.
Update the tag/URL/checksum when bumping `eu` (read them from the GitHub release via the MCP
`get_latest_release` tool).

    name: grove
    on:
      push:
        branches: [main]
      pull_request:
      workflow_dispatch:
    jobs:
      test:
        name: eu test
        runs-on: ubuntu-latest
        env:
          EU_TAG: "0.7.0.1851"
          EU_SHA256: "c349b6de3a831f6469c8f3de98e1c2937343b0fe68f256d2a82dd5270b54b4f5"
        steps:
          - uses: actions/checkout@v4
          - name: Install eucalypt
            run: |
              set -euo pipefail
              url="https://github.com/curvelogic/eucalypt/releases/download/${EU_TAG}/eucalypt-x86_64-linux.tgz"
              curl -fsSL "$url" -o eu.tgz
              echo "${EU_SHA256}  eu.tgz" | sha256sum -c -
              tar -xzf eu.tgz
              sudo install eucalypt-x86_64-linux/eu /usr/local/bin/eu
              eu version
          - name: Run project tests
            run: |
              set -uo pipefail
              shopt -s nullglob
              failed=0
              for tests in */tests.eu; do
                echo "== $(dirname "$tests") =="
                eu test "$tests" || failed=1
              done
              exit $failed

### 5.6 The `lib/xml.eu` enabler

Build alongside the first XML-targeting project (Phase 1 CSAF, or Phase 0 if music is chosen
and MusicXML is in scope). Requirements: element + attribute construction, arbitrary nesting,
correct escaping of `& < > " '`, optional declaration/prolog, optional pretty-printing. Emit
via the text exporter. Add round-trip tests (emit → re-import via eucalypt's XML import →
compare) as an integrity check.

### 5.7 Going public

**Revised (owner decision):** the repo stays private until the portfolio is
substantial enough to read as a portfolio rather than a single demo. Flip to
public when **all** hold:
1. **several** projects are complete end-to-end (per §4.4) — aim for a handful
   spanning more than one domain (e.g. a creative example, a supply-chain
   example, an infra example), not just one;
2. CI is green on `main`; and
3. a licence has been chosen (§5.8).

(The original gate was "one complete project + green CI". Phase 0 — music — is
complete and green, but the public flip is deliberately deferred until more
examples land.)

### 5.8 Licence (TODO before public)

The upstream `eucalypt` repo references a `LICENSE` (not present in the working tree
inspected). **Decide the grove licence before going public** — most likely match upstream
eucalypt's licence. Add `LICENSE` + a README licence section as part of the public-flip
checklist.

---

## 6. Build order / milestones checklist

- [x] New session created with scope incl. `curvelogic/eucalypt-grove` (+ `eucalypt`).
- [x] Confirm `eu version` works (installed by the environment at startup).
- [x] Scaffold pushed (on a feature branch → PR to `main`, per session policy).
- [x] CI pinned to verified release; first green run.
- [x] **Phase 0** first project — **music** complete (§4.4): scales / triads /
      sevenths / progressions → ABC + LilyPond, with a jazz vocabulary; `eu test` green.
- [ ] **Phase 1** supply-chain cluster (sbom → cvss → vex) + `lib/xml.eu`.
- [ ] **Phase 2** kubernetes + overlays; monitoring-mixin.
- [ ] **Phase 3** diagrams (+ C4); game-data/D&D; OSCAL; sigma.
- [ ] **Repo flipped public** — *deferred until several examples are complete*
      (revised §5.7): green CI on `main` + a licence.
- [ ] **Phase 4** Backstage capstone; threat-model-as-code capstone.

---

## 7. References & sources

Infrastructure / config languages:
- The Configuration Complexity Curse — https://blog.cedriccharly.com/post/20191109-the-configuration-complexity-curse/
- CUE vs Jsonnet vs Dhall vs OPA — https://github.com/cue-lang/cue/discussions/669
- Can Configuration Languages solve complexity? (Brian Grant) — https://itnext.io/can-configuration-languages-dsls-solve-configuration-complexity-eee8f124e13a
- Streamlining Terraform with Jsonnet — https://www.codethink.co.uk/articles/2021/single-configuration-language/
- Declarative Infrastructure with Jsonnet (Databricks) — https://www.databricks.com/blog/2017/06/26/declarative-infrastructure-jsonnet-templating-language.html
- KYAML — https://medium.com/@simardeep.oberoi/kyaml-kubernetes-answer-to-yaml-s-configuration-chaos-0c0c09f51587

Observability / API / catalog:
- kube-prometheus rules & dashboards — https://github.com/prometheus-operator/kube-prometheus/blob/main/docs/customizations/developing-prometheus-rules-and-grafana-dashboards.md
- Dashboards as Code with Grafonnet — https://oneuptime.com/blog/post/2026-02-09-dashboards-as-code-grafonnet/view
- Unifying OpenAPI & AsyncAPI (Specmatic) — https://specmatic.io/appearance/unifying-openapi-asyncapi-designing-json-schemas/
- Structurizr — Why "as code" — https://docs.structurizr.com/as-code
- Best Diagram-as-Code Tools 2026 — https://infrasketch.net/blog/best-diagram-as-code-tools-2026

Creative / general:
- W3C Design Tokens reaches first stable version — https://www.w3.org/community/design-tokens/2025/10/28/design-tokens-specification-reaches-first-stable-version/
- Style Dictionary — https://github.com/style-dictionary/style-dictionary
- LilyPond (programmatic generation) — http://lilypond.org/doc/v2.19/Documentation/web-big-page.html
- Music languages (LilyPond/CSound/SuperCollider/ABC) — https://mundobytes.com/en/Lilypond-CSound-Supercollider-Pure-Data-and-ABC-Notation-music-languages/
- Data Entry in Game Development: The Hidden Bottleneck — https://drafft.dev/blog/data-entry-in-game-development
- 5e Monster Maker (Open5e import, JSON export) — https://github.com/ebshimizu/5e-monster-maker
- EPUB (ZIP of XML/XHTML) — https://en.wikipedia.org/wiki/EPUB
- Plain Text Accounting — https://plaintextaccounting.org/
- BibTeX & CSL (Docear4Word) — https://www.researchgate.net/publication/252322700_Docear4Word_Reference_Management_for_Microsoft_Word_based_on_BibTeX_and_the_Citation_Style_Language_CSL
- GTFS — https://gtfs.org/
- RFC 5545 iCalendar — https://datatracker.ietf.org/doc/html/rfc5545
- Home Assistant YAML dashboards — https://helgeklein.com/blog/creating-custom-home-assistant-dashboards-in-yaml-mode/
- Generative SVG Starter Kit — https://dev.to/georgedoescode/a-generative-svg-starter-kit-5cm1
- OpenType (.fea feature files) — https://en.m.wikipedia.org/wiki/OpenType

Security:
- OSCAL (NIST) — https://pages.nist.gov/OSCAL/
- OSCAL Profile Resolution — https://pages.nist.gov/OSCAL/learn/concepts/processing/profile-resolution/
- VDR, VEX, OpenVEX and CSAF (OpenSSF) — https://openssf.org/blog/2023/09/07/vdr-vex-openvex-and-csaf/
- VEX (Trivy docs) — https://trivy.dev/docs/v0.52/supply-chain/vex/
- CycloneDX SBOM + vulnerability disclosure — https://www.gocodeo.com/post/how-cyclonedx-supports-sbom-compliance-and-vulnerability-disclosure
- SigmaHQ — https://github.com/SigmaHQ/sigma
- Sigma backends — https://sigmahq.io/docs/digging-deeper/backends
- Uncoder.IO (30+ SIEM targets) — https://uncoder.io/
- Threagile — https://threagile.io/
- Threat modelling as code → ATT&CK Navigator (SecOpsTM) — https://github.com/ellipse2v/SecOpsTM

---

## Appendix A — Verified `eu` facts

- Version used: **`eu - Eucalypt v0.7.0.1851`**.
- Linux x86_64 asset:
  `https://github.com/curvelogic/eucalypt/releases/download/0.7.0.1851/eucalypt-x86_64-linux.tgz`
  (sha256 `c349b6de3a831f6469c8f3de98e1c2937343b0fe68f256d2a82dd5270b54b4f5`).
- Other 0.7.0.1851 assets: `eucalypt-aarch64-linux.tgz`, `eucalypt-aarch64-osx.tgz`,
  `eu_windows_amd64.exe`, `SHA256SUMS`.
- Common commands: `eu f.eu` (YAML), `eu -j f.eu` (JSON), `eu -x toml/edn/text/eu f.eu`,
  `eu -t target f.eu`, `eu list-targets f.eu`, `eu test f.eu`, `eu fmt --write f.eu`,
  `eu check [--strict] f.eu`, `eu -e 'expr'`, `eu -o out.json f.eu`.
- Always wrap long renders in `timeout`. Default managed heap 32 GiB
  (`--heap-limit-mib 0` for unbounded). IO needs `--allow-io`/`-I`.

## Appendix B — Why this is a document, not a push

The session that produced this could not create or push to `eucalypt-grove`: a Claude Code
session's repository allow-list is fixed at creation (here: `curvelogic/eucalypt`,
`curvelogic/eucalypt-playground`) and cannot be widened from inside the session, even though
the "Claude" GitHub app has org-wide access, and even though repo creation via API is
separately forbidden (`403`). The fix is to **create the new session with
`curvelogic/eucalypt-grove` in scope** (see §0). The scaffold was built and verified locally
and handed over as a tarball; this document is the seed to resume cleanly.
