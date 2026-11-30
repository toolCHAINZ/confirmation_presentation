#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox
#import "@preview/primaviz:0.12.1" as pv
#import "@preview/fletcher:0.5.8" as fletcher
#import "@preview/cetz:0.3.4" as cetz

#import "../ratings.typ": *

#title-slide[Automated CR Synthesis #speaker-note(time: 0.1)[
    - Now the problem this thesis is about.
  ]]

#blank-slide()[
  #speaker-note(time: 0.25, title: [The question])[
    - This is the question: given a specification and a binary, can we build the attack automatically?
    - Pause on it. The rest of the talk is two answers to it.
  ]
  Given a #stress[specification] and a #stress[binary], can we automatically construct a CR Attack?
]

#focus-slide[A wide design space #speaker-note(time: 0.1)[
    - Three questions shape every synthesiser: what the spec looks like, what counts as a gadget, and how you search.
  ]]

#cols-slide(title: "Specifications")[
  #speaker-note(time: 0.5)[
    - What form does the specification take, and how expressive should it be?
    - Walk the ladder: concrete register values (`rax = 59`), data movement (`rdi ← rsp + 8`), operations and memory, and finally logic: if this, then that.
    - The chart has no units on purpose: synthesis gets much harder as the spec gets more expressive. Most tools stop at the first two rungs.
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
  #speaker-note(time: 0.5)[
    - What counts as a gadget? The simple case is a straight run ending in `ret`. A complicated one branches inside and reconverges.
    - How do we find them? The classic way finds every `ret` and looks backward. The alternative decodes from every byte offset.
    - On x86, decoding from unaligned offsets turns up gadgets the compiler never meant to emit.
  ]
  - What counts as a gadget?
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
  #speaker-note(time: 0.5)[
    - Three problems in the search itself.
    - Control flow: every gadget has to hand off to the next. A `ret` reads `[rsp]`; a `jmp rax` needs `rax` set up first.
    - Side effects: a stray `mov [rbx], rax` crashes unless `rbx` points somewhere writable.
    - Scale: a typical libc has around 10^5 gadgets, so chains of length k have about 10^5k candidates.
  ]
  - How to maintain control-flow?
  - How to avoid crashing side-effects?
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

#focus-slide[Existing Approaches\ (a sample) #speaker-note(time: 0.1)[
    - A sample of existing approaches, each rated on expressive power, flexibility and scalability.
  ]]

#cols-slide(title: "The Old-Fashioned Way", footer: rating-notes(
  spec: "Anything the expert can express",
  flex: "Any platform, any gadget",
  scale: "Hours to days of expert effort",
))[
  #speaker-note(time: 0.25)[
    - Shacham introduced ROP and proved it Turing-complete, but gave no automated technique.
    - Practitioners still hand-write chains, because tools lack platform support or can't express the spec they need.
    - Rating: anything the expert can express, on any platform, but it costs hours to days of expert effort.
  ]
  - ROP introduced by Shacham @shacham2007geometry
    - Proven Turing-Complete
    - No automated technique presented
  - Many Exploit Practitioners hand-write CR attacks
    - Tools lack platform support
    - Tools can't synthesize needed spec
][#rating(none, spec: 5, flex: 5, scale: 0.1, size: 5cm)]

#cols-slide(title: "ROPGadget", footer: rating-notes(
  spec: "Fixed prewritten specification",
  flex: "Requires fixed x86 gadgets",
  scale: "Simple and fast",
))[
  #speaker-note(time: 0.25)[
    - A practitioner tool from 2011, mainly an aid to manual work.
    - Its autochainer builds the `execve` chain only: a fixed spec from fixed x86 gadget patterns. Simple and fast.
  ]
  - Exploit Practitioner tool published in 2011 @salwan2011ropgadget
  - Mainly an aid in manual synthesis
  - Includes "autochainer" for `execve`
][
  #rating(none, spec: 0.1, flex: 0.1, scale: 4.2, size: 5cm)
]

