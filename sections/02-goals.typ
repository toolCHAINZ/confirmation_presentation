#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox
#import "@preview/primaviz:0.12.1" as pv
#import "@preview/fletcher:0.5.8" as fletcher
#import "@preview/cetz:0.3.4" as cetz

#import "../ratings.typ": *

#title-slide[Automated CR Synthesis #speaker-note(time: 0.1)[
    "We've seen what a code-reuse attack is, so now, being computer scientists, we must ask `Can we automate that?`"
  ]]

#blank-slide()[
  #speaker-note(time: 0.21, title: [The question])[
    "Briefly, the code-reuse-synthesis problem asks ..."
  ]
  Given a #stress[specification] and a #stress[binary], can we automatically construct a CR Attack?
]

#focus-slide[A Wide Design Space #speaker-note(time: 0.1)[
    "Answering that question requres answering several follow-up questions: there's a wide design space here"
  ]]

#cols-slide(title: "Specifications")[
  #speaker-note(time: 0.42)[
    "The first decision is the specification: what form does it take, and how expressive should it be?"

    "The more a spec can express, the harder it is to synthesize: concrete register values are easy, logic is hard."
  ]
  - What is the form of the specification?
  - How expressive should it be?
][
  #set text(size: 14pt)
  // Example specifications, from least to most expressive.
  #let spec(level, body) = (text(fill: ox.muted, level), body)
  #grid(
    columns: (auto, 1fr),
    column-gutter: .8em,
    row-gutter: .55em,
    align: (right + horizon, left + horizon),
    ..spec[Concrete Register Assignments][`rax = 59`],
    ..spec[Data movement][`rdi ← rsp + 8`],
    ..spec[Operations & Memory][`*0x800000 ← rax + rbx`],
    ..spec[Logic][`if rax = 0 then …`],
  )
  #v(.6em)
  #show regex("\d"): hide
  #pv.line-chart(
    (
      labels: ("Values", "Movement", "Operations", "Logic"),
      values: (1, 2, 4, 9),
    ),
    width: 100%,
    height: 6.5cm,
    line-interpolation: "catmull-rom",
    x-label: [Specification complexity],
    y-label: [Synthesis difficulty],
    theme: (
      ..pv.themes.presentation,
      palette: (ox.header,),
      text-color: ox.ink,
      text-color-light: ox.muted,
      axis-stroke: 0.5pt + ox.rule,
    ),
  )
]

#cols-slide(title: "Gadgets", columns: (1fr, 2fr))[
  #speaker-note(time: 0.42)[
    "The second decision: which code counts as a gadget, and how do we find it?"

    "The first tools used only straight-line sequences ending in `ret`. Later ones did better by allowing other kinds of dispatch, or several basic blocks."

    "To find them, the classic approach finds every `ret` and looks backwards. The alternative is to decode from every byte offset."
  ]
  - What is a gadget?
  - How do we find them?
][
  #set text(size: 14pt)
  // ── Gadget shape: one basic block vs. a control-flow graph ──
  #align(center, grid(
    columns: (auto, auto),
    column-gutter: 3em,
    row-gutter: .5em,
    align: center + horizon,
    diag-box[`pop rdi`\ `pop rsi`\ `ret`],
    // The entry node, `ret` and the caption share one centre line: both side
    // columns get the wider branch's width, and the narrower `pop rdi` side is
    // padded so the diagram's bounding box is symmetric about that line.
    context {
      let w(body) = measure(text(size: diag.size, body)).width
      let (narrow, wide) = (w[`pop rdi`], w[`mov rdi, rbx`])
      pad(left: (wide - narrow) / 2, fletcher.diagram(
        cell-size: (wide + .8em, 0pt),
        spacing: (1.4em, 1.3em),
        ..diag-fletcher,
        {
          let n(pos, body, name) = fletcher.node(
            pos,
            text(size: diag.size, body),
            name: name,
          )
          n((1, 0), [`pop rsi`\ `test rax, rax`\ `je L`], <a>)
          n((0, 1), [`pop rdi`], <b>)
          n((2, 1), [`mov rdi, rbx`], <c>)
          n((1, 2), [`ret`], <d>)
          fletcher.edge(<a>, <b>, "-|>")
          fletcher.edge(<a>, <c>, "-|>")
          fletcher.edge(<b>, <d>, "-|>")
          fletcher.edge(<c>, <d>, "-|>")
        },
      ))
    },
    diag-label[#stress[Simple]],

    diag-label[#stress[Complicated]],
  ))

  #v(1em)

  // ── Gadget discovery over the same bytes ──
  #let bytes = ("48", "89", "c7", "5f", "c3", "0f", "1f", "41", "5e", "c3")
  #let cell = 1.0
  #let strip(overlay) = cetz.canvas(length: 1cm, {
    import cetz.draw: *
    for (i, b) in bytes.enumerate() {
      let is-ret = b == "c3"
      rect(
        (i * cell, 0),
        ((i + 1) * cell, cell),
        fill: if is-ret { diag.highlight } else { diag.fill },
        stroke: 0.5pt + ox.rule,
      )
      content(((i + 0.5) * cell, cell / 2), text(
        size: 12pt,
        font: "IBM Plex Mono",
        b,
      ))
    }
    overlay(bytes)
  })

  #let backward(bytes) = {
    import cetz.draw: *
    for (r, b) in bytes.enumerate() {
      if b != "c3" { continue }
      for k in (1, 2, 3) {
        let (x0, x1) = ((r + 0.5) * cell, (r - k + 0.5) * cell)
        bezier(
          (x0, cell),
          (x1, cell),
          (x0, cell + 0.3 + k * 0.3),
          (x1, cell + 0.3 + k * 0.3),
          stroke: diag.stroke,
          mark: diag.mark,
        )
      }
    }
  }

  #let everywhere(bytes) = {
    import cetz.draw: *
    for i in range(bytes.len()) {
      let x = (i + 0.5) * cell
      line(
        (x, cell + 0.9),
        (x, cell + 0.08),
        stroke: diag.stroke,
        mark: diag.mark,
      )
    }
  }

  #align(center, grid(
    columns: (auto, auto),
    column-gutter: 1em,
    row-gutter: .8em,
    align: (right + bottom, left + bottom),
    diag-label[Find `ret`s,\ look backward], strip(backward),
    diag-label[Decode from\ every offset], strip(everywhere),
  ))
]

