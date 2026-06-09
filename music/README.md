# music — scales, chords and progressions → ABC and LilyPond

A compact music-theory model rendered to two notation formats from one source.

## Corpus & pain

Music engraving and interchange formats — **ABC**, **LilyPond**, **MusicXML** —
are explicitly designed to be *machine-generated*, which is exactly why
algorithmic composition and theory tooling exist. Yet scales, chord voicings and
progressions are still typically written out by hand, one note at a time, for
each key and each target format. The theory that relates them (a major scale is
an interval pattern; a diatonic triad is thirds stacked on a scale degree) is
implicit, so the same musical idea is re-encoded — and can drift — across every
key and every format.

## Why eucalypt fits

The theory *is* computation, and eucalypt is a computation engine that emits
text. So the relationships are written once, as functions:

- a **scale** is the running sum (`scanl`) of an interval pattern;
- a **chord** is thirds stacked on a scale degree — triads or sevenths — with
  its quality (`Dm7`, `G7`, `Cmaj7`, `Bm7b5`, …) *derived* from the resulting
  intervals;
- a **progression** picks degrees from the diatonic chords.

One model then renders to multiple formats via [render targets](#targets): the
same C major scale and jazz ii7–V7–Imaj7 progression become ABC, LilyPond, or a
structured data summary — no re-encoding, no drift. The two renderers live in
their own namespaces (`abc.note`, `abc.tune`, `ly.note`, `ly.score`, …).

## Layout

| File | Role |
|------|------|
| [`music.eu`](music.eu) | The library: pitch, scale, chord and progression model + the ABC and LilyPond renderers. Functions only — importable, no targets. |
| [`examples/showcase.eu`](examples/showcase.eu) | A worked example — the C major scale, its diatonic triads and sevenths, and a jazz ii7–V7–Imaj7 progression — exposing the `:main`, `:abc` and `:lilypond` targets. |
| [`examples/showcase.abc`](examples/showcase.abc), [`examples/showcase.ly`](examples/showcase.ly) | Reference output rendered from the showcase. |
| [`tests.eu`](tests.eu) | Invariants and round-trips run by `eu test`. |

## Running

```sh
eu examples/showcase.eu              # structured summary (YAML)
eu -t abc examples/showcase.eu       # ABC notation
eu -t lilypond examples/showcase.eu  # LilyPond
eu list-targets examples/showcase.eu # list the targets
```

## Rendering & playing the output

The point isn't to *replace* a notation editor — it's to **generate** notation
and audio from a model. The quickest ways to turn the output into something you
can see and hear:

**ABC** (`eu -t abc examples/showcase.eu > out.abc`)

- *Instant, no install:* paste it into a web ABC editor such as the
  [abcjs editor](https://editor.drawthedots.com/) — you get engraved notation
  **and** click-to-play audio immediately.
- *To MIDI (audio):* `abc2midi out.abc -o out.mid` (from the `abcmidi` package),
  then play `out.mid` in any player.
- *To sheet music:* `abcm2ps out.abc -O out.ps` → PostScript/PDF.

**LilyPond** (`eu -t lilypond examples/showcase.eu > out.ly`)

- `lilypond out.ly` → `out.pdf` (engraved score). Add a `\midi { }` block to the
  score to also emit a `.midi` you can play.

### Why generate it?

This is less useful for *composing* than for **producing practice and study
material at scale** — exactly the repetitive, must-stay-consistent artefacts the
grove targets:

- **practice routines** — every scale or mode through all twelve keys, ii–V–I in
  every key, arpeggio patterns — as playable MIDI and printable sheets;
- **ear-training drills** — generate and randomise chord-quality or interval
  exercises from the model;
- **reference cards** — the diatonic chords/sevenths of a key as a table.

Define the routine once as data; render it to something you can play or print.

### Sample output

The ABC for the showcase:

```abc
X:1
T:Grove demo — C major (jazz ii–V–I)
M:4/4
L:1/4
K:C
C D E F | G A B c
[DFAc] [GBdf] [CEGB]
```

…and the same model as LilyPond:

```lilypond
\version "2.24.0"
\header { title = "Grove demo — C major (jazz ii–V–I)" }
\score {
  \new Staff {
    \clef treble
    \key c \major
    \time 4/4
    c'4 d' e' f' g' a' b' c'' <d' f' a' c''>4 <g' b' d'' f''>4 <c' e' g' b'>4
  }
  \layout { }
}
```

## Targets

`examples/showcase.eu` exposes three targets over one model:

| Target | Format | Output |
|--------|--------|--------|
| `main` | YAML | The scale, the seven diatonic triads *and* sevenths (with Roman numerals and qualities), and the jazz progression — the model computed as data. |
| `abc` | text | ABC notation. |
| `lilypond` | text | A LilyPond score. |

## Using the library

```eu
{ import: "music.eu" }

g-major: scale-notes(:major, 67)         # G major from MIDI 67 (G4)
ii-chord: triad(:major, 60, 1)           # D minor in C major: [62, 65, 69]
ii-quality: ii-chord chord-quality       # :minor
v7: seventh(:major, 60, 4)               # G7: [67, 71, 74, 77]
v7-name: chord-name(:sharp, v7)          # "G7"
```

Pitches are MIDI note numbers (middle C = 60); pitch classes are 0–11.

Supported modes: the diatonic `major`/`natural-minor`/`harmonic-minor`/
`melodic-minor` and church modes (`dorian`, `phrygian`, `lydian`, `mixolydian`,
`locrian`), the **modes of the melodic minor** for jazz (`dorian-flat-2`,
`lydian-augmented`, `lydian-dominant`, `mixolydian-flat-6`, `half-diminished`,
`altered`), and `messiaen-3`.

Chord qualities recognised by `chord-quality` / `chord-name`: triads (major,
minor, diminished, augmented) and sevenths (`maj7`, `7`, `m7`, `m7b5`, `dim7`,
`mMaj7`).

## Tests

```sh
eu test tests.eu
```

The suite covers scale-interval expansion (including the jazz scales), pitch /
octave naming, the diatonic triad *and* seventh qualities and names of C major,
the ii7–V7–Imaj7 resolution, and **integrity invariants** — triads have three
notes, sevenths four, every scale note names cleanly, and each renderer produces
non-empty output with the expected anchors.

## Notes

**MusicXML** (the third format named in the corpus) is XML, which eucalypt does
not yet emit natively. It is deferred until the shared `lib/xml.eu` helper lands
(see the repository `PLAN.md` §3.4) — at which point the same model gains a third
renderer with no change to the theory.

**Future direction — jazz song forms.** The chord/progression model is a natural
base for encoding higher-level harmonic vocabulary: naming recurring cells
(turnarounds, cadences) and assembling standards and forms from them, in the
spirit of Conrad Cork's *A New Guide to Harmony with LEGO Bricks*. See
`PLAN.md` §3.2 (C4).
