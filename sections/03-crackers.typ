#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox
#import "@preview/cetz:0.3.4" as cetz

#title-slide[`crackers`: Conflict-driven Synthesis #speaker-note(time: 0.1)[
    - Paper 1: conflict-driven synthesis.
  ]]

#cols-slide(title: "Approach")[
  #speaker-note(time: 0.5)[
    - When I started, SGC was the state of the art, and its main problem was scale.
    - It builds one SSA formula over every gadget in every chain slot: N gadgets and L slots is N^L candidate chains in a single query.
    - So it has to downsample the gadget library aggressively.
  ]
  - The state of the art was SGC
  - SGC's chief issue was scalability
    - A fully-connected Single-Static-Assignment
      formula for all possible chains
    - Scales poorly with library size
    - Requires aggressive downsampling
][
  // ── SGC: one formula over every gadget in every chain slot ──
  #let sgc-fig = cetz.canvas(length: 1.35cm, {
    import cetz.draw: *
    let slots = ([1], [2], [$L$])
    let gadgets = ([$g_1$], [$g_2$], [$g_3$], [$g_N$])
    let (bw, bh, dx, dy) = (1.0, 0.55, 2.1, 0.85)
    let n = gadgets.len()
    let ys = range(n).map(r => (
      (n - 1) / 2 * dy - r * dy - if r == n - 1 { 0.35 } else { 0 }
    ))
    let xs = range(slots.len()).map(c => (c + 1) * dx)
    let x-end = (slots.len() + 1) * dx

    // Every gadget in slot k may be followed by every gadget in slot k+1.
    for y in ys { line((0.45, 0), (xs.first() - bw / 2, y), stroke: diag.wire) }
    for c in range(slots.len() - 1) {
      for y0 in ys {
        for y1 in ys {
          line(
            (xs.at(c) + bw / 2, y0),
            (xs.at(c + 1) - bw / 2, y1),
            stroke: diag.wire,
          )
        }
      }
    }
    for y in ys {
      line((xs.last() + bw / 2, y), (x-end - 0.45, 0), stroke: diag.wire)
    }

    for (c, x) in xs.enumerate() {
      for (r, y) in ys.enumerate() {
        rect((x - bw / 2, y - bh / 2), (x + bw / 2, y + bh / 2), ..diag-rect)
        content((x, y), text(size: 14pt, gadgets.at(r)))
      }
      content((x, (ys.at(n - 2) + ys.at(n - 1)) / 2), text(
        size: 11pt,
        fill: diag.label,
      )[$dots.v$])
      content((x, ys.last() - 0.75), diag-label[slot #slots.at(c)])
    }
    content((xs.at(1) + dx / 2, ys.last() - 0.75), text(
      size: 11pt,
      fill: diag.label,
    )[$dots$])

    circle((0, 0), radius: 0.45, ..diag-node)
    content((0, 0), text(size: diag.size, fill: diag.on-node)[pre])
    circle((x-end, 0), radius: 0.45, ..diag-node)
    content((x-end, 0), text(size: diag.size, fill: diag.on-node)[post])

    // The whole thing is a single SMT query.
    let top = ys.first() + bh / 2 + 0.25
    rect(
      (-0.75, ys.last() - 1.15),
      (x-end + 0.75, top + 0.55),
      stroke: diag.group,
      radius: 4pt,
    )
    content((x-end / 2, top + 0.25), text(
      size: 14pt,
      fill: diag.group-label,
    )[one SSA formula])
  })

  #align(center + horizon, stack(spacing: 1em, sgc-fig, diag-label[
    $N$ gadgets #sym.times $L$ slots
    $=> N^L$ candidate chains in one query
  ]))
]

