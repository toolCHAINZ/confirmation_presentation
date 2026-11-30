#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox
#import "@preview/cetz:0.3.4" as cetz
#import "@preview/fletcher:0.5.8" as fletcher
#import "../ratings.typ": *

#title-slide[`simulacrop`#footnote[Name subject to revision]: Goal-directed Synthesis #speaker-note(time: 0.1)[
    - Paper 2: goal-directed synthesis. The name may still change.
  ]]

#cols-slide(title: "Background")[
  #speaker-note(time: 0.25)[
    - In January 2026 Zeng et al. published Ropbot. It beats every other tool, including `crackers`, scales to millions of gadgets and supports many architectures.
    - It also gives the field useful terminology, which I adopt.
  ]
  - In January 2026, Zeng et al published Ropbot @zeng2026ropbot
    - State-of-the-art: handily beats all other tools, including `crackers` in benchmarks
    - Scales to millions of gadgets
    - Supports many architectures
  - Ropbot defines helpful terminology for CR synthesis, which we adopt
][
  // Same scores as the Ropbot slide in 02-goals.
  #align(center + horizon, rating(
    none,
    spec: 3,
    flex: 4,
    scale: 4.2,
    size: 5cm,
  ))
]

#cols-slide(title: "Background: Ropbot Patches", columns: (1fr, 1.2fr))[
  #speaker-note(time: 0.25)[
    - Ropbot requires each gadget to move the stack pointer by a fixed amount.
    - The memory between the initial and final stack pointer is the gadget's patch. Its branch target must come from the patch, and its stack-relative accesses must stay inside it.
    - Such a gadget is a ROP Block. Walk `pop rax; ret`: the value for `rax` at `sp`, the next PC at `sp + 8`, the next patch from `sp + 16`.
  ]
  - Gadgets are required to increment the stack pointer by a fixed amount
  - The RAM between $"sp"_"initial"$ and $"sp"_"final"$ is a gadget's #stress[Patch]
  - A gadget must derive its branch destination from its Patch
  - A gadget must only make stack-relative accesses #stress[inside] its patch
  - Such a gadget is a #stress[ROP Block]
][
  #align(center + horizon, stack(
    spacing: 1em,
    // Abstract Ropbot patch for `pop rax; ret`: a register value and the branch
    // destination at fixed offsets from sp; the next patch starts at sp + 16.
    cetz.canvas(length: 1.55cm, {
      import cetz.draw: *
      let (w, h) = (3.2, 1)
      let cell(i, body, fill: diag.fill, stroke: diag.stroke) = {
        rect(
          (0, -i * h),
          (w, -(i + 1) * h),
          fill: fill,
          stroke: stroke,
          radius: diag.radius,
        )
        content((w / 2, -(i + .5) * h), text(size: 15pt, body))
      }
      cell(0)[value for `rax`]
      cell(
        1,
        fill: diag.highlight,
        stroke: diag.stroke.thickness + ox.accent,
      )[next PC]
      cell(
        2,
        fill: none,
        stroke: (paint: diag.label, thickness: .6pt, dash: "dashed"),
        text(fill: diag.label)[next patch …],
      )

      // Offsets from sp.
      for (i, lbl) in ((0, $"sp"$), (1, $"sp" + 8$), (2, $"sp" + 16$)) {
        content((-.2, -i * h), anchor: "east", text(
          size: 14pt,
          fill: diag.label,
          lbl,
        ))
      }

      // Patch extent.
      let bx = -2.25
      line(
        (bx + .12, 0),
        (bx, 0),
        (bx, -2 * h),
        (bx + .12, -2 * h),
        stroke: diag.group,
      )
      content((bx - .15, -h), anchor: "east", text(
        size: 15pt,
        fill: diag.group-label,
      )[patch])

      // The gadget, reading each cell.
      let gx = w + 1.2
      rect((gx, -.1), (gx + 2, -2 * h + .1), ..diag-rect)
      for (i, ins) in ((0, `pop rax`), (1, `ret`)) {
        content((gx + .3, -(i + .5) * h), anchor: "west", text(size: 15pt, ins))
        line(
          (gx, -(i + .5) * h),
          (w + .08, -(i + .5) * h),
          stroke: diag.stroke,
          mark: diag.mark,
        )
      }
    }),
    diag-label[A ROP Block's patch: a register value and the branch\ destination at fixed offsets from the stack pointer],
  ))
]

#cols-slide(title: "Background: Ropbot Scalability")[
  #speaker-note(time: 0.25)[
    - Patches keep control flow by construction and allow local reasoning: they're interchangeable.
    - Put two patches side by side in memory and you've run the two gadgets in sequence.
  ]
  - Patches provide several convenient properties:
    - They maintain control-flow by construction
    - They admit local reasoning
      - Patches are #stress[interchangable].
    - Concatenating two patches in space concatenates their chains in time
  #v(.6em)
  #align(center, grayed[$P_g_1 dot P_g_2 => g_1 ; g_2$])
][
  #framed(title: [Patch])[
    Local state for a gadget, contained within the delta of the stack pointer it imposes
  ]
  #framed(title: [ROPBlock])[
    A gadget, or sequence of gadgets, which has a Patch
  ]
]
#cols-slide(title: "Background: Ropbot Synthesis")[
  #speaker-note(time: 0.25)[
    - Ropbot splits synthesis in two: find ROP Blocks, then search a register-setting graph.
    - Nodes say which registers the chain controls; edges are ROP Blocks. A path from 000 to 111 is a chain.
    - Walk the highlighted path: `rbx`, then `rcx`, then `rax`. A block that sets two registers skips a column.
    - It scales well, but specs can only express data movement.
  ]
  - Ropbot decomposes CR synthesis into two sub-problems:
    - Find and construct ROPBlocks
    - Construct register control graph
      - Nodes: encode whether the chain controls the value of a register
      - Edges: ROPBlocks
      - A path from the $(0,0,0)$ node (no-control) to the $(1,1,1)$ node (full-control)
        maps to a valid chain.
  - Scales well, but specifications only support data movement
][
  // Register setting graph for {rax, rbx, rcx}, after ropbot's Fig. 5.
  // Bits are (rax, rbx, rcx); columns are "registers controlled", left to right.
  // Every edge is a ROPBlock; a ROPBlock gives an edge at every state it applies
  // to, but this is a partial graph: only some edges are drawn.
  // The highlighted path is one valid chain, not the only one.
  #let rsg = cetz.canvas(length: 1.2cm, {
    import cetz.draw: *
    let (dx, dy) = (3, 1.7)
    let pos = (
      "000": (0, 0),
      "100": (dx, dy),
      "010": (dx, 0),
      "001": (dx, -dy),
      "110": (2 * dx, dy),
      "011": (2 * dx, 0),
      "101": (2 * dx, -dy),
      "111": (3 * dx, 0),
    )
    let r = 0.38
    let wire = 0.6pt + ox.header.lighten(35%)
    let hl-stroke = 1.4pt + ox.accent
    let hl-mark = (end: ">", fill: ox.accent, scale: 0.7)
    let lbl(body, fill: diag.label) = text(size: 9pt, fill: fill, body)
    let edge(a, b, hl: false) = {
      let (pa, pb) = (pos.at(a), pos.at(b))
      let (vx, vy) = (pb.at(0) - pa.at(0), pb.at(1) - pa.at(1))
      let d = calc.sqrt(vx * vx + vy * vy)
      let (ux, uy) = (vx / d, vy / d)
      line(
        (pa.at(0) + ux * r, pa.at(1) + uy * r),
        (pb.at(0) - ux * (r + .04), pb.at(1) - uy * (r + .04)),
        stroke: if hl { hl-stroke } else { wire },
        mark: if hl { hl-mark } else { diag.mark },
      )
    }
    // A sample of edges; not every state or transition is drawn.
    for (a, b) in (
      ("000", "100"), // pop rax
      ("000", "001"), // pop rcx
      ("100", "110"), // pop rbx
      ("010", "110"), // pop rax
      ("001", "011"), // pop rbx
      ("001", "101"), // pop rax
      ("110", "111"), // pop rcx
      ("101", "111"), // pop rbx
    ) { edge(a, b) }

    // One chain, labelled underneath.
    for (a, b, body) in (
      ("000", "010", [`pop rbx; ret`]),
      ("010", "011", [`pop rcx; ret`]),
      ("011", "111", [`pop rax; ret`]),
    ) {
      edge(a, b, hl: true)
      let m = ((pos.at(a).at(0) + pos.at(b).at(0)) / 2, 0)
      content(m, anchor: "north", padding: .12, lbl(fill: ox.accent, body))
    }

    // A ROPBlock that sets two registers at once skips a column.
    bezier(
      (.12, .36),
      (2 * dx - .29, dy + .25),
      (1, 3),
      (4.5, 3),
      stroke: wire,
      mark: diag.mark,
    )
    content(
      (2.8, 2.5),
      anchor: "south",
      padding: .18,
      lbl[`pop rax; pop rbx; ret`],
    )

    for (name, p) in pos {
      circle(p, radius: r, ..diag-node)
      content(p, text(size: 10pt, font: mono-font, fill: diag.on-node, name))
    }
  })
  #align(center + horizon, stack(
    spacing: 1em,
    rsg,
    diag-label[An example register-setting graph and path for #box[{`rax`, `rbx`, `rcx`}]\ (after Zeng et al., Fig. 5)],
  ))
]

