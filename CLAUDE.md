# CLAUDE.md

Guidance for Claude Code (and other agents) working in **eucalypt-grove** — a
collection of example, experimental, and incubated [Eucalypt](https://github.com/curvelogic/eucalypt)
projects. Each top-level directory is a self-contained "corpus": one data model
rendered to one or more real-world output formats.

## Read the eucalypt docs *before* writing any `.eu` — this is mandatory

Eucalypt makes deliberate, unusual choices (very low-precedence catenation,
metadata via backtick, floor division on `/`, string interpolation, a gradual
structural type system). Guessing from other languages will waste your time, and
so will working from memory — the authority on how to write eucalypt lives in
the **eucalypt repo**, not here. You **must** read these before writing,
reviewing or modifying any eucalypt code, and re-read the gotchas and style
guide whenever anything surprises you:

- **Syntax / prelude reference** — [`docs/reference/agent-reference.md`](https://github.com/curvelogic/eucalypt/blob/master/docs/reference/agent-reference.md)
  — dense reference for syntax, the prelude, string functions, imports, targets.
- **Syntax gotchas** — [`docs/appendices/syntax-gotchas.md`](https://github.com/curvelogic/eucalypt/blob/master/docs/appendices/syntax-gotchas.md)
  — the unusual precedence and syntax choices, and the traps they create
  (catenation precedence, strings and escapes, interpolation limits, block-field
  shadowing, symbol-taking functions). Every trap that has bitten this project
  is recorded there; assume they will bite you too.
- **Style guide** — [`docs/eucalypt-style.md`](https://github.com/curvelogic/eucalypt/blob/master/docs/eucalypt-style.md)
  — idiomatic patterns: pipelines, `when`/`cond`, parameter order, sets for
  membership, folds over recursion, predicates ending in `?`.
- **LLM docs** — [`docs/llms.txt`](https://github.com/curvelogic/eucalypt/blob/master/docs/llms.txt)
  (index) and [`docs/llms-full.txt`](https://github.com/curvelogic/eucalypt/blob/master/docs/llms-full.txt)
  (the whole documentation corpus in one file) when you need coverage beyond
  the three above.

`CONTRIBUTING.md` also lists these. When in doubt, fetch the doc and read the
relevant section — do not answer from memory.

## Verifying a corpus

`eu` is installed in the environment (CI tracks the latest release). For any change:

```
eu test <corpus>/tests.eu          # test-* targets; checks RESULT: PASS
eu check --strict <corpus>/*.eu    # type annotations
eu fmt --write <corpus>/*.eu       # format before committing
```

CI (`.github/workflows/ci.yml`) runs `eu test` on every `*/tests.eu` and
`eu check --strict` on every corpus **except `music`** (the one not yet
`--strict`-clean). New corpora are covered automatically by that denylist.

## Project conventions

See `CONTRIBUTING.md` for the full set; the essentials:

- **Layout.** One directory per corpus: `README.md`, `<corpus>.eu` (model +
  renderers), `examples/` (≥1 realistic worked example), `tests.eu`. Copy
  `_template/` to start one.
- **Done means:** README covers corpus/pain/approach/how-to-run/targets; the model
  renders correct output for a real example; `tests.eu` has `test-*` targets that
  pass, including at least one **integrity/invariant** assertion (e.g. "every
  reference resolves", a round-trip); `eu fmt` clean; `eu check` where types are
  annotated; shared logic factored into `lib/` not copied.
- **Shared helpers** live in `lib/` (e.g. `lib/xml.eu`), imported source-relative:
  `{ import: "x=../lib/xml.eu" }`.
- **UK English** in comments and docs (colour, optimise, normalise).
- **Commits.** Conventional, present-tense, scoped per corpus — e.g.
  `music: add LilyPond emitter`.
- **No secrets / synthetic data only** in examples.

`PLAN.md` is the roadmap and idea compendium — consult §4 (selected projects /
phases) and §6 (build-order checklist) when deciding what to build next.