#cols-slide(title: "Approach")[
  #speaker-note(time: 0.25)[
    - Two questions. Scale: one concrete chain is cheap to reason about, so separate picking gadgets from modelling the chain byte-precisely.
    - Walk the figure: one SAT problem picks a gadget per slot; each candidate gets its own small SMT problem.
    - If the SMT check fails, its UNSAT core becomes a conflict clause that goes back to the SAT problem. If it passes, we have a chain.
    - Flexibility: SGC's artifact is x64-only. Can we be architecture-agnostic?
  ]
  - Can we improve scalability?
    - Models of individual chains are cheap to reason over
    - Separating gadget selection from byte-precise chain modeling could avoid SMT blowup and allow extra candidates.
  - Can we improve flexibility?
    - SGC's artifact is specific to x64
    - Can we be architecture-agnostic?
][
  // ── crackers: SAT picks gadget ids per slot; SMT checks one chain at a time ──
  #let crackers-fig = cetz.canvas(length: 1.05cm, {
    import cetz.draw: *
    let picks = ([$g_7$], [$g_2$], [$g_41$])
    let (bw, bh) = (1.0, 0.55)
    let xs = (2.6, 4.5, 6.4)
    let arrow = (stroke: diag.stroke, mark: diag.mark)
    let group(a, b, label) = {
      rect(a, b, stroke: diag.group, radius: 4pt)
      content(((a.at(0) + b.at(0)) / 2, b.at(1) - 0.3), text(
        size: diag.size,
        fill: diag.group-label,
        label,
      ))
    }
    let gadget(x, y, body) = {
      rect((x - bw / 2, y - bh / 2), (x + bw / 2, y + bh / 2), ..diag-rect)
      content((x, y), text(size: 14pt, body))
    }

    // Selection: one SAT problem assigns a gadget id to every slot.
    group((0, 4.2), (9, 6.4), [one SAT problem: pick a gadget per slot])
    for (i, x) in xs.enumerate() {
      gadget(x, 5.25, picks.at(i))
      content((x, 4.6), diag-label[slot #(i + 1)])
    }

    // Hand one candidate down to be modelled concretely.
    line((4.5, 4.2), (4.5, 3.1), ..arrow)
    content((4.35, 3.65), anchor: "east", diag-label[candidate])

    // Validation: one SMT problem for just this chain.
    group((0, 0.8), (9, 3.1), [one SMT problem per candidate])
    let y = 1.65
    circle((0.9, y), radius: 0.52, ..diag-node)
    content((0.9, y), text(size: diag.size, fill: diag.on-node)[pre])
    circle((8.1, y), radius: 0.52, ..diag-node)
    content((8.1, y), text(size: diag.size, fill: diag.on-node)[post])
    for (i, x) in xs.enumerate() { gadget(x, y, picks.at(i)) }
    let stops = (
      (1.42,) + xs.map(x => (x - bw / 2, x + bw / 2)).flatten() + (7.58,)
    )
    for i in range(0, stops.len(), step: 2) {
      line((stops.at(i), y), (stops.at(i + 1), y), ..arrow)
    }

    // Failure feeds back into selection; success ends the search.
    bezier((9, 1.95), (9, 5.3), (10.3, 1.95), (10.3, 5.3), ..arrow)
    content(
      (10.15, 3.65),
      anchor: "west",
      diag-label[UNSAT core\ #sym.arrow.r conflict clause],
    )
    line((4.5, 0.8), (4.5, 0.0), ..arrow)
    content((4.5, -0.3), diag-label[valid chain])
  })

  #align(center + horizon, stack(spacing: 1em, crackers-fig))
]

#slide(title: "Timeline")[
  #speaker-note(time: 0.25)[
    - Started December 2023, MVP by May 2024, submitted to USENIX Security in September.
    - Revisions over the winter, artifact evaluation in spring, published August 2025.
  ]
  #align(center + horizon, box(width: 75%, timeline(
    tl-point[Dec 2023][Began work],
    tl-point[May 2024][MVP completed],
    tl-point[Sep 2024][Submitted to USENIX Security],
    tl-range[Nov 2024][Jan 2025][Revisions],
    tl-range[Mar 2025][May 2025][Artifact evaluation],
    tl-point(key: true)[Aug 2025][Published at USENIX Security ’25],
  )))
]

#focus-slide[Describing Gadgets #speaker-note(time: 0.1)[
    - First, how `crackers` represents gadgets.
  ]]

