#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox
#import "@preview/cetz:0.3.4" as cetz

#title-slide[`crackers`: Conflict-driven Synthesis #speaker-note(time: 0.1)[
    "Paper 1 is `crackers`, which does conflict-driven synthesis."
  ]]

#cols-slide(title: "Approach")[
  #speaker-note(time: 0.4)[
    "When I started this work, SGC was the state of the art, and its main problem was scale."

    "It builds one SSA formula over every gadget in every chain slot. With N gadgets and L slots, the formula grows with N times L: every gadget, copied into every slot."

    "SGC had to downsample its gadget libraries aggressively and limit its max chain length to keep this tractrable."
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
    $=>$ formula size $prop N dot L$
  ]))
]

#cols-slide(title: "Approach")[
  #speaker-note(time: 0.2)[
    "So how can we improve on this? Two ways"

    "First: we separate the problem of gadget selection from the problem of chain semantics"

    "Second: we improve our sampling of gadgets to ensure each is capable of contributing to the goal"
  
  ]
  - Can we improve scalability?
    - Separation of gadget selection from chain modeling
    - Improved gadget sampling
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
    "I started on this algorithm soon after coming to Oxford. Within about 9 months it was submitted
    to USENIX security. After 6 more months of revisions and artifact evaluation it was finally done and was
    published last fall."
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

#focus-slide[Gadgets #speaker-note(time: 0.1)[
    "How does `crackers` represent gadgets?"
  ]]

#cols-slide(title: "How to describe Gadgets?", columns: (2fr, 1fr))[
  #speaker-note(time: 0.2)[
    "We use P-Code, the intermediate language from Ghidra."

    "P-Code is a natural fit, as it is emitted by a disassembler."

    "It also has built-in support for many architectures, which is a nice bonus"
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
    "Now a quick overview of P-Code. 
    P-Code State is a collection of spaces, which are basically arrays.
    Common spaces include `register`, `ram`, `unique` for temporaries, and `const`."

    "P-Code addresses state through Varnodes. These represent fixed locations in the state.
    For example RAX is register 0, 8. This also naturally expresses register overlaps."

    "P-Code has operations which mutate state. They take inputs through varnodes, perform some operation on them,
    and then write them out through varnodes."
  
   "Ther is also a load/store pair of operations for indirect copies"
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
    "How do we find gadgets? We point SLEIGH, Ghidra's P-Code translator at an address and say 'go'".
    
    "We keep accepting pcode until we hit a controllable branch (that's a gadget), or we hit an indirect branch
    (that's a gadget), or hit a max length (not a gadget), or hit a direct or conditional branch (also not a gadget)"

    "This is necessarily limited to single-basic-block gadgets but is fast and easy to implement"  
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
    "Now, the synthesis itself. From here on I'll follow one chain all the way through: the shell from Part 1."
  ]]

// ── Running example: Part 1's execve shell ──────────────────────────────
// The x64 reference program of the thesis (lst:crk-execve-ref), lifted to
// P-Code, with the specification constraints of lst:crk-state-constraints.
// Every slide from here to the payload uses these ops, this partition and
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
  consistency: ox.oxceruleanblue,
  branch: ox.oxplum,
  semantics: ox.oxgreen,
  spec: ox.oxsienna,
  untracked: ox.oxumber,
)
#let famtag(c, body) = text(fill: c, weight: "medium", body)

// The ops of one step, as a block.
#let step-code(ops) = diag-gadget(..ops.map(o => raw(o, lang: "pcode")))

// A column of 8-byte stack slots: (offset, value, colour, note).
#let stack-fig(cells, w: 3.4) = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let h = 0.9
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

#slide(title: [Specification as P-Code])[
  #speaker-note(time: 0.3)[
    "To synthesize you must have a specification"

    "For now we will use this one: a shell, `execve` of `/bin/sh`."
    
    "To express this specification:"

    - Click.

    "we can again use P-Code. This pcode program 'does the work' needed to execute that syscall, subject to certain constraints."

    "Using P-Code for specifications makes it easier to reason formally about the spec vs gadgets"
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

