# Design Tokens from Eucalypt

> One token source → **CSS, SCSS, JS, Android XML and iOS Swift**.

## The corpus

Design tokens are the named, atomic design decisions a system is built from
— `color.blue.500 = #3b82f6`, `space.4 = 16px`, `radius.md = 8px`. The W3C
**Design Tokens (DTCG)** spec standardised the JSON format; **Style
Dictionary** is the incumbent tool that compiles one token file into many
platform outputs. This corpus does the same job, in eucalypt.

## The pain

A real system is a matrix — brands × platforms — and each platform wants
the *same* token in its own naming, colour encoding and units:

| target | `color.blue.500` becomes |
|--------|--------------------------|
| CSS | `--color-blue-500: #3b82f6;` |
| SCSS | `$color-blue-500: #3b82f6;` |
| JS | `"color-blue-500": "#3b82f6"` |
| Android | `<color name="color_blue_500">#FF3B82F6</color>` |
| iOS | `static let colorBlue500 = UIColor(red: 0.231, green: 0.510, blue: 0.965, alpha: 1)` |

Keeping hundreds of tokens consistent across all of those by hand is the
drift-prone work tooling exists for.

## The eucalypt approach

A token tree is **data** — nested groups of `color` / `dimension` leaves.
From there:

- **One source, many platforms** — `to-css`, `to-scss`, `to-js`,
  `to-android`, `to-ios` over the same tree, so the outputs can't disagree.
- **References resolve at generation time** — `semantic.primary` is
  `color.blue.600`, an ordinary value reference; the *resolved literal* is
  emitted, and a renamed palette entry can't leave a stale copy behind.
- **Overlays with `<<`** — a theme (or brand) is its *difference* from the
  base, deep-merged on, not a second full copy.
- **Colour re-encoding is a function** — hex stays hex for CSS, becomes
  `#AARRGGBB` for Android, and 0–1 `UIColor` floats for iOS, with the byte
  arithmetic done here.

Output is the literal platform text, via `eu -x text`.

## Modules

| File | |
|------|---|
| `tokens.eu` | `color` / `dimension` leaf constructors, a tree `flatten`, name-casing (kebab / snake / camel), hex colour maths, and the five `to-*` formatters. |

## Running

From this directory:

```sh
eu test tests.eu                                      # run the invariants
eu check --strict *.eu examples/*.eu                  # type-check
eu -x text examples/brand.eu            > tokens.css  # CSS (the default target)
eu -x text -t scss    examples/brand.eu > _tokens.scss
eu -x text -t js      examples/brand.eu > tokens.js
eu -x text -t android examples/brand.eu > colors.xml
eu -x text -t ios     examples/brand.eu > Tokens.swift
```

## Examples

- `examples/brand.eu` — one brand's tokens (colour scales, spacing, radii,
  and a semantic layer that references the palette) rendered to all five
  platforms.
- `examples/themes.eu` — light and dark themes from one base, the dark theme
  a small `<<` overlay of just the roles that change.

## One model, many outputs

This is the purest version of the thesis the `diagrams` and `music` corpora
gesture at: a single structured model with a fan of text back-ends. It's the
real-world, broad-audience case — a working alternative to Style Dictionary
— where the back-ends stay in lock-step because there is only one source of
truth.
