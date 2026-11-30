#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox
#import "@preview/cetz:0.3.4" as cetz

#focus-slide()[Thank you! #speaker-note(time: 0.1, check: true)[
    - Thank the assessors for reading the report and for their time.
    - This slide sits second in the deck. If it's meant as the closing slide, move it after Submission timeline.
  ]]

// One small figure per point, drawn in the deck's diagram style.
#let about-years = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  line((0, 0), (3.2, 0), stroke: 1.5pt + ox.header.lighten(45%))
  for (i, y) in ("1", "2", "3").enumerate() {
    circle((i * 1.6, 0), radius: 0.45, ..diag-node)
    content((i * 1.6, 0), text(size: 14pt, fill: diag.on-node, y))
  }
})

#let about-bytes = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  // `0f 05` is `syscall`.
  let bs = ("55", "48", "89", "e5", "0f", "05")
  for (i, b) in bs.enumerate() {
    rect(
      (i * 0.8, 0),
      ((i + 1) * 0.8, 0.8),
      fill: if b in ("0f", "05") { diag.highlight } else { diag.fill },
      stroke: diag.stroke,
    )
    content(((i + 0.5) * 0.8, 0.4), text(size: 12pt, font: mono-font, b))
  }
})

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
  #speaker-note(time: 0.25)[
    - Just finished year 3 of the DPhil.
    - Before that I worked in industry on binary reverse engineering and vulnerability analysis: hence the bytes.
    - I came here to learn formal methods for security, drawn by Tom's research and his former students.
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
    fig(about-years), fig(about-bytes), fig(about-venn),
    [Just finished #stress[year 3] of the DPhil],
    [Before that: industry, in #stress[binary reverse engineering] and #stress[vulnerability analysis]],
    [Here to learn #stress[formal methods] for security, drawn by Tom's research and former students],
  ))
]

#slide(title: "About me")[
  #speaker-note(time: 0.25)[
    - Three years in total, and I've just relocated to the US.
    - Full-time DPhil alongside a half-time role as a Senior Researcher/Engineer at Johns Hopkins APL.
    - The Department waived the teaching requirement because of those work commitments.
  ]
  #cols(columns: (1fr, 1fr))[
    - 3 years total, just relocated to the US
    - Pursued the DPhil full-time while working half-time for my US-based employer
      - Senior Researcher/Engineer, Johns Hopkins Applied Physics Laboratory
    - The Department allowed me to waive the mandatory teaching requirement due
      to my existing work commitments.
  ][
    // Sized so both marks read with similar visual weight: the near-square
    // Oxford logo by height, the wide APL wordmark by width.
    #align(center + horizon, stack(
      spacing: 2.5em,
      image("../figures/oxford-logo.pdf", height: 4cm),
      image("../figures/jhuapl-logo.svg", width: 7.5cm),
    ))
  ]
]

#slide(title: "Presentation Roadmap")[
  #speaker-note(time: 0.25)[
    - Quick map of the talk: overview of the topic, the research goals, Paper 1 (USENIX Security '25), Paper 2 and possibly a third, then the publication and submission timelines.
  ]
  - Topic Overview
  - Research Goals
  - Paper 1 - USENIX 2025
  - Paper 2 (Paper 3?) - unpublished
  - Publication Timeline
  - Submission Timeline
]

