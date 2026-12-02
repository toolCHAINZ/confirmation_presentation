#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox
#import "@preview/cetz:0.3.4" as cetz

#title-slide[`crackers`: Conflict-driven Synthesis #speaker-note(time: 0.1)[
    "Paper 1 is `crackers`, which does conflict-driven synthesis. I started it soon after arriving; it was submitted to USENIX Security about 9 months later and published in August 2025."
  ]]

#cols-slide(title: "Approach")[
  #speaker-note(time: 0.42)[
    "When I started this work, SGC was the state of the art, and its main problem was scale."

    "It builds one SMT formula over every gadget in every chain slot. With N gadgets and L slots, the formula grows with N times L: every gadget, copied into every slot. That's a lot for an SMT solver to handle."

    "So SGC had to downsample its gadget library aggressively, and limit its chain length, to keep the SMT problem tractable."
  ]
  - State of the art: SGC
  - One SMT formula over #stress[all] possible chains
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
    )[one SMT formula])
  })

  #align(center + horizon, stack(spacing: 1em, sgc-fig, diag-label[
    $N$ gadgets #sym.times $L$ slots
    $=>$ formula size $prop N dot L$
  ]))
]

#cols-slide(title: "Approach")[
  #speaker-note(time: 0.21)[
    "So how can we improve on this? Two ways."

    "First, we separate the problem of gadget selection from the problem of chain semantics."

    "Second, we improve our sampling of gadgets, so that each one is capable of contributing to the goal."
  ]
  - Separate gadget #stress[selection] from chain #stress[modeling]
  - Sample gadgets better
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

#focus-slide[Gadgets #speaker-note(time: 0.1)[
    "How does `crackers` represent gadgets?"
  ]]

#cols-slide(title: "How to describe Gadgets?", columns: (2fr, 1fr))[
  #speaker-note(time: 0.21)[
    "We use P-Code, the intermediate language from Ghidra."

    "P-Code is a natural fit: it's emitted by a disassembler, which we need anyway to find gadgets, and it has built-in multi-architecture support."

    - Say: Ghidra = "GEE-druh" (hard G).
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
  #speaker-note(time: 0.21)[
    "Now a quick overview of P-Code.
    P-Code state is a collection of spaces, which are basically arrays.
    Common spaces include `register`, `ram`, `unique` for temporaries, and `const`."

    "P-Code addresses state through varnodes. These represent fixed locations in the state.
    For example, RAX is the 8 bytes at offset 0 in the register space. This also naturally expresses register overlaps."

    "P-Code operations mutate state. They take inputs through varnodes, perform some operation on them,
    and write the result out through a varnode."

    "There's also a load/store pair of operations for indirect copies."
  ]
  - #stress[Spaces]: flat, word-addressed state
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
  #speaker-note(time: 0.21)[
    "How do we find gadgets? We point SLEIGH, Ghidra's P-Code translator, at an address and say 'go'."

    "We keep accepting P-Code until we hit a controllable branch (that's a gadget), or hit the max length (not a gadget), or hit a direct or conditional branch (also not a gadget)."

    "That last rule, no direct or conditional branches, limits us to single-basic-block gadgets, but it's fast and easy to implement."

    - Say: SLEIGH = "slay".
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
    "Now, the synthesis itself. From here on I'll follow one chain all the way through."
  ]]

// ── Running example: Part 1's execve shell ──────────────────────────────
// The x64 reference program of the thesis (lst:crk-execve-ref), lifted to
// P-Code, with the specification constraints of lst:crk-state-constraints.
// Every slide from here to the end of the walkthrough uses these ops, this partition and
// these gadgets.
#let ex-ops = (
  "RAX = COPY 0x3b:8",
  "RSI = COPY 0x0:8",
  "RDX = COPY 0x0:8",
  "RDI = COPY RBX",
  "CALLOTHER \"syscall\"",
)
#let ex-rsp = "0x7fffffffe3b8"
// The partition the walkthrough follows, and a gadget for each of its steps.
#let ex-partition = (2, 2, 1)
#let ex-gadgets = (
  ([`pop rax`], [`pop rsi`], [`ret`]),
  ([`pop rdx`], [`pop rdi`], [`ret`]),
  ([`syscall`],),
)

// Constraint families of the chain model; the same colours throughout.
#let fam = (
  memory: ox.oxceruleanblue,
  branch: ox.oxplum,
  semantics: ox.oxgreen,
  spec: ox.oxsienna,
  untracked: ox.oxumber,
)
#let famtag(c, body) = text(fill: c, weight: "medium", body)

// A row of assertions, each a coloured title over its formula, revealed from
// its subslide on: (subslide, colour, title, formula).
// A machine state in the chain-model figures: a spec state (Θ) on top, a chain
// state (Σ) below. Call inside a cetz canvas.
#let model-state(x, y, name, body, spec: false, w: 3.4, h: 1.5) = {
  import cetz.draw: *
  rect(
    (x - w / 2, y - h / 2),
    (x + w / 2, y + h / 2),
    ..if spec {
      (fill: ox.paper1.lighten(88%), stroke: 0.8pt + ox.paper1, radius: 3pt)
    } else { diag-rect },
  )
  content((x, y), align(center, stack(
    spacing: .4em,
    text(size: 15pt, name),
    text(size: 12pt, body),
  )))
}