#cols-slide(title: "Background: Ropbot Limitations")[
  #speaker-note(time: 0.25)[
    - Specs are limited to register control.
    - Gadgets with conditional branches are usable, but expensive.
    - Indirect side effects are explicitly not allowed.
  ]
  - Specifications limited to register control
  - Gadgets with conditional branches are usable, but cost lots of compute
  - Explicitly does not admit indirect side-effects
]

#slide(title: "Approach")[
  #speaker-note(time: 0.5)[
    - Expressive power: instead of a graph search, a weakest-precondition algebra over gadgets. A spec can ask for any computation the algebra can express.
    - Flexibility: track side effects through the algebra and require them resolved.
    - Track patch-ness of the chain as it's built: single gadgets may break patch rules, the finished chain may not.
    - And allow conditional branches by joining paths that reconverge.
  ]
  - Can we improve expressive power?
    - Instead of a graph search, define a weakest-precondition algebra over gadgets
    - A spec can require any computation the algebra can express and transform
  - Can we improve flexibility?
    - Track side-effects through the algebra and require they be resolved
    - Track "Patch-ness" of in-progress chains and enforce it before conclusion
      - Individual gadgets can violate Patch rules
      - Final chain cannot
    - Allow conditional-branches by unifying re-convergent paths
]

#cols-slide(title: "Two algorithms", columns: (2fr, 3fr))[
  #speaker-note(time: 0.25)[
    - My current work comes in two parts.
    - A linear algorithm: handles side effects, expresses computations, scales to millions of gadgets. Example: the `execve` call.
    - A guarded algorithm builds guarded behaviour from linear pieces. Example: if we're root, spawn a shell; otherwise exit.
  ]
  - My current work, in two parts
    - A  #stress[linear] CR algorithm
      - Handles side-effects
      - Expresses computations
      - Scales to millions of gadgets
    - A #stress[guarded] CR algorithm
      - Builds guarded behavior from linear pieces
][
  #grayed(text-size: 18pt)[
    A #stress[linear] specification
    ```c
    execve("/bin/sh\x00", NUL, NUL);
    ```

  ]
  #grayed(text-size: 18pt)[
    A #stress[guarded] specification
    ```c
    if (geteuid() == 0){
      // we are root
      execve("/bin/sh\x00", NUL, NUL);
    } else {
      // bail
      exit(0);
    }
    ```
  ]

]

#slide(title: "Timeline")[
  #speaker-note(time: 0.25)[
    - P-Code analysis work from July 2025, synthesis from January 2026, MVP in May.
    - Rejected at IEEE S&P '27 and USENIX Security '27. The reviews were specific and constructive.
    - Revising now; the target is USENIX WOOT '27 around December.
  ]
  #align(center + horizon, box(width: 87%, timeline(
    tl-point[July 2025][Began P-Code Analysis Work],
    tl-point[January 2026][Began Synthesis Algorithm Work],
    tl-point[May 2026][MVP completed],
    tl-point[June 2026][Submission to IEEE S&P 2027 (rejected)],
    tl-range[July][August 2026][Revisions],
    tl-point[August 2026][Submission to USENIX Security '27 (rejected)],
    tl-range[October 2026][Present][Revisions],
    tl-point(future: true)[\~December 2026][Submission to USENIX WOOT 2027],
  )))
]

#focus-slide[Describing Gadgets #speaker-note(time: 0.1)[
    - How `simulacrop` describes gadgets.
  ]]