#slide(title: "Modeling P-Code")[
  #speaker-note(time: 0.2)[
    "How do we formally reason about the reference program and gadgets?"

    "P-Code has no formal semantics, nor SMT encoding."

    "We decided to build our own encoding"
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

#cols-slide(title: [P-Code SMT Encoding: State and Operations], columns: (1fr, 1.1fr))[
  #speaker-note(time: 0.3)[
    "P-Code maps quite nicely into the SMT theories of bitvectors and arrays. Each space is modeled as an SMT array from bitvectors to bitvectors, and the state is just the tuple of those arrays. "

    "To read a varnode, we `select` each of its bytes and concatenate them in the space's byte order. Likewise, to write one, we `store` each byte, yielding a new array that differs only at those bytes."

    "Here's our reference program's first op, `RAX = COPY 0x3b`. The initial register array is fully symbolic. After the write, RAX, and its aliased sub-registers read 0x3b."

  ]
  - #stress[State]: one SMT array per space
    - $A_s : "BV"_(64) -> "BV"_8$, byte-addressed
    - $Sigma = (A_"register", A_"ram", A_"unique", ...)$
  - #stress[Read]: `select` each byte, concatenate
    - #text(
        size: 0.85em,
      )[$"RAX" = "sel"(A_r, 7) plus.double dots.c plus.double "sel"(A_r, 0)$]
    - `const` varnodes are literals
  - #stress[Write]: `store` each byte: a new array, equal elsewhere
  - Overlapping varnodes #stress[alias for free]
][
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
  #align(center + horizon, fig)
]

#cols-slide(title: [P-Code SMT Encoding: Blocks], columns: (1fr, 1.4fr))[
  #speaker-note(time: 0.4)[
    "This easily extends into encoding whole P-Code basic blocks: we just do this again and again, giving
    the output of one step as the input of its successor."

    "This mechanised encoding works for any P-Code basic block: the code to do it was released as the `jingle` Rust library."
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
  #let ld(i, dst) = $#R(i) = "store"(#R(i - 1), reg(dst), "sel"(M, "sel"(#R(i - 1), reg("RSP"))))$
  #let add(i) = $#R(i) = "store"(#R(i - 1), reg("RSP"), "sel"(#R(i - 1), reg("RSP")) + 8)$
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
        .map(((op, eff)) => (raw(op, lang: "pcode"), sym.arrow.r, text(fill: ox.paper1, eff)))
        .flatten(),
    ),
    diag-label[A byte-precise formal model of a gadget],
  ))
]

#cols-slide(title: [Conflict-driven Synthesis], columns: (
  1.25fr,
  1.6fr,
))[
  #speaker-note(time: 0.6)[
    "Before going into more detail on the algorithm, I want to give a very brief overview. Then I'll walk our running example through it"

    "The algorithm runs many times, over all possible partitionings of oure reference program. We say that the reference
    program is partitioned into steps. The algorithm samples a separate pool of gadgets per step.
    A SAT problem is used to select gadgets from these pools for each step, yielding a candidate chain.
    This chain is modeled in SMT and checked."

    "If that's UNSAT, the core becomes a conflict clause, and SAT picks again. When there are no selections left, we move on to the next partition. If we run out of partitions, we fail"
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
  #speaker-note(time: 0.5)[
    "Before any solving, the spec gets cut into steps. A step is a contiguous run of P-Code ops, and each step has to be covered by exactly one gadget, so N steps means an N-gadget chain."

    "The first thing we try is the whole program as one step: a single gadget that does all of it. Unlikely to work but quick to try"

    - Click.

    "Then every way to cut it in two: the first op on its own, then the first two, and so on."

    - Click.

    "Five ops gives sixteen partitions. We try them shortest first, all the way down to one op per step."

    "Fewer steps means a shorter chain, but each gadget has to do more. More steps make each step easier to match."

    "We mostly focused on short specs so blow-up of partition iterations wasn't really a concern."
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
  - #stress[Step]: contiguous run of spec ops, covered by #emph[one] gadget
  - $n$ ops $->$ $2^(n-1)$ partitions, tried #stress[shortest first]
]