#cols-slide(title: "Synthesis", columns: (1fr, 2fr))[
  #speaker-note(time: 0.42)[
    "The third decision is the search itself, which has three problems."

    "Control flow: every gadget has to hand off to the next. A `ret` reads from `[rsp]`; a `jmp rax` needs `rax` set up first."

    "Side effects: gadgets do things you didn't ask for. A stray `mov [rbx], rax` crashes unless `rbx` points somewhere writable."

    "And scale: a typical libc has about 10^5 gadgets, so there are about 10^5k chains of length k."
  ]
  - How to maintain control-flow?
  - How to tolerate side-effects without crashing?
  - How to scale with binary size?
][
  #set text(size: 14pt)

  // ── Control flow: where does each gadget hand off? ──
  #let handoff(g, target, colour) = fletcher.diagram(
    spacing: (2em, 0pt),
    edge-stroke: diag.stroke.thickness + colour,
    {
      fletcher.node((0, 0), g, name: <g>)
      fletcher.node(
        (1, 0),
        text(size: diag.size, fill: colour, target),
        name: <t>,
        inset: .2em,
      )
      fletcher.edge(<g>, <t>, "-|>")
    },
  )
  #let fig-flow = grid(
    columns: (auto, auto),
    column-gutter: 1.5em,
    align: horizon,
    handoff(diag-gadget[`pop rdi`][`ret`], [`[rsp]` = ?], diag.ink),
    handoff(diag-gadget[`pop rdi`][`jmp rax`], [`rax` = ?], diag.ink),
  )

  // ── Side effects: useful vs. collateral instructions ──
  #let fig-effects = grid(
    columns: (auto, auto),
    column-gutter: 1em,
    align: (center + horizon, left + horizon),
    diag-gadget(
      [`pop rdi`],
      ([`mov [rbx], rax`], diag.highlight),
      [`ret`],
    ),
    diag-label[
      #text(fill: ox.accent)[■] may crash!
    ],
  )

  // ── Scale: candidate chains grow as nᵏ ──
  // n ≈ 10⁵ gadgets (typical libc); bar height is log₁₀(nᵏ) = 5k.
  #let fig-scale = cetz.canvas(length: 1cm, {
    import cetz.draw: *
    let (bw, gap, sy) = (0.9, 0.35, 0.09)
    for k in range(1, 6) {
      let x = (k - 1) * (bw + gap)
      let h = 5 * k * sy
      rect(
        (x, 0),
        (x + bw, h),
        fill: ox.header.lighten(100% - k * 15%),
        stroke: none,
      )
      content((x + bw / 2, h + 0.25), text(
        size: 11pt,
        fill: ox.ink,
      )[10#super[#(5 * k)]])
      content((x + bw / 2, -0.3), text(size: 11pt, fill: ox.muted, str(k)))
    }
    line((-0.1, 0), (5 * (bw + gap) - gap + 0.1, 0), stroke: 0.5pt + ox.rule)
    content(((5 * (bw + gap) - gap) / 2, -0.8), text(
      size: 11pt,
      fill: ox.muted,
    )[chain length])
  })

  #align(center, grid(
    columns: (auto, auto),
    column-gutter: 1.2em,
    row-gutter: 2.4em,
    align: (right + horizon, left + horizon),
    diag-label[Every gadget must\ hand off to the next], fig-flow,
    diag-label[Gadgets have\ side-effects], fig-effects,
    diag-label[Possible $N$-length chains\ for \~10#super[5] gadgets],
    fig-scale,
  ))
]