#cols-slide(title: "Gadget-Finding with CPA", columns: (1.2fr, 1fr))[
  #speaker-note(time: 0.25)[
    - Gadget analysis is a Configurable Program Analysis (Beyer et al.): abstract interpretation over P-Code.
    - Bounded and loop-free, and states are merged when paths reconverge. Simple analyses compose into one compound state.
    - The output is one or more effects, each describing one or more paths. Walk the figure: a linear run, and a branch that reconverges.
  ]
  - Gadget analysis as a #stress[Configurable Program Analysis] (CPA) @beyer2007cpa
    - Abstract interpretation over P-Code
    - Bounded and loop-free; states are #stress[merged] when paths reconverge
    - Composes simple analyses into one #stress[compound state]
  - Output: one or more effects $Phi$, each describing one or more _paths_
][
  // Abstract CFG: a function body (muted) with two gadget regions found at the
  // bottom: a plain linear run, and a branch whose arms reconverge (joined, ⊔).
  #let cfg = fletcher.diagram(
    spacing: (1.4em, 1.1em),
    edge-stroke: 0.5pt + ox.rule.darken(20%),
    node-corner-radius: diag.radius,
    {
      let blk(pos, name, body: [], hl: none) = fletcher.node(
        pos,
        text(size: 11pt, fill: ox.accent, body),
        name: name,
        width: 2.2em,
        height: 1.1em,
        fill: if hl == "g" { diag.highlight } else if hl == "l" {
          diag.fill
        } else { ox.bg },
        stroke: if hl == "g" { diag.stroke.thickness + ox.accent } else if hl
          == "l" { diag.stroke } else { 0.5pt + ox.rule.darken(20%) },
      )
      let e(a, b, ..args) = fletcher.edge(a, b, "-|>", ..args)
      let on = (stroke: diag.stroke.thickness + ox.accent)
      let lin = (stroke: diag.stroke)

      // Function body.
      blk((1, 0), <f0>)
      blk((0, 1), <f1>)
      blk((2, 1), <f2>)
      blk((0, 2), <f3>)
      blk((2, 2), <f4>)
      blk((1, 3), <f5>)
      e(<f0>, <f1>)
      e(<f0>, <f2>)
      e(<f1>, <f3>)
      e(<f2>, <f4>)
      e(<f3>, <f5>)
      e(<f4>, <f5>)

      // Linear gadget.
      blk((0, 4), <l0>, hl: "l")
      blk((0, 5), <l1>, hl: "l")
      e(<f5>, <l0>)
      e(<l0>, <l1>, ..lin)

      // Converging gadget: branch, two arms, join.
      blk((2, 4), <g0>, hl: "g")
      blk((1.5, 5), <g1>, hl: "g")
      blk((2.5, 5), <g2>, hl: "g")
      blk((2, 6), <g3>, hl: "g", body: $union.sq$)
      e(<f5>, <g0>)
      e(
        <g0>,
        <g1>,
        ..on,
        label: text(size: 10pt, fill: ox.accent)[$sigma_1$],
        label-side: right,
      )
      e(
        <g0>,
        <g2>,
        ..on,
        label: text(size: 10pt, fill: ox.accent)[$sigma_2$],
        label-side: left,
      )
      e(<g1>, <g3>, ..on)
      e(<g2>, <g3>, ..on)

      fletcher.node(
        enclose: (<l0>, <l1>),
        stroke: (paint: ox.header, thickness: .6pt, dash: "dashed"),
        fill: none,
        inset: .45em,
      )
      fletcher.node(
        enclose: (<g0>, <g1>, <g2>, <g3>),
        stroke: diag.group,
        fill: none,
        inset: .45em,
      )

      // Exits: one effect summary each.
      fletcher.node(
        (0, 6),
        text(size: 12pt, fill: ox.header)[$Phi_"lin"$],
        name: <pl>,
        stroke: none,
        fill: none,
      )
      fletcher.node(
        (2, 7),
        text(size: 12pt, fill: ox.accent)[$Phi$],
        name: <pg>,
        stroke: none,
        fill: none,
      )
      e(<l1>, <pl>, ..lin)
      e(<g3>, <pg>, ..on)
    },
  )
  #align(center + horizon, stack(
    spacing: .9em,
    cfg,
    diag-label[The analysis finds #text(fill: ox.header)[linear] runs #emph[and]\ #text(fill: ox.accent)[reconverging] branches, joining their states ($union.sq$)],
  ))
]

#cols-slide(title: [SpIL: an IL for Gadget Semantics], columns: (1.2fr, 1fr))[
  #speaker-note(time: 0.5)[
    - SpIL: bit-vector ASTs of P-Code operations, with the same semantics as the SMT encoding.
    - Values are over the entry state: a varnode on entry, stack data at `rsp + k`, constants, and binds that SMT solves later.
    - Locations are direct (a varnode) or indirect (through a pointer value). Walk `pop rax; ret`: `rax` from the stack, `rsp` up 16.
  ]
  - #stress[SimulacROP P-Code IL (SpIL)]: bitvector ASTs of P-Code operations
  - Describes a gadget's effect on memory via the same semantics as our P-Code #sym.arrow SMT encoding
  - State expressed in terms of $Sigma_0$
    - $"Entry"(n)$: varnode $n$ on entry
    - $"Offset"(mono("rsp"), k_n)$: stack data of width $n$ at $mono("rsp") + k$
    - Constants; $"Bind"_i$, solved by SMT
  - Locations $ell$: $"Direct"(n)$ or $"Indirect"(v)$

][
  #set text(size: 16pt)
  #align(center + horizon, stack(
    spacing: 1em,
    scale(140%, reflow: true, diag-gadget([`pop rax`], [`ret`])),
    $
      Phi = { & "Direct"(mono("rax")) |-> "Offset"(mono("rsp"), 0) \
              & "Direct"(mono("rsp")) |-> "Entry"(mono("rsp")) + 16
                }
    $,
    diag-label[An effect set $Phi$: each target $ell$ mapped to a SpIL value],
  ))
]

// Hasse diagram of a flat join-semilattice: ⊤ over a row of incomparable elements.
// Each element is (body, caption); `gap` inserts an ellipsis column before index `dots`.
#let flat-lattice(elems, gap: none, width: 15, hl: ()) = cetz.canvas(
  length: 1cm,
  {
    import cetz.draw: *
    let n = elems.len() + if gap != none { 1 } else { 0 }
    let dx = width / n
    let xs = range(n).map(i => (i + 0.5) * dx)
    let (ty, by, bh) = (2.6, 0, 0.75)
    let k = 0
    for (i, x) in xs.enumerate() {
      if gap != none and i == gap {
        content((x, by), text(size: 16pt, fill: diag.label)[$dots.c$])
        continue
      }
      let (body, caption) = elems.at(k)
      k += 1
      let stroke = if k - 1 in hl { diag.group } else {
        0.6pt + ox.header.lighten(45%)
      }
      line((x, by + bh / 2), (width / 2, ty), stroke: stroke)
      let bw = dx - 0.3
      rect(
        (x - bw / 2, by - bh / 2),
        (x + bw / 2, by + bh / 2),
        ..diag-rect,
        fill: if k - 1 in hl { diag.highlight } else { diag.fill },
      )
      content((x, by), text(size: 13pt, body))
      content((x, by - bh / 2 - 0.4), diag-label(text(size: 11pt, caption)))
    }
    circle((width / 2, ty), radius: 0.42, ..diag-node)
    content((width / 2, ty), text(size: 18pt, fill: diag.on-node)[$top$])
    content(
      (width / 2 + 0.6, ty),
      anchor: "west",
      diag-label[unknown / several],
    )
  },
)

