#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox
#import "@preview/cetz:0.3.4" as cetz

#focus-slide()[Thank you! #speaker-note(time: 0.1, check: true)[
    "Thanks for making time in your schedules, etc"
  ]]

// Drawn in the deck's diagram style.
#let about-venn = cetz.canvas(length: 1.15cm, {
  import cetz.draw: *
  circle(
    (0, 0),
    radius: 1.3,
    fill: ox.header.transparentize(85%),
    stroke: diag.stroke,
  )
  circle(
    (1.5, 0),
    radius: 1.3,
    fill: ox.accent.transparentize(80%),
    stroke: diag.stroke,
  )
  content((-0.55, 0), text(size: 10pt)[Formal\ methods])
  content((2.05, 0), text(size: 10pt)[Security])
})

#slide(title: "About me")[
  #speaker-note(time: 0.21)[
    - Just finished year 3 of the DPhil.
    - Before that I worked in industry on binary reverse engineering and vulnerability analysis.
    - I came here to learn formal methods for security, drawn by Tom's research and his former students.
    - Alongside the DPhil I work half-time at Johns Hopkins APL, so the Department waived the class teaching requirement.
  ]
  #let fig(body) = block(height: 3cm, width: 100%, align(
    center + horizon,
    body,
  ))
  #align(center + horizon, grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 1.5em,
    row-gutter: 1em,
    align: center + top,
    fig(image("../figures/oxford-logo.pdf", height: 2.4cm)),
    fig(image("../figures/jhuapl-logo.svg", height: 2cm)),
    fig(about-venn),

    [Just finished #stress[year 3] of the DPhil],
    [
      #stress[Reverse Engineering] & #stress[Vulnerability Analysis]],
    [Interested in #stress[formal methods] and #stress[security]],
  ))
]

#table-of-contents(
  title: "Roadmap",
  note: speaker-note(time: 0.21)[
    - Quick map of the talk: overview of the topic, the research goals, Paper 1 (USENIX Security '25), Paper 2 and possibly a third, then the publication and submission timelines.
  ],
)