#cols-slide(title: "How to describe Gadgets?", columns: (2fr, 1fr))[
  #speaker-note(time: 0.25)[
    - We use P-Code, the intermediate language of Ghidra.
    - It's a register-transfer language built for reverse engineering, and Ghidra ships SLEIGH specs for 30+ ISAs.
    - It fits: we have to disassemble and analyse gadgets anyway. One semantics means one tool covers every architecture.
  ]
  - Chose the #stress[P-Code] IL of Ghidra
    - RE-focused RTL-style IL
    - Support for #stress[30+ ISAs] bundled in Ghidra
  - A natural fit: we need to analyze and disassemble
    gadgets anyway
][
  #set align(center)
  #image("../figures/ghidra.svg")
]

#cols-slide(title: "P-Code in Brief", columns: (1.15fr, 1fr))[
  #speaker-note(time: 0.25)[
    - Spaces are flat byte-addressed state: `register`, `ram`, `unique` for temporaries, `const`.
    - A varnode is a fixed location: space, offset, size. Overlapping varnodes model aliasing such as `EAX` inside `RAX`.
    - Each op reads input varnodes and writes at most one output; `LOAD` and `STORE` handle pointers into `ram`.
    - Walk the listing for `pop rdi; ret`: load from `RSP`, bump `RSP`, copy to `RDI`; then load the return address and branch.
  ]
  - #stress[Spaces]: flat, byte-addressed state
    - `register`, `ram`, `unique` (temporaries), `const`
  - #stress[Varnodes]: a fixed location $(s, ell, n)$
    - `RAX` $= ($`register`$, 0, 8)$
    - Overlapping varnodes model aliasing (`EAX`, `AL`, …)
  - #stress[Operations]: #emph[read] input varnodes, compute, #emph[write] at most one output varnode
    - `LOAD`/`STORE` for pointer-indirect access to `ram`
][
  #set align(horizon)
  ```pcode
  # pop rdi
  $U55480:8 = LOAD ram(RSP)
  RSP = INT_ADD RSP, 0x8:8
  RDI = COPY $U55480:8
  # ret
  RIP = LOAD ram(RSP)
  RSP = INT_ADD RSP, 0x8:8
  RETURN ram(RIP)
  ```
  #align(center, diag-label[x64 P-Code for `pop rdi; ret` (`5f c3`)])
]

#cols-slide(title: "Finding Gadgets", columns: (1fr, 1.25fr))[
  #speaker-note(time: 0.25)[
    - We discover gadgets forward: decode from every byte offset, not the classic find-`ret`-and-look-back.
    - Lift each start to P-Code and read it as a straight line until the first branch or the length limit.
    - Walk the table: offsets 2 and 6 don't decode and are dropped. Everything here is a linear, single-block gadget. That limitation comes back later.
  ]
  - #stress[Forward] discovery: decode from #emph[every] byte offset
    - Not the classic "find `ret`s, look backward"
  - Lift each start to P-Code and read it in a #stress[straight line]
    - Stop at the first branch, or at the max length
  - Linear, single-block gadgets only
    - Undecodable starts are dropped
][
  // Same bytes as the discovery figure in the Gadgets slide (02-goals).
  #let bytes = ("48", "89", "c7", "5f", "c3", "0f", "1f", "41", "5e", "c3")
  #let decoded = (
    [`mov rdi, rax; pop rdi; ret`],
    [`mov edi, eax; pop rdi; ret`],
    none,
    [`pop rdi; ret`],
    [`ret`],
    [`nop [rcx+0x5e]; ret`],
    none,
    [`pop r14; ret`],
    [`pop rsi; ret`],
    [`ret`],
  )
  #let cell = 0.95
  #let strip = cetz.canvas(length: 1cm, {
    import cetz.draw: *
    for (i, b) in bytes.enumerate() {
      rect(
        (i * cell, 0),
        ((i + 1) * cell, cell),
        fill: if b == "c3" { diag.highlight } else { diag.fill },
        stroke: 0.5pt + ox.rule,
      )
      content(((i + 0.5) * cell, cell / 2), text(
        size: 12pt,
        font: mono-font,
        b,
      ))
      content(((i + 0.5) * cell, -0.35), diag-label(text(size: 10pt)[#i]))
      // Every offset is a start; each reads forward to the next branch.
      let x = (i + 0.5) * cell
      line(
        (x, cell + 0.8),
        (x, cell + 0.08),
        stroke: diag.stroke,
        mark: diag.mark,
      )
    }
  })
  #set text(size: 13pt)
  #align(center + horizon, stack(
    spacing: 1.5em,
    strip,
    table(
      columns: (auto, auto),
      stroke: none,
      inset: (x: .5em, y: .48em),
      align: (right, left),
      table.header(
        diag-label[start], diag-label[straight-line P-Code up to the branch]
      ),
      table.hline(stroke: 0.5pt + ox.rule),
      ..decoded
        .enumerate()
        .map(((i, g)) => (
          diag-label[#i],
          if g == none { text(fill: ox.danger)[invalid: dropped] } else { g },
        ))
        .flatten(),
    ),
  ))
]