#cols-slide(title: [Location lattice], columns: (1fr, 1.4fr))[
  #speaker-note(time: 0.25)[
    - Part one of the compound state: where is control?
    - A concrete address in the gadget, an indirect branch through a varnode, or a computed branch where we also know the target value.
    - The lattice is flat: two different locations join to top.
  ]
  - Compound state, part one: #stress[where] is control?
  - Three kinds of location
    - #stress[Const]: a concrete address inside the gadget
    - #stress[Indirect]$(n)$: a branch through varnode $n$
    - #stress[Computed]$(n, v)$: the same, with known SpIL target $v$
  - Flat: distinct locations join to $top$
][
  #align(center + horizon, flat-lattice(
    (
      ([`0x401a2c`], [Const]),
      ([`RIP`], [Indirect]),
      ([$"Offset"(mono("rsp"), 0)$], [Computed]),
      ([$"Offset"(mono("rsp"), 8)$], [Computed]),
    ),
    width: 16,
    hl: (2,),
  ))
  #align(center, diag-label[
    Computed locations shown by their target $v$. \
    $"Computed"(n, v)$ refines $"Indirect"(n)$, but they still join to $top$
  ])
]

#cols-slide(title: [Value lattice], columns: (1fr, 1fr))[
  #speaker-note(time: 0.25)[
    - Part two: what does each varnode hold? Elements are SpIL expressions.
    - Also flat: two equal values join to themselves, anything else to top, and a write on only one path is top too.
    - Joins lose precision, never soundness: a top value can't satisfy any requirement.
  ]
  - Compound state, part two: #stress[what] does each varnode hold?
  - Elements are SpIL expressions
  - Flat: $v_1 union.sq v_2 = v_1$ if $v_1 = v_2$, else $top$
    - A write on only one path is also $top$
  - Joins lose precision, never soundness
    - $top$ values cannot satisfy any semantic requirements
][
  #align(center + horizon, flat-lattice(
    (
      ([$1$], [Const]),
      ([$"Entry"(mono("rdx"))$], [Entry]),
      ([$"Entry"(mono("rsp")) + 16$], [BinOp]),
    ),
    gap: 3,
    hl: (0, 1),
  ))
]

// The CPA run on two small gadgets: abstract states (location ℓ, values) on
// the CFG edges. Left: paths reconverge at a matching location and join.
// Right: the guard gadget's two exits have different locations, so no join.
#let cpa-cfg(body) = fletcher.diagram(
  ..diag-fletcher,
  spacing: (1.2em, 1.5em),
  edge-stroke: diag.stroke,
  body,
)
#let blk(pos, name, ..lines) = fletcher.node(
  pos,
  align(left, text(size: 13pt, stack(spacing: .3em, ..lines.pos()))),
  name: name,
  inset: .5em,
)
#let st(body) = text(size: 11pt, body)
#let exit-node(pos, name, c, body, inset: .7em) = fletcher.node(
  pos,
  {
    set par(leading: .7em)
    text(size: 12pt, body)
  },
  name: name,
  fill: c.lighten(88%),
  stroke: 0.6pt + c,
  inset: inset,
)
#let ex(a, b, ..args) = fletcher.edge(a, b, "-|>", ..args)
#let comp(v) = $"Computed"(mono("RIP"), #v)$
#let off(k) = $"Offset"(mono("rsp"), #k)$
#let ins(addr, code) = [#text(fill: diag.label, raw(addr)) #h(.4em) #code]
#let ram(a) = $mono("ram")[mono(#a)]$

#cols-slide(
  title: [Gadget analysis with the compound state],
  columns: (1.1fr, 1fr),
  gutter: 1.5em,
)[
  #speaker-note(time: 0.75)[
    - Left: the branch around `mov rdx, 1` reconverges at `pop rdi; ret`. The paths join: `rsi` is known, `rdx` becomes top, and control comes from the stack.
    - Right: one exit is `jmp rax`, the other `ret`. The locations differ, so they stay separate as two effects.
    - Two controllable exits like that make a guard gadget. That's the key to guarded synthesis later.
  ]
  #align(center, stress[Paths reconverge: join])
  #v(.4em)
  #align(center, cpa-cfg({
    // Fake but consistent x64 addresses: L = 0x40100f.
    blk(
      (0, 0),
      <a0>,
      ins("401000", `mov rsi, rbx`),
      ins("401003", `test rcx, rcx`),
      ins("401006", `jz 40100f`),
    )
    blk((1, 1), <a1>, ins("401008", `mov rdx, 1`))
    blk((0, 2), <a2>, ins("40100f", `pop rdi`), ins("401010", `ret`))
    ex(
      <a0>,
      <a1>,
      label: st[
        $ell = #ram("0x401008")$ \
        $mono("rsi") |-> "Entry"(mono("rbx"))$ \
        $mono("rdx") |-> "Entry"(mono("rdx"))$
      ],
      label-side: left,
      label-pos: 0.6,
      label-sep: .6em,
    )
    ex(
      <a0>,
      <a2>,
      label: st[
        $ell = #ram("0x40100f")$ \
        $mono("rsi") |-> "Entry"(mono("rbx"))$ \
        $mono("rdx") |-> "Entry"(mono("rdx"))$
      ],
      label-side: right,
      label-sep: .6em,
    )
    ex(
      <a1>,
      <a2>,
      label: st[
        $ell = #ram("0x40100f")$ \
        $mono("rsi") |-> "Entry"(mono("rbx"))$ \
        $mono("rdx") |-> 1$
      ],
      label-side: left,
      label-pos: 0.3,
      label-sep: .6em,
    )
    exit-node((0, 3), <a3>, ox.success)[
      $ell = #comp(off(8))$ \
      $Phi = {mono("rdi") |-> #off(0), med mono("rsi") |-> "Entry"(mono("rbx")),$ \
      $mono("rdx") |-> top, med mono("rsp") |-> "Entry"(mono("rsp")) + 16}$
    ]
    ex(<a2>, <a3>)
  }))
][
  #align(center, stress[Exits differ: two effects])
  #v(.4em)
  #align(center, fletcher.diagram(
    ..diag-fletcher,
    spacing: (1em, 2.2em),
    edge-stroke: diag.stroke,
    {
      blk((0.5, 0), <b0>, [`test rcx, rcx`], [`jz L`])
      blk((0, 1), <b1>, [`jmp rax`])
      blk((1, 1), <b2>, [`L: ret`])
      ex(
        <b0>,
        <b1>,
        label: st[$mono("rcx") != 0$],
        label-side: right,
        label-sep: .5em,
      )
      ex(
        <b0>,
        <b2>,
        label: st[$mono("rcx") = 0$],
        label-side: left,
        label-sep: .5em,
      )
      let exit-lbl(phi, v) = align(center, text(
        size: 11pt,
      )[#phi \ $ell = #comp(v)$])
      exit-node((0, 2), <b3>, ox.header, inset: .5em, exit-lbl(
        $Phi_1$,
        $"Entry"(mono("rax"))$,
      ))
      exit-node((1, 2), <b4>, ox.header, inset: .5em, exit-lbl($Phi_2$, off(0)))
      ex(<b1>, <b3>)
      ex(<b2>, <b4>)
    },
  ))
  #v(.6em)
  #align(
    center,
    diag-label[Different $ell$: kept apart.\ Two controllable exits make a #stress[guard gadget]],
  )
]

