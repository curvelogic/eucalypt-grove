# `lib` — shared eucalypt helpers

Reusable helpers imported by grove projects, kept here rather than copied between them.

Import with a source-relative path, e.g. from a project directory:

```
{ import: "../lib/xml.eu" }
```

(Relative imports resolve source-relative first — the importing file's directory — then
the lib path. See `PLAN.md` §2.9.)

## Build helpers on demand

Add a shared helper **alongside the first project that needs it**, not speculatively.

### `xml.eu` — XML / markup emission

Eucalypt *imports* XML but its exporters are non-XML, so XML targets (CSAF, OSCAL,
EPUB/OPF, MusicXML, MARCXML, RSS/Atom, KML/GPX, SVG, TMX) have to be built as text. This
shared emitter does that once — element + attribute construction, arbitrary nesting,
correct escaping of `& < > " '`, an optional declaration and pretty-printing — so every
such target can share it.

The model is deliberately the **same shape eucalypt's own XML importer produces** — an
element is a list `[tag, attrs, child...]`, a text node a bare string — so `to-xml` is the
importer's inverse: `import "xml@f"` → transform → `to-xml` round-trips. `examples/feed.eu`
renders a small Atom feed; `tests.eu` covers the escaping, both renderers, and a round-trip
integrity check (import `examples/feed.xml` back through eucalypt's XML parser, re-emit, and
compare against the model).

```
{ import: "x=../lib/xml.eu" }
doc: x.el-("note", [x.leaf("to", {}, "Tove"), x.leaf("body", {}, "Tom & Jerry")])
main: doc x.to-xml        # <note><to>Tove</to><body>Tom &amp; Jerry</body></note>
```

`x.document` / `x.document-pretty` wrap the same body with an XML declaration.

Render with the text exporter: `eu -x text file.eu`.

#### XML-like element syntax (deferred — pending a parser fix)

A terser, more XML-like element form is intended via eucalypt's *idiot brackets*
(circumfix operators), where `⟨ tag attrs ⟩` is the start tag and a juxtaposed
`[children]` completes it:

```
⟨ parts ⟩: x.el(parts head, parts nth(1))   # define once per unit
feed: ⟨ :a { href: "x" } ⟩["hi"]            # intended → <a href="x">hi</a>
```

This is **blocked for now**: on the pinned `eu` (0.8.1+1970) the postfix
`[…]`/`{…}` call-sugar does not attach to a circumfix-operator result, so
`⟨…⟩[…]` parses as catenation (*"tried to call a list as a function"*) rather
than a call — it only works parenthesised, `(⟨…⟩)[…]`. That looks like a parser
bug and is being investigated upstream; once fixed, the unparenthesised form is
the one we want.

Until then the same thing already works through currying on `el`, since a
delimited `{…}`/`[…]` postfix-applies to a *call*:

```
el(:a){ href: "x" }["hi"]    # → [:a, {href: "x"}, "hi"]  (render with to-xml)
```