#let assertion-row(gutter: 1.8em, size: 17pt, ..items) = {
  let items = items.pos()
  let at(st, body) = uncover(str(st) + "-", body)
  grid(
    columns: items.len(),
    column-gutter: gutter,
    row-gutter: .7em,
    align: (_, y) => center + if y == 0 { bottom } else { top },
    ..items.map(((st, c, t, f)) => at(st, text(size: size - 1pt, famtag(
      c,
      t,
    )))),
    ..items.map(((st, c, t, f)) => at(st, box(text(size: size, f)))),
  )
}

// The ops of one step, as a block.
#let step-code(ops) = diag-gadget(..ops.map(o => raw(o, lang: "pcode")))

#slide(title: [Specification as P-Code])[
  #speaker-note(time: 0.31)[
    "To synthesize, you must have a specification."

    "For now we'll use this one: a shell, `execve` of `/bin/sh`."

    "To express this specification:"

    - Click.

    "we can again use P-Code. This P-Code program does the work needed to execute that syscall, subject to certain constraints: here, that `rdi` ends up pointing at the `/bin/sh` string."

    "Using P-Code for specifications makes it easier to reason formally about the spec versus the gadgets."
  ]
  #set text(size: 15pt)
  #v(1fr)
  #let labelled(label, body) = stack(spacing: .6em, muted(label), body)
  #align(center, grid(
    columns: (auto, auto, auto),
    column-gutter: 1.5em,
    align: left + horizon,
    labelled[Goal][#text(size: 18pt)[```c
    execve("/bin/sh", NULL, NULL);
    ```]],
    uncover("2-", text(size: 24pt, fill: diag.label, sym.arrow.r)),
    uncover("2-", labelled[As a reference program][#stack(
      spacing: .6em,
      ```pcode
      RAX = COPY 0x3b:8
      RSI = COPY 0x0:8
      RDX = COPY 0x0:8
      RDI = COPY RBX // unconstrained value
      CALLOTHER "syscall"
      ```,
      diag-box[
        #famtag(fam.spec)[pre] #h(.4em) `rsp` $=$ #raw(ex-rsp) #muted[(buffer location known)] \
        #famtag(fam.spec)[post] #h(.4em) `rdi` points to `"/bin/sh"`
      ],
    )]),
  ))
  #v(1fr)
  #uncover("2-")[
    #set text(size: 17pt)
    - A spec is a #stress[straight-line P-Code program]: the same language as gadgets
    - It says #emph[what] the chain does, not #emph[which] gadgets do it
  ]
]

#slide(title: [P-Code SMT Encoding: State and Operations])[
  #speaker-note(time: 0.31)[
    "Gadgets and specs are both P-Code, but P-Code has no formal semantics and no SMT encoding, so we built our own."

    "P-Code maps nicely onto the SMT theories of bit vectors and arrays. Each space is modeled as an SMT array from addresses to words, with widths set per space, and the state is a tuple of those arrays."

    "To read a varnode, we `select` each word at its index and concatenate them in the space's byte order. To write one, we `store` each word, yielding a new array that differs only at those indexes."

    "Here's our reference program's first op, `RAX = COPY 0x3b`. The initial register array is fully symbolic. After the write, RAX, and its aliased sub-registers read 0x3b."

  ]
  // The register array before and after `RAX = COPY 0x3b:8`: the write
  // stores RAX's eight bytes and leaves every other byte (here, RCX's) alone.
  #let fig = cetz.canvas(length: 1.3cm, {
    import cetz.draw: *
    let (w, h, n) = (0.78, 0.75, 12)
    let changed = ox.paper1
    let row(y, title, bytes, hl) = {
      content((-0.25, y + h / 2), anchor: "east", text(size: 16pt, title))
      for (i, b) in bytes.enumerate() {
        let on = i < hl
        rect(
          (i * w, y),
          ((i + 1) * w, y + h),
          fill: if on { changed.lighten(85%) } else { diag.fill },
          stroke: if on { 0.8pt + changed } else { diag.stroke },
          radius: diag.radius,
        )
        content(((i + .5) * w, y + h / 2), text(
          size: 13pt,
          font: mono-font,
          fill: if b.starts-with("r") or b.starts-with("c") {
            diag.label
          } else {
            ox.ink
          },
          b,
        ))
      }
    }
    // A varnode: a bracket over or under the bytes [from, to).
    let span(y, from, to, body, c, up: false) = {
      let t = if up { -.12 } else { .12 }
      line(
        (from * w + .06, y + t),
        (from * w + .06, y),
        (to * w - .06, y),
        (to * w - .06, y + t),
        stroke: 0.9pt + c,
      )
      content(((from + to) / 2 * w, y + if up { .3 } else { -.3 }), text(
        size: 13pt,
        fill: c,
        font: mono-font,
        body,
      ))
    }

    let (y0, y1) = (2.6, 0)
    // Offsets, above the initial row.
    for i in range(n) {
      content(((i + .5) * w, y0 + h + .25), text(
        size: 10pt,
        fill: diag.label,
        font: mono-font,
      )[+#str(i, base: 16)])
    }
    // Initial: unconstrained bytes r0..r7 of RAX, c0..c3 of RCX.
    row(
      y0,
      $A_"register"$,
      range(8).map(i => "r" + str(i)) + range(4).map(i => "c" + str(i)),
      0,
    )
    // The op, as eight byte stores.
    line(
      (4 * w, y0 - .1),
      (4 * w, y1 + h + .1),
      stroke: 0.9pt + changed,
      mark: (end: ">", fill: changed, scale: 0.7),
    )
    content((4 * w + .2, (y0 + y1 + h) / 2), anchor: "west", text(size: 14pt)[
      #raw("RAX = COPY 0x3b:8", lang: "pcode") \
    ])
    // Final: RAX's bytes written, RCX's untouched.
    row(
      y1,
      $A'_"register"$,
      ("3b",) + ("00",) * 7 + range(4).map(i => "c" + str(i)),
      8,
    )
    span(y1 - .2, 0, 8, [RAX = 0x3b], fam.semantics)
    span(y1 - .8, 0, 4, [EAX], fam.semantics)
    span(y1 - 1.4, 0, 1, [AL], fam.semantics)
    span(y1 - .2, 8, 12, [RCX: unchanged], diag.label)
  })
  #let key(head, body) = align(center, stack(
    spacing: .5em,
    stress(head),
    text(size: 16pt, body),
  ))
  #align(center + horizon, stack(
    spacing: 1.6em,
    fig,
    grid(
      columns: (1fr, 1fr, 1fr),
      column-gutter: 1.5em,
      key[State][One SMT array per space\ `register`, `ram`, `unique`, …],
      key[Read][`select` and concatenate:\ `EAX`, `AL` #stress[alias for free]],
      key[Write][`store` each byte;\ every other byte unchanged],
    ),
  ))
]

#cols-slide(title: [P-Code SMT Encoding: Blocks], columns: (1fr, 1.4fr))[
  #speaker-note(time: 0.42)[
    "This easily extends into encoding whole P-Code basic blocks: we just do this again and again, giving
    the output of one step as the input of its successor."

    "This mechanised encoding works for any P-Code basic block, including gadgets and our reference program. The code to do it was released separately as the `jingle` Rust library."
  ]
  - #stress[Repeat], op by op
  - Result: #stress[final state] as a term over the initial state
  - Gadgets #emph[and] spec encode the same way: #stress[directly comparable]
  - P-Code SMT encoding released as `jingle` Rust library
][
  // `pop rax; pop rsi; ret`, one op per row. Registers are an array too:
  // each op selects from the register array the row above produced and
  // stores into it, giving the next one. RAM is only read.
  #let R(i) = $R_#i$
  #let reg(n) = $mono(#n)$
  #let ld(i, dst) = {
    $#R(i) = "store"(#R(i - 1), reg(dst), "sel"(M, "sel"(#R(i - 1), reg("RSP"))))$
  }
  #let add(i) = {
    $#R(i) = "store"(#R(i - 1), reg("RSP"), "sel"(#R(i - 1), reg("RSP")) + 8)$
  }
  #let rows = (
    ("RAX = LOAD ram(RSP)", ld(1, "RAX")),
    ("RSP = INT_ADD RSP, 0x8:8", add(2)),
    ("RSI = LOAD ram(RSP)", ld(3, "RSI")),
    ("RSP = INT_ADD RSP, 0x8:8", add(4)),
    ("RIP = LOAD ram(RSP)", ld(5, "RIP")),
    ("RSP = INT_ADD RSP, 0x8:8", add(6)),
    ("RETURN RIP", $"next" = "sel"(R_6, reg("RIP"))$),
  )
  #set text(size: 13pt)
  #align(center + horizon, stack(
    spacing: .8em,
    diag-label[`pop rax; pop rsi; ret` (simplified)],
    grid(
      columns: 3,
      column-gutter: .5em,
      row-gutter: 1.1em,
      align: (left + horizon, center + horizon, left + horizon),
      ..rows
        .map(((op, eff)) => (
          raw(op, lang: "pcode"),
          sym.arrow.r,
          text(fill: ox.paper1, eff),
        ))
        .flatten(),
    ),
    diag-label[A byte-precise formal model of a gadget],
  ))
]

#cols-slide(title: [Conflict-driven Synthesis], columns: (
  1.25fr,
  1.6fr,
))[
  #speaker-note(time: 0.62)[
    "Here's the whole algorithm at a glance. After that, we'll walk our running example through it."

    "The reference program is partitioned into steps, and the algorithm works through the possible partitionings in turn.
    For each one, it samples a separate pool of gadgets per step.
    A SAT problem selects a gadget from each step's pool, yielding a candidate chain.
    That chain is modeled in SMT and checked."

    "If it's UNSAT, the core becomes a conflict clause, which is added to the SAT problem to constrain its selections, and SAT picks again. When there are no selections left, we move on to the next partition. If we run out of partitions, we fail."
  ]
  // The loop as pseudocode: the SAT/SMT loop nests inside the loop over
  // step partitions, which the flowchart can't show.
  #let kw(body) = text(weight: "bold", fill: ox.primary, body)
  #let cm(body) = text(size: 14pt, fill: diag.label)[\# #body]
  #let ind(n, body) = h(n * 1.2em) + body
  #set text(size: 16pt)
  #align(horizon, block(
    fill: diag.fill,
    stroke: diag.stroke,
    radius: diag.radius,
    inset: (x: 14pt, y: 12pt),
    stack(
      spacing: .75em,
      [#kw[for each] partition $P$ #cm[shortest first]],
      ind(1)[$C <- "candidates"(P)$],
      ind(1)[$phi <-$ one gadget per step],
      ind(1)[#kw[while] #stress[SAT]$(phi)$],
      ind(2)[$"chain" <- "model"(phi)$],
      ind(2)[#kw[if] #stress[SMT]$("chain" models "spec")$],
      ind(3)[#kw[return] chain],
      ind(2)[$phi <- phi and not "core"$ #cm[conflict clause]],
      [#kw[fail]],
    ),
  ))
][
  #image(
    "../figures/synthesis-loop.pdf",
    width: 100%,
  )
]

#slide(title: [Step Partitions])[
  #speaker-note(time: 0.52)[
    "Before any solving, the spec gets cut into steps. A step is a contiguous run of P-Code ops, and each step has to be covered by exactly one gadget, so N steps means an N-gadget chain."

    "That one-to-one correspondence is the reason for partitioning: by trying partitions with fewer steps first, we look for the shortest chains first."

    "The first thing we try is the whole program as one step: a single gadget that does all of it. Unlikely to work, but quick to try."

    - Click.

    "Then every way to cut it in two: the first op on its own, then the first two, and so on."

    - Click.

    "Five ops gives sixteen partitions. We try them shortest first, all the way down to one op per step."

    "Fewer steps means a shorter chain, but each gadget has to do more. More steps make each step easier to match."

    "We mostly focused on short specs, so the blow-up in the number of partitions wasn't really a concern."
  ]

  // The spec, cut into steps. Each column to the right is one partition,
  // each box one step (covered by one gadget), and the columns run left to
  // right in search order.
  #let ops = ex-ops
  #let total = calc.pow(2, ops.len() - 1)
  // (position in search order, step lengths, subslide it appears on);
  // `none` lengths draw the ellipsis for the partitions skipped.
  #let shown = (
    (1, (5,), 1),
    (2, (1, 4), 2),
    (3, (2, 3), 2),
    (none, none, 3),
    (total, (1,) * 5, 3),
  )
  #let row-h = 32pt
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
      muted(text(size: 12pt)[specification]),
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
  - #stress[Step]: contiguous run of spec ops, represented by #emph[one] gadget
  - Fewer steps: shorter chain
  - $n$ ops $->$ $2^(n-1)$ partitions, tried #stress[shortest first]
]

#slide(title: [Candidate Pools and Gadget Selection])[
  #speaker-note(time: 0.73)[
    "Say the shorter partitions have failed, and we reach this three-step one: `rax` and `rsi`, then `rdx` and `rdi`, then the syscall."

    "We have to sample candidate gadgets for each step. We do this through a cheap syntactic test: does the gadget
    write everywhere the step does?"

    "Similarly, if a step has CALLOTHER control-flow behavior, which is how P-Code models syscalls, its candidate gadgets must as well."

    "Each of these candidates is assigned a unique index."

    - Click.

    "Now selection is a SAT problem. Every candidate gets a Boolean variable: a-k-j means 'step k uses its j-th candidate'. And each step must pick exactly one, which is a pseudo-Boolean constraint per row."

    "That's the whole outer problem. It's tiny: it knows nothing about what gadgets do, only which ones may be chosen together."

    - Click.

    "A SAT model identifies one gadget choice per step, allowing us to construct a full SMT model of that chain."
  ]
  #let sel = ox.paper1
  // A candidate gadget. `pick`: none (pool only), true (in the SAT model) or
  // false (not chosen); the chip keeps its size on every subslide.
  #let chip(body, pick: none) = box(
    inset: (x: .55em, y: .35em),
    radius: 3pt,
    fill: if pick == true { sel.lighten(80%) } else { ox.bg },
    stroke: if pick == true { 1.2pt + sel } else { diag.stroke },
    text(size: 12pt, if pick == false { text(fill: ox.muted, body) } else {
      body
    }),
  )
  #let rejected(body, why) = stack(
    spacing: .3em,
    box(
      inset: (x: .55em, y: .35em),
      radius: 3pt,
      stroke: (paint: ox.danger, thickness: .6pt, dash: "dashed"),
      text(size: 12pt, fill: ox.muted, strike(asm-plain(body))),
    ),
    text(size: 11pt, fill: ox.danger, why),
  )
  // Candidate j of step k, with its selection variable from subslide 2 on.
  #let cand(k, j, body, chosen) = box(stack(
    spacing: .3em,
    uncover("2-", text(size: 13pt, fill: sel)[$a_(#k, #j)$]),
    [#only("-2", chip(body))#only("3-", chip(body, pick: chosen))],
  ))
  #let pools = (
    (
      cand(1, 1, [`pop rax; pop rsi; ret`], true),
      cand(1, 2, [`pop rax; mov rsi, rdi; ret`], false),
    ),
    (
      cand(2, 1, [`pop rdx; pop rdi; ret`], true),
      cand(2, 2, [`pop rdi; pop rdx; ret`], false),
    ),
    (cand(3, 1, [`syscall`], true),),
  )
  // Filtered out on subslide 1; their column then holds the SAT constraints.
  #let rejects = (
    rejected([`pop rax; ret`], [no `RSI`]),
    rejected([`pop rdi; ret`], [no `RDX`]),
    rejected([`int 0x80`], [other `CALLOTHER`]),
  )
  // One "exactly one" constraint per step.
  #let exactly-one = (
    $a_(1,1) + a_(1,2) = 1$,
    $a_(2,1) + a_(2,2) = 1$,
    $a_(3,1) = 1$,
  )
  #let starts = range(ex-partition.len()).map(j => ex-partition
    .slice(0, j)
    .sum(default: 0))
  // Each step's pool as a tray of fixed width, so the pools read as
  // containers rather than loose chips.
  #let tray(cands) = box(
    width: 100%,
    inset: (x: .6em, y: .5em),
    radius: 5pt,
    fill: ox.surface,
    stroke: .6pt + ox.oxstonegrey.darken(10%),
    cands.join(h(.5em)),
  )

  #v(1fr)
  #align(center, grid(
    columns: (auto, auto, 372pt, 125pt),
    column-gutter: (.6em, 1.2em, 1.2em),
    row-gutter: .8em,
    align: (center + horizon, left + horizon, left + horizon, left + horizon),
    [],
    muted(text(size: 12pt)[step]),
    muted(text(size: 12pt)[candidate pool]),
    [#only("1", muted(text(size: 12pt)[filtered out]))#only(
        "2-",
        muted(text(size: 12pt)[SAT: exactly one]),
      )],
    ..range(ex-partition.len())
      .map(k => (
        text(size: 17pt, fill: ox.paper1)[$s_#(k + 1)$],
        text(size: 14pt, step-code(ex-ops.slice(
          starts.at(k),
          starts.at(k) + ex-partition.at(k),
        ))),
        tray(pools.at(k)),
        [#only("1", rejects.at(k))#only("2-", box(
            inset: (x: .5em, y: .35em),
            radius: 3pt,
            fill: ox.surface,
            text(size: 15pt, exactly-one.at(k)),
          ))],
      ))
      .flatten(),
  ))
  #v(.6em)
  #align(center, uncover("3-", text(size: 15pt)[
    SAT model: #text(fill: sel)[$a_(1,1), a_(2,1), a_(3,1)$]
    #h(.4em) #sym.arrow.r #h(.4em)
    candidate chain $g_1 g_2 g_3$
    #h(.4em) #sym.arrow.r #h(.4em)
    #stress[chain model] (SMT)
  ]))
  #v(1fr)
  #set text(size: 17pt)
  - Pool: gadgets writing #emph[at least] every location the step writes #muted[(syntactic)]
  #list(marker: uncover("2-", [•]), uncover(
    "2-",
  )[#stress[SAT]: one Boolean per candidate; #emph[exactly one] per step])
]

#slide(title: [The chain model])[
  #speaker-note(time: 0.52)[
    "This is the chain model for the gadget selection on the previous slide. I'll build it up one assertion at a time."

    "First, the gadgets in the candidate chain, each with its own symbolic memory."

    - Click.

    "Memory: each gadget's output memory is its successor's input memory, so they run in sequence. The last gadget's output is the chain's final state."

    - Click.

    "Branch: each gadget must transfer control to the next one."

    - Click.

    "Above, a model of the spec: its steps, also run in sequence, over their own memory, theta."

    - Click.

    "Semantics ties the two together: every location a step writes must hold the same value in the chain after the corresponding gadget. Only a step's outputs constrain its gadget, so the spec's inputs are free. That's why `RDI = COPY RBX` works: SMT is free to give `rbx` a valid pointer."

    - Click.

    "Finally, user-provided pre- and postconditions constrain it all: known initial values, say from a crash dump, and the goal on the final state."
  ]
  // Stages: 1 gadgets, 2 memory, 3 branch, 4 spec, 5 semantics, 6 pre/post.
  #let fig(n) = cetz.canvas(length: 1.15cm, {
    import cetz.draw: *
    let at(st, body) = if n >= st { body } else { hide(body, bounds: true) }
    let xs = (4.2, 10.2, 16.2)
    let (gw, gh, sw) = (3.4, 2.0, 3.8)
    let (gy, sy) = (0, 3.5)
    let arrow(c) = (stroke: 0.9pt + c, mark: (end: ">", fill: c, scale: 0.7))
    let starts = range(ex-partition.len()).map(j => ex-partition
      .slice(0, j)
      .sum(default: 0))

    for (k, x) in xs.enumerate() {
      // Step s_k of the spec.
      let ops = ex-ops.slice(starts.at(k), starts.at(k) + ex-partition.at(k))
      at(4, {
        rect(
          (x - sw / 2, sy - .65),
          (x + sw / 2, sy + .65),
          fill: ox.paper1.lighten(88%),
          stroke: 0.8pt + ox.paper1,
          radius: 3pt,
        )
        content((x, sy + .65 + .4), text(
          size: 15pt,
          fill: ox.paper1,
        )[$s_#(k + 1)$])
        content((x, sy), text(size: 11pt, stack(
          spacing: .35em,
          ..ops.map(o => raw(o, lang: "pcode")),
        )))
      })
      // Gadget g_k.
      rect((x - gw / 2, gy - gh / 2), (x + gw / 2, gy + gh / 2), ..diag-rect)
      content((x, gy - gh / 2 - .4), text(size: 15pt)[$g_#(k + 1)$])
      content((x, gy), text(size: 13pt, stack(
        spacing: .4em,
        ..ex-gadgets.at(k),
      )))
      // Semantics: the step's outputs agree with the gadget's.
      at(5, line(
        (x, sy - .7),
        (x, gy + gh / 2 + .05),
        stroke: (paint: fam.semantics, thickness: 1pt, dash: "dashed"),
      ))
    }
    // Reference steps run in sequence too.
    for k in range(xs.len() - 1) {
      let (a, b) = (xs.at(k) + sw / 2, xs.at(k + 1) - sw / 2)
      at(4, line((a + .1, sy), (b - .1, sy), ..arrow(fam.untracked)))
    }
    // Memory and branch between consecutive gadgets.
    for k in range(xs.len() - 1) {
      let (a, b) = (xs.at(k) + gw / 2, xs.at(k + 1) - gw / 2)
      at(2, line((a + .1, gy + .3), (b - .1, gy + .3), ..arrow(fam.memory)))
      at(3, line((a + .1, gy - .35), (b - .1, gy - .35), ..arrow(fam.branch)))
    }
    // The last gadget's output state is the chain's final state, Σ_⊤.
    let (tw, th) = (1.3, 1.0)
    let tx = xs.last() + gw / 2 + 2.0 + tw / 2
    at(2, {
      rect((tx - tw / 2, gy - th / 2), (tx + tw / 2, gy + th / 2), ..diag-rect)
      content((tx, gy), text(size: 15pt)[$Sigma_top$])
      let (a, b) = (xs.last() + gw / 2, tx - tw / 2)
      line((a + .1, gy + .3), (b - .1, gy + .3), ..arrow(fam.memory))
    })
    // Pre on the chain's initial state, post on Σ_⊤.
    at(6, {
      let lx = xs.first() - gw / 2 - 1.1
      line((lx - .9, gy), (xs.first() - gw / 2 - .1, gy), ..arrow(fam.spec))
      content((lx - 1.0, gy), anchor: "east", text(size: 13pt, fill: fam.spec)[
        #famtag(fam.spec)[pre]\ `rsp` $=$ #raw(ex-rsp.slice(0, 6) + "…")
      ])
      line((tx, gy - th / 2 - 1.0), (tx, gy - th / 2 - .1), ..arrow(fam.spec))
      content((tx, gy - th / 2 - 1.15), anchor: "north", text(
        size: 13pt,
        fill: fam.spec,
      )[#famtag(fam.spec)[post] `rdi` #sym.arrow `"/bin/sh"`])
    })
  })
  #v(1fr)
  #align(center, for n in range(1, 7) { only(n, fig(n)) })
  #v(1fr)
  // One assertion per family, revealed with its part of the figure.
  #align(center, assertion-row(
    (2, fam.memory, [memory], $Sigma^k_"out" ≐ Sigma^(k+1)_"in"$),
    (3, fam.branch, [branch], $"next"(g_k) = "addr"(g_(k+1))$),
    (4, fam.untracked, [spec steps], $Theta^k_"out" ≐ Theta^(k+1)_"in"$),
    (
      5,
      fam.semantics,
      [semantics],
      $Sigma^k_"out" scripts(≐)_("out"(s_k)) Theta^k_"out"$,
    ),
    (6, fam.spec, [pre / post], $"pre"(Sigma^1_"in") and "post"(Sigma_top)$),
  ))
  #v(.5em)
]

#cols-slide(title: [Chain model: a satisfiable candidate], columns: (
  1.15fr,
  1fr,
))[
  #speaker-note(time: 0.21)[
    "Zooming in on the first step. Above, the spec's states; below, the chain's. At the bottom is the chain's initial stack, which the gadget reads from."

    - Click.

    "The semantics constraints equate the spec's `RAX` and `RSI` with the chain's after the gadget. The gadget pops them off the stack, so that pins the first two stack slots to the spec's constants."

    - Click.

    "Branch pins the third: the `ret` must land on the next gadget. So when it comes time to concretize, the model's initial memory is the payload, constrained directly by the spec."
  ]
  #set text(size: 18pt)
  #set align(horizon)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 1em,
    align: top,
    [#stress[Step $s_1$] #muted[(spec)] \
      #scale(125%, reflow: true, origin: left, step-code(ex-ops.slice(0, 2)))],
    [#stress[Gadget $g_1$] #muted[(candidate)] \
      #scale(125%, reflow: true, origin: left, diag-gadget(
        ..ex-gadgets.at(0),
      ))],
  )
  #v(1.5em)
  #assertion-row(
    gutter: 2.5em,
    (
      2,
      fam.semantics,
      [semantics],
      $Sigma^1_"out" [mono("rax")] & = Theta^1_"out" [mono("rax")] \
      Sigma^1_"out" [mono("rsi")] & = Theta^1_"out" [mono("rsi")]$,
    ),
    (3, fam.branch, [branch], $"next"(g_1) = "addr"(g_2)$),
  )
][
  // As on the conflict slide, with Σ¹_in's stack hanging below it.
  #let fig(n) = cetz.canvas(length: .95cm, {
    import cetz.draw: *
    let at(st, body) = if n >= st { body } else { hide(body, bounds: true) }
    let from(st, body) = if n >= st { body } else { std.hide(body) }
    let (bw, bh) = (3.4, 2.6)
    let (x0, x1) = (0, 6.6)
    let (sy, gy) = (4.2, 0)
    let arrow(c) = (stroke: 0.9pt + c, mark: (end: ">", fill: c, scale: 0.7))
    let val(reg, v, c: black) = text(fill: c, $mono(#reg) = #v$)
    let pair = stack(
      spacing: .45em,
      val("rax", $mono("0x3b")$),
      val("rsi", $mono("0x0")$),
    )

    // Spec: s_1 writes rax and rsi.
    model-state(x0, sy, $Theta^1_"in"$, muted[free], spec: true, h: bh)
    model-state(x1, sy, $Theta^1_"out"$, from(2, pair), spec: true, h: bh)
    line((x0 + bw / 2 + .1, sy), (x1 - bw / 2 - .1, sy), ..arrow(ox.paper1))
    content(((x0 + x1) / 2, sy + .35), text(size: 14pt, fill: ox.paper1)[$s_1$])

    // Chain: g_1 pops both, then returns.
    model-state(x0, gy, $Sigma^1_"in"$, [], h: bh)
    model-state(
      x1,
      gy,
      $Sigma^1_"out"$,
      stack(
        spacing: .45em,
        from(2, pair),
        from(3, val("pc", $"addr"(g_2)$, c: fam.branch)),
      ),
      h: bh,
    )
    line((x0 + bw / 2 + .1, gy), (x1 - bw / 2 - .1, gy), ..arrow(diag.label))
    content(((x0 + x1) / 2, gy + .35), text(size: 14pt)[$g_1$])

    // semantics, between the outputs.
    at(2, {
      line((x1, sy - bh / 2 - .1), (x1, gy + bh / 2 + .1), stroke: (
        paint: fam.semantics,
        thickness: 1pt,
        dash: "dashed",
      ))
      content((x1 + .2, (sy + gy) / 2), anchor: "west", text(
        size: 14pt,
        famtag(fam.semantics)[semantics],
      ))
      content((x1 - .2, (sy + gy) / 2), anchor: "east", text(
        size: 20pt,
        fill: fam.semantics,
      )[$=$])
    })

    // Σ¹_in's stack: each slot fills once the assertion that pins it appears.
    let (cw, ch) = (bw, .8)
    let top = gy - bh / 2 - 1.6
    let sx = (x0 + x1) / 2
    content((sx, top + .45), text(size: 12pt, fill: diag.label)[
      $Sigma^1_"in"$ stack
    ])
    let slots = (
      (2, [rsp], [0x3b], fam.semantics, [`rax`]),
      (2, [rsp+8], [0x0], fam.semantics, [`rsi`]),
      (3, [rsp+16], [addr($g_2$)], fam.branch, [next]),
    )
    for (i, (st, off, v, c, why)) in slots.enumerate() {
      let y = top - (i + 1) * ch
      let c = if n >= st { c } else { ox.rule }
      rect(
        (sx - cw / 2, y),
        (sx + cw / 2, y + ch),
        fill: c.lighten(85%),
        stroke: (
          0.6pt + c
        ),
      )
      content((sx, y + ch / 2), from(st, text(size: 14pt, font: mono-font, v)))
      content((sx - cw / 2 - .2, y + ch / 2), anchor: "east", text(
        size: 12pt,
        font: mono-font,
        fill: diag.label,
        off,
      ))
      content((sx + cw / 2 + .2, y + ch / 2), anchor: "west", from(st, text(
        size: 12pt,
        fill: c,
        why,
      )))
    }
  })
  #align(center + horizon, for n in range(1, 4) { only(n, fig(n)) })
]

#cols-slide(title: [Chain model: a conflict], columns: (1.15fr, 1fr))[
  #speaker-note(time: 0.42)[
    "And here's how the model rules out bad choices. Same step, the other candidate from its pool: `pop rax; mov rsi, rdi; ret`."

    - Click.

    "Say a user-provided precondition fixes `rdi` to 0x1000, perhaps read from a crash dump."

    - Click.

    "Semantics says the chain's `rsi` must match the spec's after this step. But this gadget copies `rdi` into `rsi`."

    - Click.

    "Follow the states: the spec needs `rsi` to be 0, the gadget delivers 0x1000. Semantics can't hold, and no choice of stack bytes will help."

    - Click.

    "The UNSAT core names only the precondition and this pairing. This gadget was candidate a-one-two, so the conflict clause is just not a-one-two. Once that's added to the SAT problem, this gadget is never selected for this step again, and the next candidate has to use a-one-one."
  ]
  #set text(size: 18pt)
  #set align(horizon)
  #let mov = [`mov rsi, rdi`]
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 1em,
    align: top,
    [#stress[Step $s_1$] #muted[(spec)] \
      #scale(125%, reflow: true, origin: left, step-code(ex-ops.slice(0, 2)))],
    [#stress[Gadget $g'_1$] #muted[(candidate)] \
      #scale(125%, reflow: true, origin: left, diag-gadget(
        [`pop rax`],
        [#only("-2", mov)#only("3-", box(
            fill: diag.highlight,
            outset: (x: .3em, y: .2em),
            radius: 1pt,
            mov,
          ))],
        [`ret`],
      ))],
  )
  #v(1.5em)
  #assertion-row(
    gutter: 2.5em,
    (2, fam.spec, [pre], $Sigma^1_"in" [mono("rdi")] = mono("0x1000")$),
    (
      3,
      fam.semantics,
      [semantics],
      $Sigma^1_"out" [mono("rsi")] = Theta^1_"out" [mono("rsi")]$,
    ),
  )
  #v(1.2em)
  #uncover("5-", align(center, stack(
    spacing: .7em,
    text(size: 16pt)[
      UNSAT core: #famtag(fam.spec)[pre], #famtag(fam.semantics)[semantics]$(s_1, g'_1)$
    ],
    grayed(text-size: 18pt)[conflict clause: $not a_(1,2)$],
    diag-label[$g'_1$ is candidate $a_(1,2)$: SAT never selects it for $s_1$ again],
  )))
][
  // The states of step s_1 and gadget g'_1, and the assertions between them:
  // spec on top, chain below, as on the chain-model slide.
  #let fig(n) = cetz.canvas(length: 1.1cm, {
    import cetz.draw: *
    let at(st, body) = if n >= st { body } else { hide(body, bounds: true) }
    let from(st, body) = if n >= st { body } else { std.hide(body) }
    let (bw, bh) = (3.4, 1.5)
    let (x0, x1) = (0, 6.6)
    let (sy, gy) = (3.6, 0)
    let arrow(c) = (stroke: 0.9pt + c, mark: (end: ">", fill: c, scale: 0.7))
    let clash = n >= 4
    let state = model-state
    let val(reg, v, c: black) = text(fill: c, $mono(#reg) = mono(#v)$)

    // Spec: s_1 takes a free input state to one with rsi = 0.
    state(x0, sy, $Theta^1_"in"$, muted[free], spec: true)
    state(
      x1,
      sy,
      $Theta^1_"out"$,
      from(3, val("rsi", "0", c: if clash {
        ox.danger
      } else { black })),
      spec: true,
    )
    line((x0 + bw / 2 + .1, sy), (x1 - bw / 2 - .1, sy), ..arrow(ox.paper1))
    content(((x0 + x1) / 2, sy + .35), text(size: 14pt, fill: ox.paper1)[$s_1$])

    // Chain: g'_1 copies rdi into rsi.
    state(x0, gy, $Sigma^1_"in"$, from(2, val("rdi", "0x1000")))
    state(x1, gy, $Sigma^1_"out"$, from(4, val("rsi", "0x1000", c: ox.danger)))
    line((x0 + bw / 2 + .1, gy), (x1 - bw / 2 - .1, gy), ..arrow(diag.label))
    content(((x0 + x1) / 2, gy + .35), text(size: 14pt)[$g'_1$])
    content(((x0 + x1) / 2, gy - .4), text(size: 11pt, fill: diag.label)[
      `rsi := rdi`
    ])

    // pre, on the chain's input state.
    at(2, {
      line((x0, gy - bh / 2 - 1.1), (x0, gy - bh / 2 - .1), ..arrow(fam.spec))
      content((x0, gy - bh / 2 - 1.25), anchor: "north", text(
        size: 14pt,
        famtag(fam.spec)[pre],
      ))
    })

    // semantics, between the outputs: broken once the values clash.
    let sc = if clash { ox.danger } else { fam.semantics }
    at(3, {
      line((x1, sy - bh / 2 - .1), (x1, gy + bh / 2 + .1), stroke: (
        paint: sc,
        thickness: if clash { 1.4pt } else { 1pt },
        dash: "dashed",
      ))
      content((x1 + .2, (sy + gy) / 2), anchor: "west", text(
        size: 14pt,
        famtag(fam.semantics)[semantics],
      ))
    })
    at(4, content(
      (x1 - .2, (sy + gy) / 2),
      anchor: "east",
      text(size: 20pt, fill: ox.danger)[$eq.not$],
    ))
  })
  #align(center + horizon, for n in range(1, 6) { only(n, fig(n)) })
]

#focus-slide[Evaluation #speaker-note(time: 0.1)[
    "So how did we evaluate `crackers`?"
  ]]


#slide(title: "A large CR synthesis benchmark")[
  #speaker-note(time: 0.21)[
    "We needed to compare against other tools, but earlier work had evaluated on small, fixed sets of binaries."

    "Taking USENIX reviewers' direction, we made a large dataset of x64 examples: a little over 1000 x64 binaries from the ALLSTAR dataset, which is a large collection of built Debian Jessie binaries."

    "Every tool gets the same spec, one they can all express: call `0xfacefeed(0xdeadbeef, 0x40, 0x7b)`, with a 30-minute timeout. It stands in for the syscall example we've been following, but doesn't require a tool to resolve an exported symbol or anything like that."

    "This measures idealised synthesis ability: there are no realistic exploit constraints here."
  ]
  - $~1000$ x64 binaries from ALLSTAR @allstar2019
  - One spec every tool can express:
    - ```c
      0xfacefeed(0xdeadbeef, 0x40, 0x7b)
      ```
  - Measures #stress[idealised] synthesis ability: no real-world constraints
]

#cols-slide(
  title: [Results (USENIX Security '25)],
  footer: [Main eval is `crackers` VS `SGC`; other tools evaluated for context],
)[
  #speaker-note(time: 0.62)[
    "Here are the results from the paper. `crackers` succeeded 92% of the time, against 53% for SGC, 35% for exrop and 25% for angrop."

    "Most of SGC's failures were timeouts within the 30-minute window, so this is good evidence that `crackers` succeeded in improving the scaling of an SGC-like method."

    "angrop and exrop are here for context, and they aren't a perfect comparison: `crackers` treats all memory as accessible unless it's constrained, whereas angrop and exrop work out of a single stack buffer. So it's not an entirely fair comparison, but we thought it better to include them anyway."
  ]
  #image(
    "../figures/crackers-all-tool.pdf",
  )
]

#cols-slide(title: [What is new in crackers?], columns: (2fr, 1fr))[
  #speaker-note(time: 0.21)[
    "So what's new in `crackers`? Three things: the P-Code SMT encoding, conflict-driven synthesis, and our benchmark."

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
    [No existing encoding],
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
  #speaker-note(time: 0.21)[
    "So, what's wrong with `crackers`? Quite a bit."

    "Our main goal was to improve the scalability of SGC, and we did, but only so far. We still had to resort to sampling gadgets; we just sample better. So it keeps the same inherent limitation."

    "Then there are realism and evaluation issues. The evaluation ignores real-world constraints. That's fine for measuring idealised synthesis ability, but it doesn't predict real-world performance, and it makes it hard to compare fairly against tools that do enforce those constraints, like angrop and exrop."

    "And there are flexibility issues. It can't use complex gadgets or express complex specs: there's only so much you can do in a single run of P-Code operations. And the spec fixes the order of those operations, so one ordering of a spec can be synthesizable while another isn't, even though both implement the same program."
  ]
  - #stress[Scaling]: still has to sample gadgets
  - #stress[Realism]: evaluation ignores real-world exploit constraints
  - #stress[Flexibility]
    - Single-block gadgets only
    - Specs are one straight-line run of P-Code, in a fixed order
]