#cols-slide(title: [Multi-path gadgets for free], columns: (
  1.3fr,
  1fr,
))[
  #speaker-note(time: 0.25)[
    - Earlier tools pay for multi-block gadgets: symbolic execution explodes in paths, or every path becomes its own gadget.
    - This is a meet-over-all-paths analysis: reconverging paths are joined, and disagreeing writes become top.
    - So a multi-block gadget gets one effect set.
  ]
  - Prior multi-block support comes at a cost
    - Symbolic execution: path explosion
    - Path conditions: a gadget per path
  - A #stress[meet-over-all-paths] analysis: reconverging paths are #stress[joined]
    - Disagreeing writes become $top$: a sound over-approximation
  - A multi-block gadget has #stress[one] effect set $Phi$
][
  #align(center + horizon, scale(160%, reflow: true, stack(
    spacing: 1em,
    diag-gadget(
      [`test rcx, rcx`],
      [`jz L`],
      ([`mov rdx, 1`], diag.highlight),
      [`L: pop rdi`],
      [`ret`],
    ),
    diag-label[$mono("rdi") |-> "Offset"(mono("rsp"), 0)$\ $mono("rdx") |-> top$],
  )))
]

#focus-slide[Synthesising #super[(Linear)] Chains #speaker-note(time: 0.1)[
    - Synthesis, linear case first.
  ]]

#cols-slide(title: [Effects and goals])[
  #speaker-note(time: 0.5)[
    - Effects describe what a gadget does. The CPA produces them, and they compose by concatenation.
    - Goals prescribe what a chain must achieve. The user writes them as the spec, and they compose by merging, which can fail.
    - Examples: a constant, a computation, and preservation. Unlike a `crackers` reference program, there's no fixed order or length.
  ]
  #stress[Effects] $ell |-> v$ #muted[(descriptive)]
  - What a gadget #emph[does], over its entry state
  - Produced by the CPA
  - Compose by #stress[concat] $Phi_1 ; Phi_2$
][
  #stress[Goals] $ell := v$ #muted[(prescriptive)]
  - What a chain #emph[must achieve]
  - Written by the user: the specification
  - Compose by #stress[merge] $G_1 union.sq G_2$ (may fail: $bot$)
][
  #set text(size: 16pt)
  #v(1em)
  $mono("rax") := 40$ #h(.4em) #muted[constant]

  $mono("rax") := "Entry"(mono("rbx")) + 5$ #h(.4em) #muted[computation]

  $mono("rax") := "Entry"(mono("rax"))$ #h(.4em) #muted[preservation (trivial)]

  #v(.6em)
  #grayed(
    text-size: 18pt,
  )[No enforced order or length, unlike a `crackers` reference program]
]

#cols-slide(title: [Patches in simulacrop], columns: (1fr, 1fr))[
  #speaker-note(time: 0.25)[
    - Borrowed from Ropbot: each step advances the chain by a fixed size, its patch, and branch targets come only from inside the patch.
    - Changed: the chain runs on a virtual PC that needn't be the stack pointer; patches hold SpIL equality assertions; and the patch rules apply to the finished chain, not each gadget.
  ]
  #set text(size: 18pt)
  #stress[Borrowed from Ropbot] @zeng2026ropbot
  - Each step advances the chain by a fixed $n$: its #stress[patch]
  - Branch destinations come only from inside the patch
  #v(.4em)
  #stress[Changed]
  - Chain runs on a #stress[virtual PC] (vPC), not required to be the stack pointer
  - Patches hold #stress[SpIL equality assertions]
  - Patch rules apply to the #stress[finished chain], not to each gadget
][
  #align(center + horizon, stack(
    spacing: 1em,
    image("../figures/basic-constraints.pdf", width: 100%),
    diag-label[A simulacrop patch: constraints at fixed offsets from vPC,\ including where the next PC is read from],
  ))
]

#cols-slide(title: [Patch encoding], columns: (1fr, 1fr))[
  #speaker-note(time: 0.5)[
    - A patch records how gadgets' effects meet the goals: its size, first gadget, constraints and destination.
    - Constraints are equalities over values rooted in the patch bytes. Conflicts are found syntactically by byte range, and semantically with SMT.
    - Walk the figure: the bytes are only chosen at the end, by SMT.
  ]
  #set text(size: 18pt)
  - #stress[A patch records how gadgets' SpIL effects fulfil SpIL goals]
  - Patch $p = (n, a, C, d)$: size, first gadget, constraints, destination as SpIL value
  - $C$: equalities over SpIL values rooted in patch bytes
    - Constraints generated during search
    - Conflicts found syntactically, by byte range and semantically via SMT
  - Bytes chosen only at the end, by SMT
][
  #align(center + horizon, image("../figures/patch-encoding.pdf", height: 100%))
]

#cols-slide(title: [Matching an effect against a goal], columns: (1.6fr, 1fr))[
  #speaker-note(time: 0.75)[
    - Matching an effect against goals gives the residual goals that must hold before the gadget runs: a weakest precondition over SpIL.
    - Per goal: untouched locations pass through; a written location must equal the goal value, rewritten over the entry state; a top write rejects the gadget.
    - Example: `mov rax, rbx; pop rdi; ret`. `rax` := 40 becomes `rbx` := 40, `rdi` := 0 becomes a patch constraint on the stack, and `rsi` := 7 passes through.
  ]
  - $"match"(Phi, G)$: the #stress[residual] goals $G'$ that must hold #emph[before] the gadget runs
    - A weakest precondition, computed over SpIL
  - Per goal $ell := v$:
    - $ell$ untouched by $Phi$: the goal passes through
    - $Phi$ writes $ell |-> e$: require $e = v$, rewritten over the entry state
    - $Phi$ writes $ell |-> top$: $bot$, gadget rejected
  - Residuals merge with $union.sq$; conflicts give $bot$
][
  #set text(size: 16pt)
  #align(center + horizon, stack(
    spacing: .9em,
    scale(130%, reflow: true, diag-gadget(
      [`mov rax, rbx`],
      [`pop rdi`],
      [`ret`],
    )),
    $G = {mono("rax") := 40, med mono("rdi") := 0, med mono("rsi") := 7}$,
    sym.arrow.b,
    $G' = {mono("rbx") := 40, med mono("rsi") := 7}$,
    diag-label[plus the patch constraint $"Offset"(mono("rsp"), 0) = 0$],
  ))
]




#cols-slide(title: [Indirect side-effects])[
  #speaker-note(time: 0.25)[
    - Gadgets often touch memory incidentally. Earlier tools discard those gadgets or slow down a lot.
    - In SpIL an incidental write is just another effect, and matching turns it into patch constraints: the pointer must be controlled and point at legal memory.
    - Example: `mov [rbx+8], rax` leaves `rbx` bound to a value whose `+8` is writable.
  ]
  - Gadgets often read or write memory #emph[incidentally]
    - Prior tools discard them, or slow down when they are included
  - In SpIL, an incidental access is just another effect $"Indirect"(v) |-> dots$
  - Matching turns it into #stress[patch constraints]: its pointer must be a controlled value in legal memory
    - Detected syntactically, resolved by the same residual step
][
  #align(center + horizon, scale(140%, reflow: true, stack(
    spacing: 1em,
    diag-gadget(([`mov [rbx+8], rax`], diag.highlight), [`pop rdi`], [`ret`]),
    diag-label[$"Indirect"(mono("rbx") + 8) |-> "Entry"(mono("rax"))$],
    sym.arrow.b,
    diag-label[residual: $mono("rbx") := "Bind"_1$,\ $"Bind"_1 + 8 in$ writable],
  )))
]

