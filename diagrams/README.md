# Diagrams as Code from Eucalypt

> A compact eucalypt graph model → **Graphviz DOT** and **Mermaid**, from
> one source.

## The corpus

Architecture diagrams, dependency graphs, state machines — the pictures
that go in docs and READMEs. People write them by hand in DOT or Mermaid,
or in a drawing tool that the code then drifts from.

## The pain

DOT and Mermaid are *text*, which is good — but text with no structure. A
node id is a bare string repeated across edges; mistype one in an edge and
it silently creates a new dangling node rather than failing. The same graph
in two formats (DOT for `dot`, Mermaid for Markdown) is two hand-kept
copies. And the boilerplate — node declarations, repeated styles — is
copied everywhere.

## The eucalypt approach

A graph is **data**: a block of `nodes` and `edges`. From there:

- **One model, two outputs** — `to-dot` and `to-mermaid` render the same
  graph, so the SVG and the Markdown diagram can't disagree.
- **References as values** — node ids are bound once and referenced from
  edges, so a typo'd endpoint is an unresolved eucalypt variable, not a
  dangling node.
- **Computed structure** — nodes and edges come from `map` / `mapcat` over
  data, so a dependency graph is generated, not drawn.
- **Reusable styles** — a style block merged into many nodes with `<<`.

Output is the literal DOT / Mermaid text, via `eu -x text`.

## Modules

| File | |
|------|---|
| `graph.eu` | `node` / `edge` constructors, and `to-dot` / `to-mermaid` — two renderers over one `{ nodes, edges, ..attrs }` graph model. |

## Running

From this directory:

```sh
eu test tests.eu                                       # run the invariants
eu check --strict *.eu examples/*.eu                   # type-check
eu -x text examples/architecture.eu > arch.dot         # render DOT
eu -x text -t mermaid examples/architecture.eu > arch.mmd
dot -Tsvg arch.dot -o arch.svg                         # ... then render the picture
```

## Examples

- `examples/architecture.eu` — a service architecture (load balancer → web
  → API → stores + queue / worker): node ids bound once and referenced from
  edges, a reusable `store` style, and the one model rendered to **both**
  DOT and Mermaid.
- `examples/deps.eu` — a module dependency graph generated from data (each
  module and what it imports), the nodes and edges produced by `map` /
  `mapcat`; add a row and the diagram follows.

## One model, many outputs

This is the corpus's clearest take on eucalypt's reach: the same `arch`
block is the single source for a Graphviz render *and* a Mermaid render —
the same shape as the `music` corpus (one score → ABC + LilyPond). A
structured model with several text back-ends, kept in lock-step because
there is only one model.
