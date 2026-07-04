# CLAUDE.md

Guidance for Claude Code (and other agents) working in **eucalypt-grove** — a
collection of example, experimental, and incubated [Eucalypt](https://github.com/curvelogic/eucalypt)
projects. Each top-level directory is a self-contained "corpus": one data model
rendered to one or more real-world output formats.

## Read the eucalypt docs *before* writing any `.eu`

Eucalypt makes deliberate, unusual choices (very low-precedence catenation,
metadata via backtick, floor division on `/`, string interpolation, a gradual
structural type system). Guessing from other languages will waste your time —
the authority on how to write eucalypt lives in the **eucalypt repo**, not here.
Read these first (and re-read the gotchas and style guide when anything surprises
you):

- **Syntax / prelude reference** — [`docs/reference/agent-reference.md`](https://github.com/curvelogic/eucalypt/blob/master/docs/reference/agent-reference.md)
  — dense reference for syntax, the prelude, string functions, imports, targets.
- **Syntax gotchas** — [`docs/appendices/syntax-gotchas.md`](https://github.com/curvelogic/eucalypt/blob/master/docs/appendices/syntax-gotchas.md)
  — the unusual precedence and syntax choices, and the traps they create.
- **Style guide** — [`docs/eucalypt-style.md`](https://github.com/curvelogic/eucalypt/blob/master/docs/eucalypt-style.md)
  — idiomatic patterns: pipelines, `when`/`cond`, parameter order, sets for
  membership, folds over recursion, predicates ending in `?`.

`CONTRIBUTING.md` also lists these. When in doubt, fetch the doc and read the
relevant section — do not answer from memory.

## Gotchas that have actually bitten us

A curated subset; the full list is in `syntax-gotchas.md` upstream.

- **Strings and escapes.** A plain `"..."` string is literal — it does **not**
  process `\"`, `\n`, etc., so an embedded `\"` ends the string early (this breaks
  doc strings too). Use a **c-string** `c"..."` for anything containing escapes or
  quotes — including doc/metadata strings: `` ` { doc: c"...\"quoted\"..." } ``.
  Raw strings `r"..."` keep backslashes literal but still interpolate.
- **Interpolation takes references, not calls.** Inside `"{…}"` you may use a
  variable or a **dotted/path lookup** (`{block.a.b}`), but **not a function call**
  (`{f(x)}` resolves as a variable literally named `f(x)`). Bind the call to a
  local name first, then interpolate the name:
  `{ ev: escape(v), out: c"...{ev}..." }.out`. Also: a string literal inside the
  interpolation (`{f("x")}`) collides with the outer quotes — avoid it.
- **Catenation is lowest precedence (20); `.` is tight (90).** `a f` means `f(a)`
  (pipeline). All infix operators bind tighter than catenation, so parenthesise
  comparisons in expressions: `((xs count) = 0)`, not `xs count = 0`.
- **Block fields shadow outer names.** Every `name:` in a block literal shadows any
  outer binding of that name *for the whole block, including its own RHS* — so a
  binding that calls a prelude function of the same name recurses forever. Rename
  it (`total: items count`, not `count: items count`).
- **Other traps.** `/` is floor division (use `÷` for exact); `->` is `const`, not
  a lambda; each `_` is a *new* anaphoric parameter (`_0` to reuse); `has` /
  `lookup-or` / `deep-find` take **symbols** (`:key`); `str.split-on` is a **regex**;
  many "obvious" functions don't exist — check the prelude reference.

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
