#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox
#import "@preview/cetz:0.3.4" as cetz

#title-slide[`crackers`: Conflict-driven Synthesis #speaker-note(time: 0.1)[
    "Paper 1 is `crackers`, which does conflict-driven synthesis."
  ]]

#cols-slide(title: "Approach")[
  #speaker-note(time: 0.4)[
    "When I started this work, SGC was the state of the art, and its main problem was scale."

    "It builds one SSA formula over every gadget in every chain slot. With N gadgets and L slots, that's N^L candidate chains in a single query."

    "To make this work, it has to downsample the gadget library aggressively."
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
  #speaker-note(time: 0.2)[
    "So I asked two questions. First, scale: reasoning about one concrete chain is cheap. Can we separate picking gadgets from modelling the chain byte-precisely?"

    "That's this figure. One SAT problem picks a gadget for each slot, and each candidate gets its own small SMT problem."

    "If the SMT check fails, its UNSAT core becomes a conflict clause that goes back into the SAT problem. If it passes, we have a chain."

    "Second, flexibility: SGC's artifact only supports x64. Can we be architecture-agnostic?"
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
  #speaker-note(time: 0.2)[
    "I started working on this in December 2023, had an MVP by May 2024, worked on the paper throughout the summer and submitted to USENIX Security that September."

    "I got a "major revision" decision and so worked on revising over the winter, artifact evaluation in the spring, and it was published in August 2025."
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
    "First: how does `crackers` represent gadgets?"
  ]]

#cols-slide(title: "How to describe Gadgets?", columns: (2fr, 1fr))[
  #speaker-note(time: 0.2)[
    "We use P-Code, the intermediate language from Ghidra."

    "chose due to its popularity and open-source nature. ALso has specs for 30 architectures: bringing multi-arch 'for free'"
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
  #speaker-note(time: 0.2)[
    "A quick tour of P-Code. State lives in spaces, which are flat and byte-addressed: `register`, `ram`, `unique` for temporaries, and `const`."

    "A varnode is a fixed location: a space, an offset and a size. Overlapping varnodes model aliasing, like `EAX` sitting inside `RAX`."

    "Each op reads some input varnodes and writes at most one output. `LOAD` and `STORE` handle pointers into `ram`."

    "Here's `pop rdi; ret`: load from `RSP`, bump `RSP`, copy into `RDI`; then load the return address and branch to it."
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
  #speaker-note(time: 0.2)[
    "We find gadgets going forwards: decode from every byte offset, rather than the classic find-a-`ret`-and-look-back."

    "This approach has gotten more popular as people have moved away from just-ret style ROP"
    "Each start gets lifted to P-Code and read as a straight line until the first branch, or until we hit the length limit."

    "If we run into a conditional branch, we would drop it as invalid; a limitation that will return later"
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
    "Now, the synthesis itself."
  ]]

#cols-slide(title: "Specification Form", columns: (1fr, 1.1fr))[
  #speaker-note(time: 0.2)[
    "To synthesize, we need a specification!"

    "What specification language should we use; it must be easy to reason about specs and gadgets together"

    - Click.

    "The natural choice is P-Code! We accept specs as straight-line P-Code programs, the same shape as gadgets."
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
    #set text(size: 0.85em)
    ```pcode
    # execve("/bin/sh", 0, 0)
    STORE ram(0x601000:8), 0x68732f6e69622f:8
    RAX = COPY 0x3b:8
    RDI = COPY 0x601000:8
    RSI = COPY 0x0:8
    RDX = COPY 0x0:8
    CALLOTHER "syscall"
    ```
  ]
]

#slide(title: "Modeling P-Code")[
  #speaker-note(time: 0.2)[
    "Since gadgets and specs are both P-Code, we must reason about P-Code directly."

    "But P-Code has no formal semantics, just documentation and the SLEIGH sources. Naus et al. later gave it an operational semantics."

    "There was no SMT encoding we could adopt, so we built one."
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
  - Gadgets #emph[and] specifications are P-Code, so we must reason
    about P-Code directly
  - P-Code has no formal semantics #footnote[Though an operation semantics was defined by Naus et al. @naus2023pcode]: only documentation and the SLEIGH source
  - No existing SMT encoding we could adopt
]