#focus-slide[Synthesising Chains #speaker-note(time: 0.1)[
    - Now the synthesis itself.
  ]]

#cols-slide(title: "Specification Form", columns: (2fr, 1fr))[
  #speaker-note(time: 0.25)[
    - We need a spec language that maps easily onto our model of gadget effects.
    - Click: P-Code programs can be specifications. The spec is a reference program, written in the same language as the gadgets.
  ]
  - Need a specification language easily mappable to our
    model of gadget effects.
  #uncover("2-")[
    #grayed[P-Code programs can be specifications!]
  ]
][
  #set align(center)
  #uncover("2-")[
    #image("../figures/ghidra.svg")
  ]
]

#slide(title: "Modeling P-Code")[
  #speaker-note(time: 0.25)[
    - Gadgets and specs are both P-Code, so the solver has to reason about P-Code directly.
    - P-Code has no formal semantics, only documentation and the SLEIGH sources. Naus et al. later gave an operational semantics.
    - There was no SMT encoding we could adopt, so we built one.
  ]
  // ── The missing link: P-Code on one side, an SMT solver on the other ──
  #let gap-fig = cetz.canvas(length: 1.3cm, {
    import cetz.draw: *
    let (bw, bh) = (4.6, 1.6)
    let box-at(x, title, sub) = {
      rect((x - bw / 2, -bh / 2), (x + bw / 2, bh / 2), ..diag-rect)
      content((x, 0.22), text(size: 18pt, title))
      content((x, -0.35), diag-label(sub))
    }
    box-at(0, [P-Code], [gadgets & specifications])
    box-at(11, [SMT], [bit-vectors & arrays])
    line(
      (bw / 2 + 0.2, 0),
      (11 - bw / 2 - 0.2, 0),
      stroke: diag.group,
      mark: (end: ">", fill: diag.group-label, scale: 0.9),
    )
    content((5.5, 0.45), text(size: 26pt, fill: diag.group-label)[?])
  })

  #align(center, gap-fig)
  #v(1em)
  - Gadgets #emph[and] specifications are P-Code, so the solver must reason
    about P-Code directly
  - P-Code has no formal semantics #footnote[Though an operation semantics was defined by Naus et al. @naus2023pcode]: only documentation and the SLEIGH source
  - No existing SMT encoding we could adopt
]

#cols-slide(title: [P-Code SMT Encoding])[
  #speaker-note(time: 0.5)[
    - The encoding is over bit-vectors and arrays. Each space is a byte-addressed array.
    - Four layers: state; read a varnode out of a state; operate, a state-free meaning for each opcode; write a value back to a state.
    - Read, operate, write for each op gives a gadget's final state as a term over its initial state: panels (a) and (b).
    - Panel (c): `simulacrop` reuses only the operation layer, so both algorithms share one definition of each opcode.
    - It's mechanised from SLEIGH and released as the `jingle` library.
  ]
  - Defined and implemented a multi-layered mapping of P-Code into SMT
    (bit-vectors + arrays)
    - #stress[State]: whole VM state as byte-precise terms
    - #stress[Read]: varnode #sym.arrow bit-vector
    - #stress[Operate]: state-free semantics $[|"op"|]$ per opcode
    - #stress[Write]: new state, updated at one varnode
  - `Read`; `Operate`; `Write` per op gives a gadget's final state over its initial state
][
  #image(
    "../figures/pcode-smt-layers.pdf",
    height: 100%,
  )
]

