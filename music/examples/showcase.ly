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
