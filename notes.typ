// Speaker notes as a document to keep open beside the slides.
// Build: just notes   (reads out/notes.json, written from the slide source)
#import "oxford-colors.typ" as ox
#import "speaker-notes.typ": clock
#import "pronunciation.typ": pronunciations

#let slides = json("out/notes.json")
#let talk = [Automated Synthesis of Code-Reuse Attacks]

#set document(title: [Speaker notes: #talk])
#set page(
  paper: "a4",
  margin: (x: 1.6cm, top: 1.5cm, bottom: 1.6cm),
  fill: ox.bg,
  footer: context align(center, text(
    size: 9pt,
    fill: ox.muted,
    counter(page).display("1 / 1", both: true),
  )),
)
#set text(font: "IBM Plex Sans", size: 12pt, fill: ox.ink)
#set par(leading: .55em)
#show raw: set text(font: "IBM Plex Mono", size: 1.1em, fill: ox.oxviridian)

// ── A note's Markdown, rendered: "- " items (indented two spaces per level),
// `raw`, **strong**, *emph*. Nothing else is interpreted.
#let inline(s) = {
  let parts = s.split("`")
  for (i, part) in parts.enumerate() {
    if calc.odd(i) { raw(part) } else {
      for (j, bold) in part.split("**").enumerate() {
        let body = for (k, it) in bold.split("*").enumerate() {
          if calc.odd(k) { emph(it) } else { it }
        }
        if calc.odd(j) { strong(body) } else { body }
      }
    }
  }
}
#let render(md) = {
  for line in md.split("\n") {
    if line.trim() == "" {
      v(.3em)
      continue
    }
    let indent = line.len() - line.trim(at: start).len()
    let t = line.trim()
    let (bullet, rest) = if t.starts-with("- ") { (true, t.slice(2)) } else {
      (false, t)
    }
    block(
      above: .45em,
      below: .45em,
      inset: (left: (indent / 2) * 1.1em),
      if bullet {
        grid(
          columns: (1em, 1fr),
          text(fill: ox.header)[•], inline(rest),
        )
      } else { inline(rest) },
    )
  }
}

#let total = slides.map(s => if s.time == none { 0 } else { s.time }).sum()
#let checks = slides.filter(s => s.check).map(s => s.slide)
#let missing = (
  slides
    .filter(s => s.note == none and s.kind not in ("references",))
    .map(s => s.slide)
)

// ── Header ──────────────────────────────────────────────────────────────
#text(size: 20pt, font: "Spectral", fill: ox.header)[Speaker notes]\
#text(size: 13pt, fill: ox.muted)[#talk]
#v(.4em)
#grid(
  columns: (auto, 1fr),
  column-gutter: 1em,
  row-gutter: .5em,
  text(fill: ox.muted)[Total],
  [*#clock(total)* (minutes:seconds), over #slides.len() slides],
  text(fill: ox.muted)[Numbers],
  [are the deck's slide counter (N / #slides.len()). The time after #sym.arrow.r is when that slide should be finished.],
  ..if checks.len() > 0 {
    (
      text(fill: ox.muted)[Check],
      [slides #checks.map(str).join(", "): drafted, read before the talk],
    )
  },
  ..if missing.len() > 0 {
    (text(fill: ox.muted)[No note], [slides #missing.map(str).join(", ")])
  },
)
#line(length: 100%, stroke: .6pt + ox.rule)

// ── Pronunciation guide ─────────────────────────────────────────────────
#text(size: 13pt, weight: "semibold", fill: ox.header)[Pronunciation]
#v(-.2em)
#grid(
  columns: (auto, 1fr),
  column-gutter: 1em,
  row-gutter: .45em,
  ..pronunciations
    .map(p => (
      strong(p.name),
      [#p.say #text(
          size: 10pt,
          fill: ox.muted,
        )[· #p.who#if not p.verified [ · unverified]]],
    ))
    .flatten(),
)
#line(length: 100%, stroke: .6pt + ox.rule)

// ── One entry per slide ─────────────────────────────────────────────────
#let elapsed = 0
#for s in slides {
  if s.time != none { elapsed += s.time }
  let section = s.kind == "section" or s.kind == "front"
  let title = if s.title != none { inline(s.title) } else if (
    s.kind == "unmarked"
  ) {
    text(fill: ox.muted)[page outside any slide (a top-level `#todo`?)]
  } else { text(fill: ox.muted)[untitled] }
  let timing = if s.time != none {
    text(size: 10pt, fill: ox.muted)[⏱ #s.time min #sym.arrow.r #clock(elapsed)]
  }
  let tag = if s.check {
    box(
      fill: ox.accent.lighten(80%),
      stroke: .5pt + ox.accent,
      radius: 2pt,
      inset: (x: .35em, y: .15em),
      text(size: 9pt, fill: ox.danger)[check],
    )
  }
  if s.note == none and s.kind == "references" { continue }
  block(
    breakable: false,
    above: if section { 1.4em } else { .9em },
    below: 0em,
    {
      if section {
        block(
          width: 100%,
          fill: ox.header,
          inset: (x: .6em, y: .4em),
          radius: 2pt,
          grid(
            columns: (1fr, auto),
            align: (left + horizon, right + horizon),
            text(fill: ox.on-header, font: "Spectral", size: 14pt)[#s.slide #h(
                .6em,
              ) #title],
            if s.time != none {
              text(
                size: 10pt,
                fill: ox.on-header,
              )[⏱ #s.time min #sym.arrow.r #clock(elapsed)]
            },
          ),
        )
      }
      grid(
        columns: (2.2em, 1fr, auto),
        column-gutter: .6em,
        align: (right + top, left + top, right + top),
        if not section {
          text(size: 14pt, weight: "semibold", fill: ox.header, str(s.slide))
        },
        if not section {
          text(weight: "semibold", title) + if tag != none { h(.5em) + tag }
        } else { tag },
        if not section { timing },
      )
      if s.note != none {
        pad(left: 2.8em, top: -.2em, render(s.note))
      } else {
        pad(left: 2.8em, text(size: 10pt, fill: ox.muted)[no note])
      }
    },
  )
}
