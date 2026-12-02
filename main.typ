// Confirmation of Status — entry point.
// Build:  just build
#import "oxford-theme.typ": *

#show: oxford-theme

#front-slide(
  title: [Automated Synthesis of Code-Reuse Attacks #speaker-note(time: 0.21)[
      - Thank everyone for coming. I'm Mark, at Balliol, supervised by Tom Melham.
      - The title is the thesis title: automated synthesis of code-reuse attacks, building up to branching-time (guarded) specifications.
      - Plan: background on code reuse, the research goals, the two algorithms (`crackers`, then `simulacrop`), then the plan to submit.
    ]],
  subtitle: [from Branching-Time Specifications],
  authors: [Mark DenHoed],
  info: [Balliol College · Supervisor: Prof. Tom Melham],
)

#include "sections/00-intro.typ"
#include "sections/01-code-reuse-attacks.typ"
#include "sections/02-goals.typ"

#include "sections/03-crackers.typ"
#include "sections/04-simulacrop.typ"
#include "sections/05-plans.typ"

#bibliography-slide(bibliography("refs.bib"))

#focus-slide([Questions?])
