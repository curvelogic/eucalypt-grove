# Contributing to Eucalypt Grove

This document covers how grove projects are laid out and the conventions every project
follows. The full vision and roadmap live in [`PLAN.md`](PLAN.md).

## Before writing eucalypt

Eucalypt makes a few deliberate choices that are unusual coming from other
languages — notably very low-precedence catenation, metadata via backtick, and
floor division on `/`. They are reasoned, not traps, but reading these first
saves surprises:

- `docs/reference/agent-reference.md` — dense syntax / prelude reference
- `docs/appendices/syntax-gotchas.md` — the unusual precedence and syntax choices
- `docs/eucalypt-style.md` — idiomatic patterns

## Project layout

Each project is a self-contained directory:

```
<project>/
├── README.md      # corpus, pain, eucalypt approach, how-to-run, targets
├── <project>.eu   # the model + renderers
├── examples/      # at least one realistic worked example
└── tests.eu       # test-* targets exercised by `eu test`
```

Start a new project by copying [`_template/`](_template/).

## Acceptance criteria

A grove project is **complete** when:

- `README.md` covers the corpus, the pain, the eucalypt approach, how to run it, and
  its targets.
- The model + emitters render correct output for at least one realistic example under
  `examples/`.
- `tests.eu` has `test-*` targets that pass under `eu test`, including at least one
  **integrity / invariant** assertion (e.g. "every reference resolves", "output is
  non-empty", "round-trips").
- `eu fmt` is clean; `eu check` is run where the project annotates types.
- Shared logic is factored into `lib/` rather than copied.

## Conventions

- **Docs-first.** Read the references above before writing `.eu`.
- **Format.** Run `eu fmt --write` before committing.
- **Type-check.** Annotate and `eu check` public model shapes where valuable.
- **UK English** in comments and docs (colour, optimise, normalise).
- **Idioms.** Prefer `when` over `if`; pipelines / catenation over deep nesting; `<<`
  for layering; sets for membership; `deep-transform` for recursive rewrites;
  `bimap` / `map-elements` for point-free block transforms.
- **No secrets.** Examples use synthetic or public sample data only.
- **Commits.** Conventional, present-tense, scoped per project — e.g.
  `music: add LilyPond emitter`.

## Testing

`eu test` finds targets named `test-*`, renders each to YAML, parses it back, and
checks for `RESULT: PASS`. Tests that need IO set `requires-io: true` in their target
metadata (skipped gracefully without `--allow-io`). The assertion operators (`//=`,
`//=?`, `//=?>`, `//!`) validate values inside pipelines.

CI installs the latest `eu` release and runs every `*/tests.eu`; keep your project's
tests green.

## Licence

The grove is dual-licensed under [Apache-2.0](LICENSE-APACHE) and
[MIT](LICENSE-MIT). Unless you explicitly state otherwise, any contribution
intentionally submitted for inclusion in the work by you, as defined in the
Apache-2.0 licence, shall be dual licensed as above, without any additional
terms or conditions.