#cols-slide(title: [Conflict-driven Synthesis], columns: (
  1fr,
  3fr,
))[
  #speaker-note(time: 0.75)[
    - The reference program is cut into steps; partitions are tried shortest first, and N steps means exactly N gadgets.
    - Each step gets a pool of candidate gadgets. The outer SAT problem picks one per step; the inner SMT problem checks the chain model.
    - On UNSAT, the core becomes a conflict clause. When no selection is left, move on to the next partition.
    - Anything the spec doesn't constrain is free for the solver. That's the key contrast with Paper 2.
  ]
  - Gadget Selection $->$ SAT
  - Candidate Chain $->$ SMT
    - UNSAT Core $->$ SAT assertion
][
  #image(
    "../figures/synthesis-loop.pdf",
    width: 100%,
  )
]

// ── Chain model: how a candidate is tied to the reference program ──────
// Colours follow the constraint families in figures/chain-model.pdf.
#let fam = (
  consistency: ox.oxceruleanblue,
  branch: ox.oxplum,
  semantics: ox.oxgreen,
  spec: ox.oxsienna,
)
#let famtag(c, body) = text(fill: c, weight: "medium", body)

#slide(title: [The chain model])[
  #speaker-note(time: 0.5)[
    - Gadget states on top, reference-program states below. Four families of constraint.
    - Consistency: each gadget's output state is the next one's input. Branch: each gadget's next PC is the next gadget's address.
    - Semantics: each step's outputs must agree with its gadget's outputs. Pre and post: the spec, on the first and last states.
    - Reference inputs are left free: only a step's outputs constrain its gadget.
  ]
  #align(center, box(
    clip: false,
    inset: (top: -2.2em, bottom: -.6em),
    image("../figures/chain-model.pdf", width: 74%),
  ))
  #set text(size: 15pt)
  #align(center, grid(
    columns: (auto, auto, auto, auto),
    column-gutter: (.6em, 2em, .6em),
    row-gutter: .6em,
    align: (right, left, right, left),
    famtag(fam.consistency)[consistency],
    [$Sigma^k_"out" ≐ Sigma^(k+1)_"in"$: run in sequence],
    famtag(fam.semantics)[semantics],
    [outputs of $s_k$: $Sigma^k_"out"$ agrees with $Theta^k_"out"$],

    famtag(fam.branch)[branch],
    [$"next"(g_k) = "addr"(g_(k+1))$],
    famtag(fam.spec)[pre / post],
    [the specification, on $Sigma^1_"in"$ and $Sigma_top$],
  ))
  #v(.2em)
  #align(
    center,
    diag-label[Reference inputs are free: only a step's #emph[outputs] constrain its gadget],
  )
]

// One step of the running example, and a gadget covering it.
#let stack-fig(cells) = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let (w, h) = (3.4, 0.9)
  for (i, (off, val, c, why)) in cells.enumerate() {
    let y = -i * h
    rect((0, y), (w, y + h), fill: c.lighten(85%), stroke: 0.6pt + c)
    content((w / 2, y + h / 2), text(size: 15pt, font: mono-font, val))
    content((-0.2, y + h / 2), anchor: "east", text(
      size: 13pt,
      font: mono-font,
      fill: diag.label,
      off,
    ))
    content((w + 0.2, y + h / 2), anchor: "west", text(
      size: 13pt,
      fill: c,
      why,
    ))
  }
})

