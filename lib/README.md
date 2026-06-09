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

### `xml.eu` — XML / markup emission (planned)

Eucalypt *imports* XML but its exporters are non-XML, so XML targets (CSAF, OSCAL,
EPUB/OPF, MusicXML, MARCXML, RSS/Atom, KML/GPX, SVG, TMX) have to be built as text. A
small, well-tested shared emitter — element + attribute construction, arbitrary nesting,
correct escaping of `& < > " '`, optional prolog and pretty-printing — unlocks all of
them at once.

It will be introduced with the first XML-targeting project (see `PLAN.md` §3.4, §5.6),
with round-trip tests (emit → re-import via eucalypt's XML import → compare) as an
integrity check.
