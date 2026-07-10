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

#### XML-like element syntax (the operator form)

For markup-heavy documents there is a terser, more XML-like element form via
eucalypt's *idiot brackets* (circumfix operators), where `⟨ tag attrs ⟩` is the
start tag and a juxtaposed `[children]` completes it. `⟨ tag attrs ⟩` curries the
constructor, and the `[children]` postfix applies it:

```
⟨ parts ⟩: (parts count) > 1 then(x.el(parts head, parts second), x.el-(parts head))
a: ⟨ :a { href: "x" } ⟩["hi"]      # → <a href="x">hi</a>
br: ⟨ :br ⟩[]                       # → <br/>   (attrs optional)
```

`examples/note.eu` renders a full document this way — nesting, attributes and
`&`-escaping all read close to the markup they produce:

```
note: ⟨ :note { id: "501" } ⟩[
  ⟨ :to ⟩["Tove"],
  ⟨ :from ⟩["Jani"],
  ⟨ :body { type: "text" } ⟩["Pack the maps & the compass."]
]
```

Two things to know:

- **`attrs` is optional** — omit the block for an element with none (`⟨ :br ⟩[]`
  → `<br/>`). The delegate dispatches on the part count to `el` or `el-`.
- The operator is defined **at the use site**, not imported: a circumfix
  operator does not come through a *namespaced* import (`x=…`), so each file
  that wants it repeats the one-line delegate above. (The plain `el`/`el-`/`leaf`
  constructors do come through the namespaced import, and remain the better fit
  for a computed or variable-length child list — see `examples/feed.eu`.)

This needs `eu` **0.11+**: on 0.8.x the postfix `[…]`/`{…}` call-sugar did not
attach to a circumfix-operator result (`⟨…⟩[…]` parsed as catenation), so the
form only worked parenthesised. That parser bug is fixed as of 0.11, which the
grove now tracks (CI installs the latest `eu` release).