#cols-slide(title: [Backwards goal-directed search], columns: (
  1.2fr,
  1.4fr,
))[
  #speaker-note(time: 0.75)[
    - Start from the goal set. For each gadget, take the residual. Stop when the residual is trivial.
    - The search runs backwards, so the first gadget found executes last.
    - States are goal sets, pruned when another state dominates them. SMT is used only to concretise a finished patch.
    - Closest prior work is RiscyROP. Unlike `crackers`, a failed concretisation is simply dropped: nothing is learned from it.
  ]
  - Start from the goal set $G$
  - For each gadget, take the residual $"match"(Phi_gamma, G)$
  - Repeat until the residual is #stress[trivial]
  - First gadget found executes last
  - Closest prior work: RiscyROP @cloosters2022riscyrop
    - Here, states are SpIL goals, pruned by #stress[dominance]
    - SMT only to concretise a finished patch
][
  #align(center + horizon, image("../figures/search-loop.pdf", height: 100%))
]

#focus-slide[Guarded Synthesis #speaker-note(time: 0.1)[
    - Now the branching-time part of the title: guarded chains.
  ]]

#cols-slide(title: [Guarded chains], columns: (1.1fr, 1fr))[
  #speaker-note(time: 0.75)[
    - After Dijkstra's guarded commands: if a predicate over the runtime state holds, run one chain, otherwise the other. Arms are patches and can nest.
    - Use cases: failure handling, like exiting if `mmap` returns -1, and targeting, like a shell only when running as root.
    - No other tool can even express these specs.
    - Four steps: guard prefix, scheduling, padding, merge.
  ]
  - A guarded chain, after Dijkstra's guarded commands:
    $ C_G := "if" f(v) "then" C_1 "else" C_2 $
    - $f(v)$: a predicate over the chain's #emph[runtime] state
    - Arms are patches $p_1, p_2$, and may themselves be guarded
  - Use cases
    - #stress[Failure handling]: `mmap` returns $-1$ #sym.arrow `exit`
    - #stress[Targeting]: `geteuid() == 0` #sym.arrow shell
  - No other tool can #emph[express] these specs
][
  #stress[Algorithm]
  + Synthesise a #stress[guard prefix] ending in a guard gadget
  + #stress[Schedule] prefix and arm patches so no offsets overlap
  + Fill the gaps with #stress[padding] chains, equalising the vPC shift
  + #stress[Merge] both paths into one patch
]

#slide(title: [Guard gadgets])[
  #speaker-note(time: 0.25)[
    - A guard gadget has two controllable exits, chosen by a comparison. The CPA keeps them apart because their locations differ.
    - They're common wherever code dispatches through function pointers. This one is the loop in `__libc_csu_init`, already a favourite in prior work.
    - `jne` either falls through to a `ret` or calls a function pointer read from the patch.
  ]
  - A gadget with #stress[two controllable exits], selected by a comparison
    - The CPA keeps them separate: their locations do not match
  - Common wherever code dispatches through function pointers
    - e.g. the loop in `__libc_csu_init`, already a favourite of prior work @zeng2026ropbot
  #v(.6em)
  #align(center, image("../figures/guarded-gadget.pdf", width: 78%))
  #align(
    center,
    diag-label[`jne` either falls through to a `ret` (z = 1) or calls a function pointer from the patch (z = 0)],
  )
]

#cols-slide(title: [Step 1: the guard prefix], columns: (1.15fr, 1fr))[
  #speaker-note(time: 0.5)[
    - P-Code writes every branch condition as a boolean varnode, so a guard is just another SpIL value.
    - Matching the gadget's guard against the spec's guard yields ordinary data movement.
    - Constrain both exits independently, search for that residual as usual, then append the guard gadget. Also try the negated guard with the arms swapped.
  ]
  #set text(size: 18pt)
  - P-Code writes every branch condition as a boolean guard varnode for `CBRANCH`: just another SpIL value
  - Matching gadget guard $v_gamma$ to spec guard $v$ yields data movement:
    #align(
      center,
    )[$"match"(mono("r1") = 0, mono("r0") = 0) = {mono("r1") := mono("r0")}$]
  - Constrain #emph[both] exits independently:
    #align(center, text(
      size: 15pt,
    )[$R_d = "match"(v_gamma, v) union.sq "constrain"(Phi_1) union.sq "constrain"(Phi_2)$])
  - Search for $R_d$ as usual, then append $gamma$
  - Also try $not v_gamma$ with the arms swapped
][
  #align(center + horizon, stack(
    spacing: 1em,
    image("../figures/divergent-patches.pdf", width: 100%),
    diag-label[The prefix has two paths: shared constraints,\ different destinations and vPC shifts],
  ))
]

#cols-slide(title: [Steps 2–3: scheduling and padding], columns: (1fr, 1.1fr))[
  #speaker-note(time: 0.5)[
    - With the prefix fixed, the shorter path's arm slides right one offset at a time until it no longer overlaps the other path. That check is syntactic.
    - Each gap gets a padding chain that just advances the virtual PC by the gap size. Padding is memoised per size.
  ]
  - Fix the prefix; the shorter path is $p_"min"$, its arm $p_"slide"$
  - The other path and its arm form $p_"maj"$
  - Slide $p_"slide"$ right by $i = 0, 1, dots$
    - Rewrite $"Offset"("vPC", n) -> "Offset"("vPC", n + i)$
    - Stop at the first $i$ with no overlap with $p_"maj"$: a #emph[syntactic] check
  - Fill each gap of size $k$ with a padding chain:
    $ "FrontierSearch"({"vPC" := "vPC" + k}) $
    - Memoised per $k$; skipped after a no-return call
][
  #align(center + horizon, image(
    "../figures/guarded-scheduling.pdf",
    width: 100%,
  ))
]

#slide(title: [Step 4: the guarded patch])[
  #speaker-note(time: 0.25)[
    - Prefix, arms and padding share one region of memory, and both paths are padded to the same length.
    - They never constrain the same offset differently, so one byte string serves either branch.
  ]
  #align(center + horizon, stack(
    spacing: 1.2em,
    image("../figures/guarded-patch.pdf", width: 92%),
    diag-label[Prefix, arms and padding share one region of memory; both paths are padded to the same length and merged.\ The two paths never place conflicting constraints on the same offset, so one byte string serves either branch.],
  ))
]