#cols-slide(title: [P-Code SMT Encoding: State], columns: (1fr, 1fr))[
  #speaker-note(time: 0.2)[
    "The encoding is over bit-vectors and arrays. Each space becomes an SMT array from addresses to bytes, and the state is just the tuple of those arrays."

    "An array is a lookup table: `select` reads one entry, and `store` gives a new array that differs in exactly one place."

    "To read a varnode, we `select` each of its bytes and concatenate them in the space's byte order. So `RAX` is bytes zero through seven of the register array."

    "Because every varnode is built from the same bytes, aliasing comes for free: write `RAX`, then read `EAX`, and you get the low four bytes."
  ]
  - #stress[State]: one SMT array per space
    - $A_s : "BV"_(64) -> "BV"_8$, byte-addressed
    - $Sigma = (A_"register", A_"ram", A_"unique", ...)$
  - #stress[Read]: `select` each byte, concatenate
    - #text(
        size: 0.85em,
      )[$"RAX" = "sel"(A_r, 7) plus.double dots.c plus.double "sel"(A_r, 0)$]
    - `const` varnodes are literals
  - Overlapping varnodes alias for free
][
  #set align(horizon + center)
  #image("../figures/array-sort.pdf", width: 110%)
]

#cols-slide(title: [P-Code SMT Encoding: Operations])[
  #speaker-note(time: 0.4)[
    "With state and read in place, the other two layers: operating, which gives each opcode a state-free meaning; and writing a value back to a state."

    "Doing read, operate, write for each op gives a gadget's final state as a term over its initial state. That's panels (a) and (b)."

    "Panel (c) is a preview: `simulacrop` reuses just the operation layer, so both algorithms share one definition of each opcode."

    "It's all mechanised from SLEIGH, and released as the `jingle` library."
  ]
  - Defined and implemented a multi-layered mapping of P-Code into SMT
    (bit-vectors + arrays)
    - #stress[Read]: varnode #sym.arrow bit-vector (previous slide)
    - #stress[Operate]: state-free semantics $[|"op"|]$ per opcode
    - #stress[Write]: new state, updated at one varnode
  - `Read`; `Operate`; `Write` per op gives a gadget's final state over its initial state
][
  #image(
    "../figures/pcode-smt-layers.pdf",
  )
]

#slide(title: [Step Partitions])[
  #speaker-note(time: 0.5)[
    "Before any solving, the reference program gets cut into steps. A step is a contiguous run of P-Code ops, and each step has to be covered by exactly one gadget, so N steps means an N-gadget chain."

    "Here's our execve spec. The first thing we try is the whole program as one step: a single gadget that does all of it."

    - Click.

    "Then every way to cut it in two: the STORE on its own, then the first two ops, and so on."

    - Click.

    "Six ops gives thirty-two partitions. We try them shortest first, all the way down to one op per step."

    "Fewer steps means a shorter chain, but each gadget has to do more. More steps make each step easier to match."
  ]

  // The spec from "Specification Form", cut into steps. Each column to the
  // right is one partition, each box one step (covered by one gadget), and the
  // columns run left to right in search order.
  #let ops = (
    "STORE ram(0x601000:8), 0x68732f6e69622f:8",
    "RAX = COPY 0x3b:8",
    "RDI = COPY 0x601000:8",
    "RSI = COPY 0x0:8",
    "RDX = COPY 0x0:8",
    "CALLOTHER \"syscall\"",
  )
  #let total = calc.pow(2, ops.len() - 1)
  // (position in search order, step lengths, subslide it appears on);
  // `none` lengths draw the ellipsis for the partitions skipped.
  #let shown = (
    (1, (6,), 1),
    (2, (1, 5), 2),
    (3, (2, 4), 2),
    (none, none, 3),
    (total, (1,) * 6, 3),
  )
  #let row-h = 30pt
  #let col-w = 64pt

  #let step-box(k) = box(
    width: 100%,
    height: 100%,
    fill: ox.paper1.lighten(85%),
    stroke: 0.8pt + ox.paper1,
    radius: 3pt,
    align(center + horizon, text(size: 15pt, fill: ox.paper1)[$s_#k$]),
  )
  #let header(n, lens) = align(center + bottom, {
    text(size: 15pt, weight: "semibold", fill: ox.primary)[\##n]
    linebreak()
    let k = lens.len()
    muted(text(size: 12pt)[#k #if k == 1 [step] else [steps]])
  })

  #let cells = ()
  // Row 0: search order across the partition columns.
  #(cells.push(grid.cell(colspan: 2)[]))
  #(
    cells.push(grid.cell(colspan: shown.len(), inset: (bottom: 6pt), uncover(
      "2-",
      grid(
        columns: (auto, 1fr, auto),
        column-gutter: .4em,
        align: horizon,
        muted(text(size: 12pt)[search order, shortest first]),
        line(length: 100%, stroke: 0.8pt + ox.muted),
        text(size: 10pt, fill: ox.muted)[▶],
      ),
    )))
  )
  // Row 1: partition headers.
  #(
    cells.push(grid.cell(inset: (bottom: 4pt), align(
      left + bottom,
      muted(text(size: 12pt)[reference spec]),
    )))
  )
  #(cells.push([]))
  #for (n, lens, on) in shown {
    cells.push(if lens == none [] else {
      uncover(str(on) + "-", header(n, lens))
    })
  }
  // Rows 2..: one per op; steps span the ops they cover.
  #for (i, op) in ops.enumerate() {
    cells.push(grid.cell(
      fill: ox.surface,
      stroke: if i > 0 { (top: 1.5pt + white) },
      inset: (x: .7em),
      align: left + horizon,
      raw(op, lang: "pcode"),
    ))
    cells.push([])
    for (n, lens, on) in shown {
      if lens == none {
        if i == 0 {
          cells.push(grid.cell(rowspan: ops.len(), uncover(
            str(on) + "-",
            align(center + horizon, text(size: 20pt, fill: ox.muted)[$dots.c$]),
          )))
        }
        continue
      }
      let starts = range(lens.len()).map(j => lens.slice(0, j).sum(default: 0))
      let j = starts.position(s => s == i)
      if j != none {
        cells.push(grid.cell(
          rowspan: lens.at(j),
          inset: (x: 3pt, y: 2.5pt),
          uncover(str(on) + "-", step-box(j + 1)),
        ))
      }
    }
  }

  #v(1fr)
  #align(center, text(size: 15pt, grid(
    columns: (auto, 14pt)
      + shown.map(((n, lens, on)) => if lens == none {
        30pt
      } else { col-w }),
    rows: (auto, auto) + (row-h,) * ops.len(),
    ..cells,
  )))
  #v(1fr)
  #set text(size: 17pt)
  - #stress[Step]: contiguous run of reference ops, covered by #emph[one] gadget
  - $n$ ops $->$ $2^(n-1)$ partitions, tried #stress[shortest first]
]