#slide(title: [Candidate Pools and Gadget Selection])[
  #speaker-note(time: 0.7)[
    "Say the shorter partitions have failed, and we reach this three-step one: `rax` and `rsi`, then `rdx` and `rdi`, then the syscall."

    "Before any SMT, each step gets a pool of candidate gadgets. The test is cheap and syntactic: a candidate has to write at least every location its step writes."

    "Similarly, if a spec has CALLOTHER control-flow behavior, which is how P-Code models syscalls, the candidate gadgets must as well."

    - Click.

    "Now selection is a SAT problem. Every candidate gets a Boolean variable: a-k-j means 'step k uses its j-th candidate'. And each step must pick exactly one, which is a pseudo-Boolean constraint per row."

    "That's the whole outer problem. It's tiny: it knows nothing about what gadgets do, only which ones are allowed together."

    - Click.

    "A SAT model identifies one gadget choice per step, allowing us to construct a full SMT model of that chain."
  ]
  #let sel = ox.paper1
  // A candidate gadget. `pick`: none (pool only), true (in the SAT model) or
  // false (not chosen); the chip keeps its size on every subslide.
  #let chip(body, pick: none) = box(
    inset: (x: .55em, y: .35em),
    radius: 3pt,
    fill: if pick == true { sel.lighten(80%) } else { diag.fill },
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
      text(size: 12pt, fill: ox.muted, strike(body)),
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

  #v(1fr)
  #align(center, grid(
    columns: (auto, auto, auto, 125pt),
    column-gutter: (.6em, 1.2em, 1.2em),
    row-gutter: .8em,
    align: (center + horizon, left + horizon, left + bottom, left + bottom),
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
        pools.at(k).join(h(.5em)),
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
  #speaker-note(time: 0.5)[
    "This is the chain model for one selection: the first gadget from each pool. It relates the candidate chain to the spec, and to any user-provided constraints. We make several types of assertions on this model."

    "Along the bottom is the gadgets in the chain. Consistency, or memory: logically connects the memory of each gadget to its temporal neighbors. Branch: each gadget is constrained to branch to its successor."

    "Along the top are the steps of the spec, also connected in sequence. We tie the specification's behavior to the chain's behavior by equating the output of each write/store from teh specification to that of the corresponding step in the chain. We additionally assert any user-provided transition constraints here, allowing easy constraint of things like memory access and values"

    "Finally, we have user-provided pre-and-post constraints: these can enforce known values on initial/final memory and registers"

    "Note that the spec's inputs are left free: only a step's outputs constrain its gadget. That's why `RDI = COPY RBX` works: `rbx` can be anything."
  ]
  #let fig = cetz.canvas(length: 1cm, {
    import cetz.draw: *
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
      // Gadget g_k.
      rect((x - gw / 2, gy - gh / 2), (x + gw / 2, gy + gh / 2), ..diag-rect)
      content((x, gy - gh / 2 - .4), text(size: 15pt)[$g_#(k + 1)$])
      content((x, gy), text(size: 13pt, stack(
        spacing: .4em,
        ..ex-gadgets.at(k),
      )))
      // Semantics: the step's outputs agree with the gadget's.
      line(
        (x, sy - .7),
        (x, gy + gh / 2 + .05),
        stroke: (paint: fam.semantics, thickness: 1pt, dash: "dashed"),
      )
      content((x + .12, (sy + gy + gh / 2) / 2 - .3), anchor: "west", text(
        size: 11pt,
        fill: fam.semantics,
      )[semantics])
    }
    // Reference steps run in sequence too: untracked, so never in a core.
    for k in range(xs.len() - 1) {
      let (a, b) = (xs.at(k) + sw / 2, xs.at(k + 1) - sw / 2)
      line((a + .1, sy), (b - .1, sy), stroke: (
        paint: fam.untracked,
        thickness: 0.9pt,
        dash: "dashed",
      ))
      content(((a + b) / 2, sy + .3), text(size: 12pt, fill: fam.untracked)[$≐$])
    }
    // Consistency and branch between consecutive gadgets.
    for k in range(xs.len() - 1) {
      let (a, b) = (xs.at(k) + gw / 2, xs.at(k + 1) - gw / 2)
      line((a + .1, gy + .3), (b - .1, gy + .3), ..arrow(fam.consistency))
      content(((a + b) / 2, gy + .62), text(
        size: 12pt,
        fill: fam.consistency,
      )[$Sigma^#(k + 1) _"out" ≐ Sigma^#(k + 2) _"in"$])
      line((a + .1, gy - .35), (b - .1, gy - .35), ..arrow(fam.branch))
      content(((a + b) / 2, gy - .68), text(
        size: 12pt,
        fill: fam.branch,
      )[next = addr])
    }
    // The last gadget's output state is the chain's final state, Σ_⊤.
    let (tw, th) = (1.3, 1.0)
    let tx = xs.last() + gw / 2 + 2.6 + tw / 2
    rect((tx - tw / 2, gy - th / 2), (tx + tw / 2, gy + th / 2), ..diag-rect)
    content((tx, gy), text(size: 15pt)[$Sigma_top$])
    let (a, b) = (xs.last() + gw / 2, tx - tw / 2)
    line((a + .1, gy + .3), (b - .1, gy + .3), ..arrow(fam.consistency))
    content(((a + b) / 2, gy + .62), text(
      size: 12pt,
      fill: fam.consistency,
    )[$Sigma^#xs.len() _"out" ≐ Sigma_top$])
    // Pre on the chain's initial state, post on Σ_⊤.
    let lx = xs.first() - gw / 2 - 1.1
    line((lx - .9, gy), (xs.first() - gw / 2 - .75, gy), ..arrow(fam.spec))
    content((lx - 1.0, gy), anchor: "east", text(size: 13pt, fill: fam.spec)[
      #famtag(fam.spec)[pre]\ `rsp` $=$ #raw(ex-rsp.slice(0, 6) + "…")
    ])
    line((tx, gy - th / 2 - 1.0), (tx, gy - th / 2 - .1), ..arrow(fam.spec))
    content((tx, gy - th / 2 - 1.15), anchor: "north", text(
      size: 13pt,
      fill: fam.spec,
    )[#famtag(fam.spec)[post] `rdi` #sym.arrow `"/bin/sh"`])
  })
  #v(1fr)
  #align(center, fig)
  #v(1fr)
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

    famtag(fam.untracked)[untracked],
    [$Theta^k_"out" ≐ Theta^(k+1)_"in"$: spec steps in sequence],
    [], [],
  ))
  #v(.2em)
  #align(
    center,
    diag-label[Spec inputs are free: only a step's #emph[outputs] constrain its gadget],
  )
]

#cols-slide(title: [Chain model: a satisfiable candidate], columns: (
  1.15fr,
  1fr,
))[
  #speaker-note(time: 0.2)[
    "Zooming in on the first step. It sets `RAX` to 0x3b and `RSI` to 0, and we're trying `pop rax; pop rsi; ret`."

    "From the encoding slide, the gadget reads all three values from memory at `rsp`. So semantics just says those stack slots hold 0x3b and 0, and branch says the third holds the next gadget's address."

    "The solver picks those bytes. That's SAT."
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
  #v(.4em)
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
    "And here's how the model rules out bad choices. Same step, the other candidate from its pool: `pop rax; mov rsi, rdi; ret`."

    "Say the precondition also fixes `rdi` to 0x1000, from the crash state. The step needs `rsi` to be 0, but the gadget copies `rdi` into it, so no choice of bytes will help."

    "The UNSAT core names only the precondition and this pairing. This gadget was candidate a-one-two, so the conflict clause is just not a-one-two: added to the SAT problem, it's never selected for this step again, and the next model has to use a-one-one."
  ]
  #set text(size: 18pt)
  #set align(horizon)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 1em,
    align: top,
    [#stress[Step $s_1$] #muted[(spec)] \
      #scale(125%, reflow: true, origin: left, step-code(ex-ops.slice(0, 2)))],
    [#stress[Gadget $g'_1$] #muted[(candidate)] \
      #scale(125%, reflow: true, origin: left, diag-gadget(
        [`pop rax`],
        ([`mov rsi, rdi`], diag.highlight),
        [`ret`],
      ))],
  )
  #v(.4em)
  - #famtag(fam.spec)[pre]: $Sigma^1_"in" [mono("rdi")] = mono("0x1000")$ #muted[(say, from the crash)]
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
    grayed(text-size: 18pt)[conflict clause: $not a_(1,2)$],
    diag-label[$g'_1$ is candidate $a_(1,2)$: SAT never selects it for $s_1$ again],
  ))
]

