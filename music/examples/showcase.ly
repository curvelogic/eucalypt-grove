\version "2.24.0"
\header { title = "Grove demo — C major" }
\score {
  \new Staff {
    \clef treble
    \key c \major
    \time 4/4
    c'4 d' e' f' g' a' b' c'' <d' f' a'>4 <g' b' d''>4 <c' e' g'>4
  }
  \layout { }
}