#cols-slide(title: [Chain model: a satisfiable candidate], columns: (
  1.15fr,
  1fr,
))[
  #speaker-note(time: 0.25)[
    - A step that sets `RAX` = 0x3b and `RSI` = 0, against the gadget `pop rax; pop rsi; ret`.
    - The gadget reads all three values from memory at `rsp`, so the solver just picks those bytes.
    - SAT, and the model's initial memory is the chain's payload.
  ]
  #set text(size: 18pt)
  #set align(horizon)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 1em,
    [#stress[Step $s_1$] #muted[(reference)] \
      #scale(125%, reflow: true, origin: left, diag-gadget(
        [`RAX = COPY 0x3b:8`],
        [`RSI = COPY 0x0:8`],
      ))],
    [#stress[Gadget $g_1$] #muted[(candidate)] \
      #scale(125%, reflow: true, origin: left, diag-gadget(
        [`pop rax`],
        [`pop rsi`],
        [`ret`],
      ))],
  )
  #v(.4em)
  - Both P-Code ops in one step: outputs `RAX`, `RSI`
  - #famtag(fam.semantics)[semantics]:
    $Sigma^1_"out" [mono("rax")] = Theta^1_"out" [mono("rax")] = mono("0x3b")$ \
    #h(5.5em) $Sigma^1_"out" [mono("rsi")] = Theta^1_"out" [mono("rsi")] = 0$
  - #famtag(fam.branch)[branch]: $"next"(g_1) = "addr"(g_2)$
  - $g_1$ reads all three from memory at `rsp`, so the solver picks the bytes
][
  #align(center + horizon, stack(
    spacing: 1em,
    stack-fig((
      ([rsp], [0x3b], fam.semantics, [`rax`]),
      ([rsp+8], [0x0], fam.semantics, [`rsi`]),
      ([rsp+16], [addr($g_2$)], fam.branch, [next]),
    )),
    diag-label[#text(fill: ox.success)[SAT]: the model's initial memory\ #emph[is] the chain's payload],
  ))
]

#cols-slide(title: [Chain model: a conflict], columns: (1.15fr, 1fr))[
  #speaker-note(time: 0.5)[
    - Same step, different gadget: `pop rax; mov rsi, rdi; ret`.
    - Say the precondition fixes `rdi` = 0x1000. The step needs `rsi` = 0, the gadget copies `rdi` into it: no choice of bytes helps.
    - The UNSAT core names only the precondition and this pairing, so the conflict clause says never use this gadget for this step, and SAT never proposes it again.
  ]
  #set text(size: 18pt)
  #set align(horizon)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 1em,
    [#stress[Step $s_1$] #muted[(reference)] \
      #scale(125%, reflow: true, origin: left, diag-gadget(
        [`RAX = COPY 0x3b:8`],
        [`RSI = COPY 0x0:8`],
      ))],
    [#stress[Gadget $g'_1$] #muted[(candidate)] \
      #scale(125%, reflow: true, origin: left, diag-gadget(
        [`pop rax`],
        ([`mov rsi, rdi`], diag.highlight),
        [`ret`],
      ))],
  )
  #v(.4em)
  - #famtag(fam.spec)[pre]: $Sigma^1_"in" [mono("rdi")] = mono("0x1000")$ #muted[(for example)]
  - #famtag(fam.semantics)[semantics]:
    $Sigma^1_"out" [mono("rsi")] = Sigma^1_"in" [mono("rdi")] = 0$
  - Contradiction: no choice of bytes helps
][
  #set text(size: 16pt)
  #align(center + horizon, stack(
    spacing: 1em,
    table(
      columns: (auto, auto),
      stroke: none,
      align: (left, center),
      inset: (x: .6em, y: .35em),
      table.header(diag-label[tracked assertion], diag-label[in core]),
      table.hline(stroke: 0.5pt + ox.rule),
      famtag(fam.spec)[pre], text(fill: ox.danger)[#sym.checkmark],
      famtag(fam.semantics)[semantics $(s_1, g'_1)$],
      text(fill: ox.danger)[#sym.checkmark],
      famtag(fam.branch)[branch $(g'_1)$], muted[--],
      famtag(fam.consistency)[consistency], muted[--],
    ),
    sym.arrow.b,
    grayed(text-size: 18pt)[conflict clause: $not (s_1 and g'_1)$],
    diag-label[UNSAT core names only the decisions it mentions;\ SAT never proposes $g'_1$ for $s_1$ again],
  ))
]

#focus-slide[Evaluation #speaker-note(time: 0.1)[
    - How we evaluated `crackers`.
  ]]

#slide(title: "Why a new benchmark?")[
  #speaker-note(time: 0.25)[
    - We needed to compare against other tools, but earlier work tested on small fixed sets of binaries.
    - Our first draft reproduced SGC's evaluation on 5 common binaries; the USENIX reviewers asked for something broader.
    - There was no large benchmark for CR synthesis.
  ]
  - Needed a way to evaluate our method against others
  - Previous academic efforts tested against small fixed sets of binaries
  - Initial draft of paper reproduced SGC's evaluation against 5 common binaries
  - USENIX reviewers wanted a broader evaluation
  #grayed[No existing large CR synthesis benchmark]
]

#slide(title: "A large CR synthesis benchmark")[
  #speaker-note(time: 0.25)[
    - About 1000 x64 binaries from the ALLSTAR dataset.
    - One fixed spec that every tool can express: call `0xfacefeed(0xdeadbeef, 0x40, 0x7b)`. 30-minute timeout.
    - It measures ideal synthesis ability, with no realistic exploit constraints.
  ]
  - $~1000$ x64 binaries from the ALLSTAR @allstar2019 dataset
  - Synthesized a fixed specification expressable by all evaluated tools
    - ```c
      0xfacefeed(0xdeadbeef, 0x40, 0x7b)
      ```
  - Intended as a measurement of ideal synthesis ability of each algorithm divorced from realistic constraints
]

#cols-slide(
  title: [Results (USENIX Security '25)],
  footer: [Main eval is `crackers` VS `SGC`; other tools evaluated for context],
)[
  #speaker-note(time: 0.75)[
    - Success rates from the paper: `crackers` 92%, SGC 53%, exrop 35%, angrop 25%.
    - Median time per kB: `crackers` 0.11 s against SGC's 9.7 s. exrop is as fast or faster on small files, which points to a startup cost.
    - The main comparison is against SGC; the others are context.
    - Caveat: `crackers` treats all memory as accessible unless constrained, which flatters its success rate against angrop.
  ]
  #image(
    "../figures/crackers-all-tool.pdf",
  )
]