#cols-slide(title: [The synthesised chain], columns: (1fr, 1.1fr))[
  #speaker-note(time: 0.4)[
    "Put the three steps together and the solver's model is the whole payload."

    "Here it is, from the pinned `rsp` up. `g1` pops 0x3b and 0, then returns into `g2`. `g2` pops 0 into `rdx` and a pointer into `rdi`, then returns into the syscall."

    "And the pointer: the postcondition wants `rdi` to point at `/bin/sh`, so the solver wrote the string into the payload itself, at `rsp` plus 0x30, and aimed `rdi` there."

    "That's three gadgets, where Part 1's chain used seven. But only because we told it where the buffer is. Part 1's chain stored the string at a fixed address precisely because it didn't assume that."

    "Which raises the question: what does the attacker actually control?"
  ]
  #set text(size: 17pt)
  - The SAT model #emph[is] the payload
  - Three gadgets, one per step
    - Part 1’s chain: seven
  - The solver #stress[placed] `"/bin/sh"` in the payload, and pointed `rdi` at it
    - Only possible because #famtag(fam.spec)[pre] pins `rsp`: the buffer's location is #stress[known]
][
  #let ptr = fam.branch
  #let dat = fam.semantics
  #let str-c = fam.spec
  #align(center + horizon, stack(
    spacing: 1em,
    stack-fig(w: 3.8, (
      ([rsp], [0x3b], dat, [$g_1$: `rax`]),
      ([+0x08], [0x0], dat, [$g_1$: `rsi`]),
      ([+0x10], [addr($g_2$)], ptr, [$g_1$: next]),
      ([+0x18], [0x0], dat, [$g_2$: `rdx`]),
      ([+0x20], [rsp+0x30], str-c, [$g_2$: `rdi`]),
      ([+0x28], [addr($g_3$)], ptr, [$g_2$: next]),
      ([+0x30], [`"/bin/sh\0"`], str-c, [#famtag(fam.spec)[post]]),
    )),
    diag-label[`rsp` $=$ #raw(ex-rsp), from the #famtag(fam.spec)[pre]],
  ))
]

#cols-slide(title: [User-Configurable Constraints], columns: (1fr, 1.55fr))[
  #speaker-note(time: 0.4)[
    "So the model's initial memory is the payload. In our example, the solver could point `rdi` into the payload because we pinned `rsp`. But where is that memory, really?"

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

    "It can't use complex gadgets or express complex specs, and the spec fixes the order of operations. Every gadget has to implement a step, so there are no setup gadgets: Part 1's chain, which stores the string before setting the registers, isn't something `crackers` can produce from our spec. And it still needs downsampling."

    "And under Paper 2's stricter benchmark, only 141 of the 347 chains `crackers` generated on x64 facefeed actually verified. That's what led to Paper 2."
  ]
  - Evaluation setup does not hold to real-world constraints!
    - Difficult to fairly evaluate against tools that by construction uphold these constraints (e.g. `angrop` and `exrop`)
  - `crackers` improves performance over SMT-based before/after synthesis, but has several issues
    - Does not admit more complex gadgets
    - Does not admit more complex specifications
    - Imposes arbitrary order on chain operations
      - One gadget per step: no "setup" gadgets, e.g. Part 1’s chain storing `"/bin/sh"` first
    - Allows larger gadget library, but still requires downsampling
]
