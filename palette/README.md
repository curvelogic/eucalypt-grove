# Colour Palette from Eucalypt

> A base colour → a full tonal ramp, with WCAG contrast as a checkable
> number.

## The corpus

Design systems need full tonal ramps (50–950) per colour, and text/surface
pairings that actually meet accessibility standards. Designers hand-tune the
ramps and eyeball the contrast; tools exist to generate both.

## The pain

A ten-stop ramp per colour, tuned by hand, is tedious and inconsistent. And
"is this text readable on that surface?" is a precise question — the WCAG
contrast ratio — usually answered by guesswork or a separate checker, away
from where the colours are defined.

## The eucalypt approach

This is eucalypt as a **computation engine** — the counterpart to the
data-shaping corpora:

- **Ramps are computed** — `ramp(base)` mixes the base toward white (the
  tints) and toward black (the shades) in sRGB, so a full 50–950 scale comes
  from one colour.
- **Contrast is real** — `contrast` is the WCAG ratio, luminance linearised
  through the sRGB gamma curve (`^2.4`); `aa?` / `aaa?` are honest 4.5 / 7
  gates, and `contrast("#000000", "#ffffff")` is exactly **21**.
- **It feeds `design-tokens`** — the ramps are precisely the colour scales a
  token tree consumes, so "generate the ramp here, emit every platform
  there" is one pipeline.

## Modules

| File | |
|------|---|
| `palette.eu` | hex ↔ RGB, `mix`, `ramp` (a 50–950 tonal scale), and WCAG `luminance` / `contrast` / `aa?` / `aaa?`. |

## Running

```sh
eu test tests.eu                     # run the invariants
eu check --strict *.eu examples/*.eu # type-check
eu examples/palette.eu               # the ramps + an accessibility report
eu -j examples/palette.eu -t ramps   # just the colour scales
```

## Examples

- `examples/palette.eu` — four base colours expanded to full ramps, plus a
  contrast report (e.g. white-on-brand clears AA at 4.85:1 but not AAA, the
  number computed not guessed).

## Computation, not just shaping

The other grove corpora mostly *arrange* data — handles, merges, fan-out.
This one *derives* it: sRGB mixing and the WCAG luminance curve are real
arithmetic, and the accessibility gates are assertions over computed values.
It pairs with `design-tokens`: generate the ramps here, drop them into a
token tree there, emit every platform from the one source.