#focus-slide[Existing Approaches\ (a small sample) #speaker-note(time: 0.1)[
    "Here are two existing approaches that set the scene for my work: SGC, which `crackers` builds on, and Ropbot, the current state of the art. I'll rate each on expressive power, flexibility and scalability."
    "The dissertation goes over more of these, and in more detail, but these serve to set the scene"
  ]]

#cols-slide(title: "SGC", footer: rating-notes(
  spec: "Concrete Register Assignments",
  flex: "Any chain admissble by SMT is permitted",
  scale: "Not specifically evaluated",
))[
  #speaker-note(time: 0.21)[
    "SGC, from Schloegel et al. in 2021, structures synthesis purely as an SMT problem."

    "Specs are concrete register assignments. It's very flexible, since any chain the solver accepts is allowed, but that costs it scalability."

    - Say: Schloegel = "SHLUR-gel", German Schlögel (unverified).
  ]
  - Schloegel @schloegel2021sgc, 2021
  - Synthesis fully done in SMT
  - High flexibility, limited scalability
][
  #rating(none, spec: 2.5, flex: 5, scale: 1.5, size: 5cm)
]

#cols-slide(title: "Ropbot", footer: rating-notes(
  spec: "Concrete assignments + data movement + function calling",
  flex: "Symbolic Execution + Graph Search",
  scale: "High performance across benchmarks + real-world usage",
))[
  #speaker-note(time: 0.21)[
    "Ropbot, from Zeng et al. at NDSS 2026, is the current state of the art."

    "Specs can be concrete assignments, data movement and function calls. It uses symbolic execution plus a graph search, and does well on both benchmarks and real-world targets."

    "I'll come back to it, because Paper 2 borrows some of its ideas."

    - Say: Zeng = "dzuhng", rhymes with "sung" (Mark: "Zung").
  ]
  - Zeng @zeng2026ropbot, 2026
  - Current state-of-the-art
][
  #rating(none, spec: 3, flex: 4, scale: 4.2, size: 5cm)
]

#title-slide[Design Goals #speaker-note(time: 0.1)[
    "So, given all that: what would we like to do better?"
  ]]

#blank-slide[
  #speaker-note(time: 0.82, title: [Design goals])[
    - Three clicks.

    "We'd like to design an algorithm with three goals."

    "First, greater expressive power: support every spec other tools support, plus specs no other automated algorithm supports."

    "Second, greater flexibility: be side-effect tolerant, so gadgets that do extra work are still usable, and don't hardcode assumptions about gadget shape or architecture."

    "Third, do that without compromising on scale: match or beat the state of the art where the specs overlap."
  ]
  #stress[1. Greater Expressive Power]
  - Everything other tools support, and specs none support
  #pause
  #stress[2. Greater Synthesis Flexibility]
  - Side-effect tolerant; multi-architecture; no hardcoded gadget shapes
  #pause
  #stress[3. Without Compromising on Scale]
  - Match or beat existing tools where specs overlap
]

#slide[
  #speaker-note(time: 0.21, title: [Two algorithms])[
    "I've developed two algorithms with these goals in mind. They strike different balances between them."

    "The first is `crackers`, published at USENIX Security 2025. The second is `simulacrop`, which I'm preparing for submission."
  ]
  Two algorithms for CR synthesis:
  - `crackers` @denhoed2025pcode: #stress[USENIX Security 2025] #muted[(Ch. 3–5)]
  - `simulacrop`: preparing for submission #muted[(Ch. 3, 6–8)]
]