#cols-slide(title: [What is new in simulacrop?], columns: (2fr, 1fr))[
  #speaker-note(time: 0.25)[
    - Four contributions: the gadget CPA, the algebra over SpIL, the backwards precondition search, and practical guarded synthesis.
    - Built on the CPA framework and Ropbot's patches.
  ]
  #set text(size: 18pt)
  #table(
    columns: (auto, auto),
    stroke: none,
    inset: (x: .5em, y: .45em),
    table.header(stress[Contribution], stress[Addresses]),
    table.hline(stroke: 0.6pt + ox.rule),
    [A #stress[gadget CPA over P-Code]: cheap multi-path gadgets],
    [Branching gadgets are expensive],
    [An #stress[algebra over SpIL]: matching effects against goals],
    [Only-data-movement specs; no indirect side-effects],
    [A backwards #stress[precondition search] over that algebra],
    [Richer specs at Ropbot's scale],
    [Practical synthesis of #stress[guarded] specifications],
    [Specs no tool can express],
  )
][
  #grayed(text-size: 16pt)[
    #align(left)[
      Built on known techniques:
      - The CPA framework @beyer2007cpa
      - Ropbot's patches @zeng2026ropbot
    ]
  ]
]

#slide(title: [Design goals, revisited])[
  #speaker-note(time: 0.5)[
    - Back to the three goals. `crackers` covers part of what others support (no function-call chaining); `simulacrop` covers all of it, plus guarded chains no one else can express.
    - Both avoid binning gadgets and architecture-specific assumptions; only `simulacrop` handles multi-block and guard gadgets.
    - On scale, `crackers` won only on an idealised benchmark; `simulacrop` matches or beats current tools.
  ]
  // ✓ met · ~ partly met · ✗ not met. Columns coloured by paper.
  #let mark(fill, body) = text(size: 1.35em, fill: fill, weight: "bold", body)
  #let yes = mark(ox.success, sym.checkmark)
  #let part = mark(ox.oxsienna)[\~]
  #let no = mark(ox.danger, sym.times)
  #let goal(body) = (
    table.cell(colspan: 3, inset: (top: .7em, bottom: .25em), stress(body)),
  )
  #let row(body, a, b, note: none) = (
    [#body#if note != none [ #text(size: .75em, fill: ox.muted, note)]],
    a,
    b,
  )
  #set text(size: 18pt)
  #align(center + horizon, table(
    columns: (auto, 7em, 7em),
    align: (left + horizon, center + horizon, center + horizon),
    stroke: none,
    inset: (x: .6em, y: .3em),
    table.header(
      [],
      text(font: mono-font, fill: ox.paper1, weight: "medium")[crackers],
      text(font: mono-font, fill: ox.paper2, weight: "medium")[simulacrop],
    ),
    table.hline(stroke: 0.6pt + ox.rule),
    ..goal[1. Greater Expressive Power],
    ..row(
      [Specs other tools support],
      part,
      yes,
      note: [(`crackers`: no function-call chaining)],
    ),
    ..row([Specs no other tool supports], no, yes, note: [(guarded chains)]),
    ..goal[2. Greater Synthesis Flexibility],
    ..row([No semantic binning of gadgets], yes, yes),
    ..row(
      [No fixed gadget shape],
      no,
      yes,
      note: [(multi-block, guard gadgets)],
    ),
    ..row([No architecture-specific assumptions], yes, yes),
    ..goal[3. Without Compromising on Scale],
    ..row(
      [Match or beat existing tools],
      part,
      yes,
      note: [(`crackers`: idealised benchmark)],
    ),
  ))
]

#focus-slide[Evaluation #super[(Linear)] #speaker-note(time: 0.75, check: true)[
    - The results slides aren't in the deck yet (the next page is a placeholder). Numbers from the paper's x64 tables:
    - facefeed, 1022 binaries: `simulacrop` verified 645 of 665 chains with none invalid; Ropbot 637, exrop 357, Arcanist 296, `crackers` 141 of 347.
    - Median chain build 0.1 s against Ropbot's 3.1 s. `mmap`: 31 verified against Ropbot's 21. `execve`: 244 against 242.
    - Other architectures: mipsel 358 vs 287, aarch64 tied at 57, riscv 343 vs 360.
    - Every chain is checked independently by angr with strict memory permissions: verified, invalid or unknown.
  ]]

// Numbers: simulacrop_paper/tables/linear-results-{x64,multiarch}.tex (17 Oct).

// Horizontal bar for a verified/N rate; `n` = verified, `of` = sample count.
#let rate-bar(n, of, fill, width: 9cm) = {
  let f = n / of
  box(width: width, height: .9em, fill: ox.surface, radius: 2pt, align(
    left,
    box(width: f * 100%, height: 100%, fill: fill, radius: 2pt),
  ))
  h(.5em)
  text(size: .85em)[#n / #of]
}
#let tool(c, name) = text(font: mono-font, fill: c, weight: "medium", name)

#cols-slide(title: [Linear benchmark], columns: (1.5fr, 1fr))[
  #set text(size: 18pt)
  - Ropbot's benchmark @zeng2026ropbot: ALLSTAR @allstar2019, 30-min timeout
    - Largely informed by the one we built for `crackers`
  - Tasks:
    - `facefeed`: call with 3 constant args #muted[(all 4 archs)]
    - `mmap`: set 7 registers; `execve`: `system("/bin/sh")`
    - `dup`: `dup(); dup(); system("/bin/sh")`
  - Every chain checked #stress[independently] by angr, with strict memory permissions
  - Only #stress[Verified] chains count as successes
][
  #grayed(text-size: 18pt)[
    #align(left)[
      #text(fill: ox.success)[*Verified*]: angr reaches the goal state \
      #text(fill: ox.danger)[*Invalid*]: wrong end state or illegal access \
      #text(fill: ox.muted)[*Unknown*]: angr cannot execute the chain
    ]
  ]
]

#slide(title: [Linear results: x64])[
  #set text(size: 18pt)
  #let best(body) = text(fill: ox.paper2, weight: "bold", body)
  #let na = muted[--]
  #align(center + horizon, table(
    columns: (auto, auto, 5.5em, 5.5em, 5.5em, 5.5em, 5.5em),
    align: (left + horizon,) + (center + horizon,) * 6,
    stroke: none,
    inset: (x: .5em, y: .45em),
    table.header(
      stress[Task],
      stress[$N$],
      tool(ox.ink)[arcanist],
      tool(ox.paper1)[crackers],
      tool(ox.ink)[exrop],
      tool(ox.ink)[ropbot],
      tool(ox.paper2)[simulacrop],
    ),
    table.hline(stroke: 0.6pt + ox.rule),
    [`facefeed`], [1022], [296], [141], [357], [637], best[645],
    [`mmap`], [65], [0], [0], [4], [21], best[31],
    [`execve`], [272], na, [0], [90], [242], best[244],
    [`dup`], [37], na, na, [21], best[37], [36],
    table.hline(stroke: 0.6pt + ox.rule),
    table.cell(colspan: 2)[#muted[Invalid (`facefeed`)]],
    [82], text(fill: ox.danger)[131], [0], [0], [0],
  ))
  #align(
    center,
    diag-label[Verified chains. `crackers` generated 347 `facefeed` chains, but 131 are invalid under strict memory checks.],
  )
]