#cols-slide(title: "Q", footer: rating-notes(
  spec: "Linear-time computation + function-calling",
  flex: "Limited side-effects: gadgets sorted into fixed semantic categories",
  scale: "Not specifically evaluated",
))[
  #speaker-note(time: 0.25)[
    - Schwartz et al., 2011: the first academic synthesiser. No artifact is available.
    - Linear computation plus function calls, but gadgets are sorted into fixed semantic categories, which limits side effects. Scale wasn't evaluated.
  ]
  - Schwartz @schwartz2011q, 2011
  - No artifact available
  - First academic synthesizer
][
  #rating(none, spec: 3.5, flex: 3.2, scale: 0, size: 5cm)
]

#cols-slide(title: "SGC", footer: rating-notes(
  spec: "Concrete Register Assignments",
  flex: "Any chain admissble by SMT is permitted",
  scale: "Not specifically evaluated",
))[
  #speaker-note(time: 0.25)[
    - Schloegel et al., 2021: the whole synthesis problem in SMT.
    - Spec is concrete register assignments. Very flexible, because any chain the solver admits is allowed, but limited scalability.
  ]
  - Schloegel @schloegel2021sgc, 2021
  - Synthesis fully done in SMT
  - High flexibility, limited scalability
][
  #rating(none, spec: 2.5, flex: 5, scale: 1.5, size: 5cm)
]

#cols-slide(title: "RISCy ROP", footer: rating-notes(
  spec: "Arbitrary function calls (register setup + call)",
  flex: "Symbolic execution; first to target RISC-V and ARM64",
  scale: "Multi-stage chains for nginx and libc binaries",
))[
  #speaker-note(time: 0.25, check: true)[
    - Cloosters et al., 2022: gadget analysis by symbolic execution, and the first to target RISC-V and ARM64, which have no stack-based `ret`.
    - Spec: arbitrary function calls. Showed multi-stage chains for nginx and libc.
    - Its scores here are identical to SGC's (2.5, 5, 1.5). Check that's intended and not a copy-paste.
  ]
  - Cloosters @cloosters2022riscyrop, 2022
  - Gadget analysis via symbolic execution
  - Targets RISC ISAs with no stack-based `ret`
][
  #rating(none, spec: 2.5, flex: 5, scale: 1.5, size: 5cm)
]

#cols-slide(title: "Ropbot", footer: rating-notes(
  spec: "Concrete assignments + data movement + function calling",
  flex: "Symbolic Execution + Graph Search",
  scale: "High performance across benchmarks + real-world usage",
))[
  #speaker-note(time: 0.25)[
    - Zeng et al., NDSS 2026: the current state of the art.
    - Spec: concrete assignments, data movement and function calls. Symbolic execution plus a graph search. Strong performance on benchmarks and real-world use.
    - I'll come back to it in detail: Paper 2 builds on its ideas.
  ]
  - Zeng @zeng2026ropbot, 2026
  - Current state-of-the-art
][
  #rating(none, spec: 3, flex: 4, scale: 4.2, size: 5cm)
]

#title-slide[Design Goals #speaker-note(time: 0.1)[
    - What I set out to do better.
  ]]

#blank-slide[
  #speaker-note(time: 1, title: [Design goals])[
    - Three clicks.
    - Expressive power: support every spec other tools support, plus specs no tool supports.
    - Flexibility: no binning of gadgets into categories, no assumed gadget shape, no architecture-specific assumptions.
    - Without giving up scale: match or beat existing tools where the specs overlap.
  ]
  #stress[1. Greater Expressive Power]
  - Support all specifications supported by other tools.
  - Support specifications no other tool supports
  #pause
  #stress[2. Greater Synthesis Flexibility]
  - Do not require binning of gadgets into semantic categories
  - Do not hardcode assumptions about gadget shape
  - Do not hardcode assumptions about specific architectures
  #pause
  #stress[3. Without Compromising on Scale]
  - Should still match or beat existing approaches on overlapping specifications
]

#slide[
  #speaker-note(time: 0.5, title: [Two algorithms])[
    - I've developed two algorithms with these goals. They strike different balances.
    - Algorithm 1 is `crackers`, published at USENIX Security 2025. Algorithm 2 is `simulacrop`, being prepared for submission.
  ]
  - Developed two algorithms for CR synthesis
    - Both had these goals, both achieved a different balance
    - Alg 1: `crackers` @denhoed2025pcode (USENIX 2025)
    - Alg 2: `simulacrop` (preparing for submission)
]