#cols-slide(title: [Conflict-driven Synthesis], columns: (
  1.2fr,
  1.6fr,
))[
  #speaker-note(time: 0.6)[
    "Here's the synthesis loop, run once per step partition."

    "Each step gets a pool of candidate gadgets. The outer SAT problem picks one gadget per step, and the inner SMT problem checks the chain model."

    "If that's UNSAT, the core becomes a conflict clause. When there are no selections left, we move on to the next partition."

    "Anything the spec doesn't constrain is left free for the solver. That's the key contrast with Paper 2."
  ]
  - For each step partition:
    - Each step $s_k$ gets a candidate gadget pool
    - #stress[SAT]: pick one gadget per step
    - #stress[SMT]: check the chain model
    - UNSAT core $->$ conflict clause
  - Out of selections $->$ next partition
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
  #speaker-note(time: 0.4)[
    "This is the chain model I just mentioned. It relates the SMT-expressed semantics of a candidate chain with the specification, and any extra user-provided constraints."

    "It builds several types of assertions:"

    "Consistency: each gadget's output state is the next one's input. Branch: each gadget's next PC is the next gadget's address."

    "Semantics: each step's outputs have to agree with its gadget's outputs. And pre and post: the spec, on the first and last states."

    "Note that the reference inputs are left free: only a step's outputs constrain its gadget."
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
  #speaker-note(time: 0.2)[
    "Here we can see how those constraints on the chain model allow the SMT solver to derive the chain's initial memory assignment"

    "A concrete example. We have a step that sets `RAX` to 0x3b and `RSI` to 0, and we're trying the gadget `pop rax; pop rsi; ret`."

    "The gadget reads all three values from memory at `rsp`, so the solver just has to pick those bytes."

    "That's SAT, and the model's initial memory is the chain's payload."
  ]
  #set text(size: 18pt)
  #set align(horizon)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 1em,
    [#stress[Step $s_1$] #muted[(reference)] \
      #scale(125%, reflow: true, origin: left, diag-gadget(
        [```pcode RAX = COPY 0x3b:8```],
        [```pcode RSI = COPY 0x0:8```],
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
  #speaker-note(time: 0.4)[
    "And here we can see how these assertions can help the algorithm rule out problematic assignments"
    "Same step, different gadget: `pop rax; mov rsi, rdi; ret`."

    "Say the precondition fixes `rdi` to 0x1000. The step needs `rsi` to be 0, but the gadget copies `rdi` into it, so no choice of bytes will help."

    "The UNSAT core names only the precondition and this pairing. So the conflict clause just says: never use this gadget for this step, and SAT never proposes it again."
  ]
  #set text(size: 18pt)
  #set align(horizon)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 1em,
    [#stress[Step $s_1$] #muted[(reference)] \
      #scale(125%, reflow: true, origin: left, diag-gadget(
        [```pcode RAX = COPY 0x3b:8```],
        [```pcode RSI = COPY 0x0:8```],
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

#cols-slide(title: [User-Configurable Constraints], columns: (1fr, 1.55fr))[
  #speaker-note(time: 0.4)[
    "So the model's initial memory is the payload. But where is that memory?"

    "`crackers` imposes no layout of its own. There's no stack discipline: memory is just free bytes, and the solver puts the chain wherever the gadgets happen to read it."

    "So the layout comes from the user, as constraints. Preconditions tie the initial registers to bytes of an input buffer, and read ranges say gadgets may only read RAM from inside that buffer."

    "Here's the dnsmasq case study from the paper, CVE-2017-14493 on aarch64: a stack overflow from a DHCP6 option. From the crash, `pc` is the eight bytes at offset 0x32 of the option buffer, which also sit at `sp` minus 0x168. Every other register is pinned to its crash-dump value."

    "We synthesise `mov w0, #1; b exit`, read the buffer back out of the model, send it, and `dnsmasq` exits with code 1."

    "That flexibility is the upside. The downside is that nothing structures the chain unless you say so, which comes back when we get to Ropbot's patches."
  ]
  #set text(size: 17pt)
  - No built-in layout: initial RAM is #stress[free bytes]
  - Layout is a #stress[user constraint]
    - #famtag(fam.spec)[pre]: registers #sym.arrow input bytes
    - #stress[Read ranges]: RAM reads stay in the buffer
  - Lets us model #stress[one-off] exploit setups
  #v(.4em)
  #set text(size: 15pt)
  #muted[CVE-2017-14493 (`dnsmasq`, aarch64)] \
  #muted[Reference: `mov w0, #1; b exit`]
][
  // ── dnsmasq: the DHCP6 option is memcpy'd onto the stack; the chain is
  //    constrained to read only from that copy, and the initial pc is the
  //    copied bytes at option offset 0x32 (= sp - 0x168). Paper §Real-World Usage.
  #let buf-fig = cetz.canvas(length: 1.2cm, {
    import cetz.draw: *
    let (w, h) = (2.9, 0.82)
    let (px, sx) = (0, 6.2) // packet column, stack column
    let free = (fill: diag.fill, stroke: diag.stroke)
    let pcc = (fill: fam.spec.lighten(85%), stroke: 0.8pt + fam.spec)
    let cell(x, i, body, style) = {
      rect((x, -i * h), (x + w, -(i + 1) * h), ..style)
      content((x + w / 2, -(i + .5) * h), text(size: 14pt, body))
    }
    let side(x, i, body, anchor) = content(
      (x, -(i + .5) * h),
      anchor: anchor,
      text(size: 12pt, font: mono-font, fill: diag.label, body),
    )

    // Column titles.
    content((px + w / 2, 1.05), text(
      size: 15pt,
      weight: "medium",
    )[DHCP6 packet])
    content((px + w / 2, .5), diag-label[`CLIENT_LINKLAYER_ADDR`])
    content((sx + w / 2, 1.05), text(size: 15pt, weight: "medium")[Stack (RAM)])
    content((sx + w / 2, .5), diag-label[fixed-size buffer])

    // Packet: attacker-controlled length, then the option payload.
    cell(px, 0, text(fill: ox.danger)[length], free)
    cell(px, 1, [#sym.dots], free)
    cell(px, 2, [`pc` bytes], pcc)
    cell(px, 3, [#sym.dots], free)
    side(px - .15, 1, [+0x00], "east")
    side(px - .15, 2, [+0x32], "east")
    side(px - .15, 3, [+0x3a], "east")

    // Stack: the copied option, then whatever it overflows into.
    cell(sx, 1, [#sym.dots], free)
    cell(sx, 2, [addr($g_1$)], pcc)
    cell(sx, 3, [#sym.dots], free)
    cell(sx, 4, text(fill: diag.label)[overflow #sym.arrow.b], (
      fill: none,
      stroke: (paint: diag.label, thickness: .6pt, dash: "dashed"),
    ))
    side(sx + w + .15, 2, [sp − 0x168], "west")

    // memcpy: each option byte lands on the stack.
    for i in (1, 2, 3) {
      line(
        (px + w + .1, -(i + .5) * h),
        (sx - .1, -(i + .5) * h),
        stroke: if i == 2 { 0.9pt + fam.spec } else { diag.wire },
        mark: diag.mark,
      )
    }
    content(((px + w + sx) / 2, -1.2 * h), diag-label[`memcpy`])

    // Read range: gadgets may read RAM only within the copied option.
    let rx = sx + w + 2.45
    line(
      (rx - .12, -h),
      (rx, -h),
      (rx, -4 * h),
      (rx - .12, -4 * h),
      stroke: diag.group,
    )
    content((rx + .15, -2.5 * h), anchor: "west", text(
      size: 13pt,
      fill: diag.group-label,
    )[read\ range])

    // Initial registers.
    let ry = -6.2 * h
    rect((px - 1.1, ry + .45), (rx + 1.1, ry - 1.0), ..diag-rect)
    content((px - .85, ry + .1), anchor: "west", text(size: 14pt)[
      #famtag(fam.spec)[pre] #std.h(.3em)
      `pc` $=$ buf[0x32..0x3a] $=$ mem[`sp` $-$ 0x168]
    ])
    content((px - .85, ry - .55), anchor: "west", text(size: 14pt)[
      #famtag(fam.spec)[pre] #std.h(.3em) every other register $=$ its crash-dump value
    ])
  })

  #align(center + horizon, stack(
    spacing: .9em,
    buf-fig,
    diag-label[Packet bytes read back from the model's RAM; `dnsmasq` exits with code 1],
  ))
]

#focus-slide[Evaluation #speaker-note(time: 0.1)[
    "So how did we evaluate `crackers`?"
  ]]

#slide(title: "Why a new benchmark?")[
  #speaker-note(time: 0.2)[
    "We needed to compare against other tools, but earlier work had evaluated on small, fixed sets of binaries."

    "Our first draft reproduced SGC's evaluation on 5 common binaries, and the USENIX reviewers asked for something broader."

    "There wasn't a large benchmark for CR synthesis, so we made one."
  ]
  - Needed a way to evaluate our method against others
  - Previous academic efforts tested against small fixed sets of binaries
  - Initial draft of paper reproduced SGC's evaluation against 5 common binaries
  - USENIX reviewers wanted a broader evaluation
  #grayed[No existing large CR synthesis benchmark]
]

#slide(title: "A large CR synthesis benchmark")[
  #speaker-note(time: 0.2)[
    "Taking the reviewers' direction, we made a larger dataset of x64 samples"

    "A little over 1000 x64 binaries from the ALLSTAR dataset."

    "Every tool gets the same spec, one they can all express: call `0xfacefeed(0xdeadbeef, 0x40, 0x7b)`, with a 30-minute timeout."

    "This measures idealised synthesis ability: there are no realistic exploit constraints here."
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
  #speaker-note(time: 0.6)[
    "Here are the results from the paper. `crackers` succeeded 92% of the time, against 53% for SGC, 35% for exrop and 25% for angrop."

    "Median time per kB was 0.11 seconds for `crackers`, against 9.7 for SGC. exrop is as fast or faster on small files, which points to a startup cost."

    "The main comparison here is SGC; the others are for context."

    "One caveat: `crackers` treats all memory as accessible unless it's constrained, which flatters its success rate against angrop."
  ]
  #image(
    "../figures/crackers-all-tool.pdf",
  )
]

#cols-slide(title: [What is new in crackers?], columns: (2fr, 1fr))[
  #speaker-note(time: 0.2)[
    "So what's new in `crackers`? Three things: the P-Code SMT encoding, conflict-driven synthesis, and the benchmark."

    "It builds on known techniques: Ghidra's P-Code, and SAT/SMT with UNSAT cores."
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
  #speaker-note(time: 0.2)[
    "It does have limitations. The evaluation ignores real-world constraints, which makes it hard to compare fairly against tools that enforce them, like angrop and exrop."

    "It can't use complex gadgets or express complex specs, the reference program fixes the order of operations, and it still needs downsampling."

    "And under Paper 2's stricter benchmark, only 141 of the 347 chains `crackers` generated on x64 facefeed actually verified. That's what led to Paper 2."
  ]
  - Evaluation setup does not hold to real-world constraints!
    - Difficult to fairly evaluate against tools that by construction uphold these constraints (e.g. `angrop` and `exrop`)
  - `crackers` improves performance over SMT-based before/after synthesis, but has several issues
    - Does not admit more complex gadgets
    - Does not admit more complex specifications
    - Imposes arbitrary order on chain operations
    - Allows larger gadget library, but still requires downsampling
]