#cols-slide(title: [Linear results: time])[
  #align(center, image(
    "../figures/scatter-x64-facefeed-gadget.pdf",
    width: 100%,
  ))
  #align(
    center,
    diag-label[x64 `facefeed`. Gadget collection: median 1.2 s vs. 1.4 s],
  )
][
  #align(center, image(
    "../figures/scatter-x64-facefeed-chain.pdf",
    width: 100%,
  ))
  #align(
    center,
    diag-label[Chain build: median #stress[0.1 s] vs. 3.1 s (\~30×)],
  )
]

#slide(title: [Linear results: other architectures])[
  #set text(size: 18pt)
  #let rb = ox.oxsienna
  #let sc = ox.paper2
  #let row(arch, r, s) = (
    text(font: mono-font)[#arch],
    tool(rb)[ropbot],
    rate-bar(..r, rb),
    [],
    tool(sc)[simulacrop],
    rate-bar(..s, sc),
  )
  #align(center + horizon, grid(
    columns: (auto, auto, auto),
    align: (left + horizon,) * 3,
    column-gutter: 1em,
    row-gutter: .4em,
    ..row([mipsel], (287, 1000), (358, 1000)),
    grid.cell(colspan: 3, v(.1em)),
    ..row([aarch64], (57, 172), (57, 172)),
    grid.cell(colspan: 3, v(.1em)),
    ..row([riscv], (360, 1000), (343, 1000)),
  ))
  #v(.2em)
  #set text(size: 17pt)
  - Same algorithm, no per-architecture code: everything comes from SLEIGH
  - Chain build is faster everywhere; the few mipsel invalids are a #stress[delay-slot] bug in the CPA
  - `crackers` on aarch64: 53 generated, #text(fill: ox.danger)[52 invalid]
]

#focus-slide[Evaluation #super[(Guarded)] #speaker-note(time: 0.75, check: true)[
    - Placeholder too. The honest story: the paper validated each guarded path separately with concrete runs.
    - A reviewer found the hole: on x64, a guard testing 2x = 0 also accepts x = 0x80000000, and per-path runs never try it.
    - Under stricter revalidation, `mmap` and the non-x64 guarded chains held up; most x64 guarded chains did not. Fixing this is the current work.
    - The ropc head-to-head is still to come: it's the only other non-linear synthesiser.
  ]]

// Numbers: simulacrop_paper/tables/guarded-results-{x64,multiarch}.tex (17 Oct);
// "vs. linear" = Ver. guarded / Ver. linear from the linear tables.
// (guarded-relative-results.tex predates the revalidation and is stale.)

#cols-slide(title: [Guarded benchmark], columns: (1.6fr, 1fr))[
  #set text(size: 18pt)
  - New tasks mirroring the linear ones:
    - `g.facefeed`: if `rax == 0` then `facefeed` else `ca11ab1e(0)`
    - `g.mmap`: `mmap`; on $-1$, `exit(1)` #muted[(failure handling)]
    - `g.execve`: shell only if `geteuid() == 0` #muted[(targeting)]
    - `g.dup`: check both `dup2` results
    - `g.dup+root`: plus a root check: #stress[3 nested guards]
  - `g.facefeed` on all 4 architectures; the rest on x64
  - Paper verifier: one angr run #stress[per spec path], return values fixed
    - Misses guard inputs no path exercises; revalidated with a stricter checker
][
  #grayed(text-size: 18pt)[
    #align(left)[
      No other synthesiser in the linear benchmark can #emph[express] these specs.

      Only `simulacrop` is evaluated #muted[(but see `ropc`, next)].
    ]
  ]
]

#slide(title: [Guarded results])[
  #set text(size: 17pt)
  #let bad(body) = text(fill: ox.danger, body)
  #let ok(body) = text(fill: ox.success, weight: "bold", body)
  #align(center + horizon, table(
    columns: (auto, auto, auto, 4em, 4em, 4em, 4em, 5.5em),
    align: (left + horizon,) * 2 + (center + horizon,) * 6,
    stroke: none,
    inset: (x: .5em, y: .38em),
    table.header(
      stress[Task],
      stress[Arch],
      stress[$N$],
      stress[Gen.],
      stress[Ver.],
      stress[Inv.],
      stress[T/O],
      stress[vs. linear],
    ),
    table.hline(stroke: 0.6pt + ox.rule),
    [`g.facefeed`], [x64], [1022], [381], bad[0], bad[358], [13], bad[0%],
    [], [mipsel], [1000], [168], ok[160], [5], [10], [45%],
    [], [aarch64], [172], [9], ok[9], [0], [0], [16%],
    [], [riscv], [1000], [93], ok[74], [1], [20], [22%],
    table.hline(stroke: 0.4pt + ox.rule),
    [`g.mmap`], [x64], [65], [13], ok[13], [0], [1], [42%],
    [`g.execve`], [x64], [87], [64], bad[0], bad[63], [4], bad[0%],
    [`g.dup`], [x64], [37], [34], bad[0], bad[34], [1], bad[0%],
    [`g.dup+root`], [x64], [32], [6], bad[0], [1], bad[20], bad[0%],
  ))
  #align(
    center,
    diag-label[Most x64 guarded chains are #text(fill: ox.danger)[invalid] under the stricter verifier (revalidation); `g.dup+root` times out on 20/32.],
  )
]

#cols-slide(title: [Head-to-head: ropc], columns: (1.1fr, 1fr))[
  #set text(size: 18pt)
  - `ropc` @pakt_ropc: the #stress[only other] ROP compiler with conditional control flow
    - x86 (32-bit) only, so a new x86 ALLSTAR dataset ($N = 339$)
    - Same goals, written in its ROPL language
    - Six documented patches to get it running; each only helps `ropc`
  - `ropc` matches its IR to gadgets #emph[exactly]
    - Needs `esp += r` for every jump: present in only 15 binaries
    - Branches need `lahf` plus multiply and divide gadgets
][
  #set text(size: 18pt)
  #align(center + horizon, stack(
    spacing: 1em,
    table(
      columns: (auto, 5em, 5em),
      align: (left + horizon, center + horizon, center + horizon),
      stroke: none,
      inset: (x: .5em, y: .45em),
      table.header([], stress[`facefeed`], stress[`g.facefeed`]),
      table.hline(stroke: 0.6pt + ox.rule),
      tool(ox.ink)[ropc], text(fill: ox.danger)[0], text(fill: ox.danger)[0],
      tool(ox.paper2)[simulacrop],
      text(fill: ox.success, weight: "bold")[242],
      text(fill: ox.success, weight: "bold")[40],
    ),
    diag-label[Verified chains of 339],
    table(
      columns: (1fr, auto, auto),
      align: (left, center, center),
      stroke: none,
      inset: (x: .4em, y: .25em),
      table.header(muted[`ropc` failure], muted[ff], muted[g.ff]),
      table.hline(stroke: 0.4pt + ox.rule),
      [missing gadget class], [322], [337],
      [register allocation assert], [14], [0],
      [30-min timeout], [3], [2],
    ),
  ))
]