#cols-slide(title: [What is new in crackers?], columns: (2fr, 1fr))[
  #speaker-note(time: 0.25)[
    - Three contributions: the P-Code SMT encoding, conflict-driven synthesis, and the benchmark.
    - Built on known techniques: Ghidra's P-Code and SAT/SMT with UNSAT cores.
  ]
  #set text(size: 18pt)
  #table(
    columns: (auto, auto),
    stroke: none,
    inset: (x: .5em, y: .45em),
    table.header(stress[Contribution], stress[Addresses]),
    table.hline(stroke: 0.6pt + ox.rule),
    [A #stress[P-Code SMT encoding]],
    [No existing encoding; allows `crackers` to target
      multiple architectures],
    [#stress[Conflict-driven synthesis]: SAT selects, SMT checks, UNSAT cores prune],
    [SGC's single formula scales poorly],
    [A #stress[large CR benchmark] (\~1000 binaries)],
    [Prior evaluations on small fixed sets],
  )
][
  #grayed(text-size: 16pt)[
    #align(left)[
      Built on known techniques:
      - Ghidra's P-Code IL
      - SAT/SMT with UNSAT cores
    ]
  ]
]

#slide(title: "Limitations")[
  #speaker-note(time: 0.25)[
    - The evaluation ignores real-world constraints, which makes a fair comparison hard with tools that enforce them, like angrop and exrop.
    - It doesn't admit complex gadgets or complex specs, the reference program fixes the order of operations, and it still needs downsampling.
    - Under Paper 2's stricter benchmark, only 141 of the 347 chains `crackers` generated on x64 facefeed verified. That's the bridge to Paper 2.
  ]
  - Evaluation setup does not hold to real-world constraints!
    - Difficult to fairly evaluate against tools that by construction uphold these constraints (e.g. `angrop` and `exrop`)
  - `crackers` improves performance over SMT-based before/after synthesis, but has several issues
    - Does not admit more complex gadgets
    - Does not admit more complex specifications
    - Imposes arbitrary order on chain operations
    - Allows larger gadget library, but still requires downsampling
]
