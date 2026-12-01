#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox
#import "@preview/cetz:0.3.4" as cetz
#import "@preview/fletcher:0.5.8" as fletcher
#import "../ratings.typ": *

#title-slide[`simulacrop`#footnote[Name subject to revision]: Goal-directed Synthesis #speaker-note(time: 0.1)[
    "Paper 2 is goal-directed synthesis, in a tool currently called `simulacrop`. The name may still change."
  ]]

#cols-slide(title: "Background")[
  #speaker-note(time: 0.2)[
    "In January 2026, Zeng et al. published Ropbot. It beats every other tool, including `crackers`, scales to millions of gadgets, and supports many architectures."

    "It also gives the field some useful terminology, which I adopt."

    - Say: Zeng = "dzuhng", rhymes with "sung" (Mark: "Zung").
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
  #speaker-note(time: 0.2)[
    "Ropbot requires each gadget to move the stack pointer by a fixed amount."

    "The memory between the initial and final stack pointer is the gadget's patch. Its branch target has to come from the patch, and its stack-relative accesses have to stay inside it."

    "A gadget like this is called a ROP Block."
  ]
  #framed(title: [Patch])[
    The RAM between $"sp"_"initial"$ and $"sp"_"final"$
  ]
  #framed(title: [ROP Block])[
    A gadget that derives its destination from its patch
  ]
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

#cols-slide(title: "Background: Ropbot Scalability", columns: (1.5fr, 1fr))[
  #speaker-note(time: 0.2)[
    "Patches preserve control flow by construction, and they let you reason locally: they're interchangeable."

    "Put two patches next to each other in memory, and their two ROP Blocks run in sequence."
  ]
  - Patches provide several convenient properties:
    - They maintain control-flow by construction
    - They admit local reasoning
      - Patches are #stress[interchangable].
      - Therefore so are #stress[ROPBlocks]
    - Concatenating two patches in space concatenates their ROP Blocks in time
  #v(.6em)
][
  #align(center, grayed[$P_g_1 dot P_g_2 => g_1 ; g_2$])

]
#cols-slide(title: "Background: Ropbot Synthesis")[
  #speaker-note(time: 0.2)[
    "Ropbot splits synthesis in two."

    "First, it must find gadgets that are ROP Blocks, and optionally normalize non-block gadgets into ROP Blocks."

    "Then it builds a graph representing whether it controls each register mentioned in a specification."

    "The nodes of this graph are states of register control, and the edges are ROP Blocks. A chain is just a path through the graph."

    "This scales really well, because it can offload the search to off-the-shelf graph libraries like NetworkX, but it doesn't permit rich specifications."
  ]
  - Two sub-problems:
    - Make ROP Blocks
    - Traverse register control graph
      - Nodes: encode whether the chain controls the value of a register
      - Edges: ROPBlocks
    - A path from the $(0,0,0)$ node (no-control) to the $(1,1,1)$ node (full-control)
      maps to a valid chain.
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
  #speaker-note(time: 0.2)[
    "So Ropbot has some limitations. Specs are limited to register control."

    "Gadgets with conditional branches can be used, but they're very expensive: they need a special extra search, with a lot of symbolic execution and path-condition computation. So expensive that the Ropbot authors left it out of the canonical version of the algorithm."

    "And indirect side effects are explicitly not allowed."
  ]
  - Specifications limited to register control
  - Gadgets with conditional branches are usable, but cost lots of compute
  - Explicitly does not admit indirect side-effects
]

#cols-slide(title: "Approach", columns: (1.4fr, 1fr))[
  #speaker-note(time: 0.4)[
    "So how can we improve expressive power and flexibility? Instead of a graph over register control, `simulacrop` searches backwards over a weakest-precondition algebra. A spec can ask for any computation the algebra can express."

    "Side effects are just more goals in that algebra, so they too can be expressed and resolved."

    "The patch rules are checked on the finished chain, so individual gadgets may break them, without an expensive ROP Block normalization step."

    "And gadgets with conditional branches are cheap, because we join paths where they reconverge."

    "Beyond richer linear specs, it can also synthesize against branching-time specifications: saying not just what the chain computes, but how it must behave across different paths."

    - Headline contribution: slow down and land this last point.
  ]
  - Can we improve expressive power and flexibility?
    - #stress[Backwards search] over a weakest-precondition algebra
    - Side-effects are goals to resolve
    - Patch rules checked on the #stress[finished chain]
    - Branching gadgets: join reconvergent paths
  - #stress[Branching-time specifications]: not just #emph[what] the chain computes, but how it behaves across paths
][
  // ── simulacrop: goals are rewritten backwards through gadgets until trivial ──
  #let wp-fig = cetz.canvas(length: 1.3cm, {
    import cetz.draw: *
    let arrow = (stroke: diag.stroke, mark: diag.mark)
    let (w, h, dy) = (5.2, 0.75, 1.6)
    let goals = (
      $G = {mono("rax") := 40, med mono("rdi") := 0}$,
      ${mono("rax") := 40}$,
      ${mono("rbx") := 40}$,
    )
    let gadgets = ([`pop rdi; ret`], [`mov rax, rbx; ret`], [`pop rbx; ret`])
    let ys = range(goals.len() + 1).map(i => -i * dy)

    for (i, g) in goals.enumerate() {
      let y = ys.at(i)
      rect((-w / 2, y - h / 2), (w / 2, y + h / 2), ..diag-rect)
      content((0, y), text(size: 15pt, g))
      // Each gadget rewrites the goal into its residual.
      line((0, y - h / 2), (0, ys.at(i + 1) + 0.45), ..arrow)
      content(
        (0.25, y - dy / 2),
        anchor: "west",
        text(size: 14pt, gadgets.at(i)),
      )
    }

    // Nothing left to achieve: a chain.
    let yt = ys.last()
    circle((0, yt), radius: 0.45, ..diag-node)
    content((0, yt), text(size: 16pt, fill: diag.on-node)[$emptyset$])
    content((0.65, yt), anchor: "west", diag-label[trivial: chain found])

    // Search runs down; the chain executes up.
    let x = -w / 2 - 0.7
    line((x, yt), (x, ys.first()), stroke: diag.group, mark: (
      end: ">",
      fill: ox.accent,
      scale: 0.7,
    ))
    content(
      (x - 0.25, (yt + ys.first()) / 2),
      angle: 90deg,
      anchor: "south",
      text(size: diag.size, fill: diag.group-label)[execution order],
    )
  })

  #align(center + horizon, stack(spacing: 1em, wp-fig, diag-label[
    Each gadget rewrites the goal into the\ goal that must hold #emph[before] it runs
  ]))
]

#cols-slide(title: "Two algorithms", columns: (2fr, 3fr))[
  #speaker-note(time: 0.2)[
    "My current work comes in two parts."

    "A linear algorithm, which handles side effects, expresses computations, and scales to millions of gadgets. The example here is the `execve` call."

    "And a guarded algorithm, which builds guarded behaviour out of linear pieces. For example: if we're root, spawn a shell; otherwise, exit."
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
  #speaker-note(time: 0.2)[
    "I started the P-Code gadget analysis work in July 2025, before the `crackers` paper was even finished. Work on the synthesis algorithm itself began in January 2026, and I had an MVP in May."

    "It's been through review, at IEEE S&P '27 and USENIX Security '27, with specific and constructive feedback, and the next submission, to USENIX WOOT '27, is in a couple of weeks."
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
    "First: how does `simulacrop` describe gadgets?"
  ]]

#cols-slide(title: "Gadget-Finding with CPA", columns: (1.2fr, 1fr))[
  #speaker-note(time: 0.2)[
    "`simulacrop` analyses gadgets with a Configurable Program Analysis, or CPA, from Beyer et al. It's essentially abstract interpretation over P-Code."

    "The analysis is bounded and loop-free. Where paths reconverge, their states merge, and several simple analyses compose into one compound state."

    "Its output is one or more effects, each describing the cumulative effects of a path through the P-Code control-flow graph. In the figure, both the linear run and the branch that reconverges count as gadgets."

    - Say: Beyer = "BYE-er", like "buyer".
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
  #speaker-note(time: 0.2)[
    "The compound state has two parts. The first is the location: where is control?"

    "That's either a constant address in the gadget, or an indirect branch, whose target we track as a value."

    "The lattice is flat: two different locations join to top. That's what separates paths that reconverge from flows that diverge."
  ]
  - Compound state, part one: #stress[where] is control?
  - Two kinds of location
    - #stress[Const]: a concrete address inside the gadget
    - #stress[Indirect]$(v)$: a branch to target value $v$
  - Flat: distinct locations join to $top$
][
  #align(center + horizon, flat-lattice(
    (
      ([`0x401a2c`], [Const]),
      ([`0x401a31`], [Const]),
      ([$"Entry"(mono("rax"))$], [Indirect]),
      ([$"Load"(mono("rsp"), 0)$], [Indirect]),
    ),
    width: 16,
  ))
  #align(center, diag-label[Indirect locations shown by their target $v$])
]

#cols-slide(title: [Value lattice], columns: (1fr, 1fr))[
  #speaker-note(time: 0.2)[
    "The second part is the values: what does each varnode hold? Each is a symbolic value over the entry state."

    "This lattice is flat too: two equal values join to themselves, and anything else joins to top. A write on only one path also goes to top."

    "A join loses precision but never soundness: a top value can't satisfy any semantic requirement, so losing it is safe."
  ]
  - Compound state, part two: #stress[what] does each varnode hold?
  - Elements are symbolic values over the entry state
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
#let comp(v) = $"Indirect"(#v)$
#let off(k) = $"Load"(mono("rsp"), #k)$
#let ins(addr, code) = [#text(fill: diag.label, raw(addr)) #h(.4em) #code]
#let ram(a) = $mono("ram")[mono(#a)]$

#cols-slide(
  title: [Gadget analysis with the compound state],
  columns: (1.1fr, 1fr),
  gutter: 1.5em,
)[
  #speaker-note(time: 0.7)[
    "Here are both lattices at work on two small gadgets."

    "On the left, the branch around `mov rdx, 1` reconverges at `pop rdi; ret`. The paths join: `rsi` is known, `rdx` becomes top, and control comes from the stack."

    "So a multi-block gadget gets one effect set, essentially for free. Earlier tools pay for this: symbolic execution explodes in paths, or every path becomes its own gadget."

    "On the right, one exit is `jmp rax` and the other is `ret`. Their locations differ, so they don't merge: they stay separate, as two effects."

    "A gadget with two controllable exits like that is a guard gadget. That's the key to guarded synthesis later."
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

#cols-slide(title: [SpIL: an IL for Gadget Semantics], columns: (1.2fr, 1fr))[
  #speaker-note(time: 0.4)[
    "At each exit, we read the compound state off as a summary: an effect set, written in SpIL. SpIL is bit-vector ASTs of P-Code operations, with the same semantics as the SMT encoding."

    "Values are over the entry state: a varnode on entry, a load from `rsp + k`, constants, and binds that SMT solves for later. After analysis, stack loads are rewritten into offsets into the chain."

    "Locations are either direct, a varnode, or indirect, through a pointer value. For `pop rax; ret`: `rax` comes from the stack, and `rsp` goes up by 16."
  ]
  - Each exit's compound state is read off as an #stress[effect summary] $Phi$
  - Written in #stress[SimulacROP P-Code IL (SpIL)]: bitvector ASTs of P-Code ops, same semantics as our SMT encoding
  - State expressed in terms of $Sigma_0$
    - $"Entry"(n)$: varnode $n$ on entry
    - $"Load"(mono("rsp"), k)$: memory at $mono("rsp") + k$ on entry
      - Later rewritten to $"Offset"(mono("rsp"), k_n)$: chain data of width $n$
    - Constants; $"Bind"_i$, solved by SMT
  - Locations $ell$: $"Direct"(n)$ or $"Indirect"(v)$

][
  #set text(size: 16pt)
  #align(center + horizon, stack(
    spacing: 1em,
    scale(140%, reflow: true, diag-gadget([`pop rax`], [`ret`])),
    $
      Phi = { & "Direct"(mono("rax")) |-> "Load"(mono("rsp"), 0) \
              & "Direct"(mono("rsp")) |-> "Entry"(mono("rsp")) + 16
                }
    $,
    diag-label[An effect set $Phi$: each target $ell$ mapped to a SpIL value],
  ))
]

#focus-slide[Synthesising #super[(Linear)] Chains #speaker-note(time: 0.1)[
    "Now synthesis, starting with the linear case."
  ]]

#cols-slide(title: [Effects and goals])[
  #speaker-note(time: 0.4)[
    "There are two key objects. Effects describe what a gadget does. The CPA produces them, and they compose by concatenation."

    "Goals prescribe what a chain has to achieve. The user writes them as the spec, and they compose by merging, which can fail."

    "Some example goals: a constant, a computation, and preservation. Unlike a `crackers` reference program, there's no fixed order or length."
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
  #speaker-note(time: 0.2)[
    "I borrow patches from Ropbot: each step advances the chain by a fixed size, its patch, and branch targets come only from inside the patch."

    "But I change a few things. The chain runs on a virtual PC that doesn't have to be the stack pointer; patches hold SpIL equality assertions; and the patch rules apply to the finished chain, not to each gadget."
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
  #speaker-note(time: 0.4)[
    "A patch records how gadgets' effects meet the goals: its size, its first gadget, its constraints and its destination."

    "Constraints are equalities over values rooted in the patch bytes. Conflicts are found syntactically by byte range, and semantically with SMT."

    "Notice in the figure that the actual bytes are only chosen at the very end, by SMT."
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
  #speaker-note(time: 0.6)[
    "Matching an effect against goals gives the residual goals that have to hold before the gadget runs. It's a weakest precondition over SpIL."

    "For each goal: if the gadget doesn't touch that location, the goal passes through. If it writes it, the written value has to equal the goal, rewritten over the entry state. If it writes top, the gadget is rejected."

    "For example, `mov rax, rbx; pop rdi; ret`. The goal `rax` := 40 becomes `rbx` := 40, `rdi` := 0 becomes a patch constraint on the stack, and `rsi` := 7 passes straight through."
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
  #speaker-note(time: 0.2)[
    "Gadgets often touch memory incidentally. Earlier tools either throw those gadgets away or slow down a lot."

    "In SpIL, an incidental write is just another effect, and matching turns it into patch constraints: the pointer has to be controlled, and has to point at legal memory."

    "For example, `mov [rbx+8], rax` leaves `rbx` bound to a value whose `+8` is writable."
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
  #speaker-note(time: 0.6)[
    "Putting it together: start from the goal set. For each gadget, take the residual. Stop when the residual is trivial."

    "Because the search runs backwards, the first gadget we find is the last one to execute."

    "States are goal sets, pruned when another state dominates them. SMT is only used to concretise a finished patch."

    "The closest prior work is RiscyROP. And unlike `crackers`, if concretisation fails we just drop that candidate: nothing is learned from it."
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
    "Now the branching-time part of the title: guarded chains."
  ]]

#cols-slide(title: [Guarded chains], columns: (1.1fr, 1fr))[
  #speaker-note(time: 0.6)[
    "Guarded chains follow Dijkstra's guarded commands: if a predicate over the runtime state holds, run one chain; otherwise, run the other. The arms are patches, and they can nest."

    "Why would you want this? Failure handling, like exiting if `mmap` returns -1. Or targeting, like only spawning a shell when running as root."

    "No other tool can even express these specs."

    "Building one takes four steps: the guard prefix, scheduling, padding, and the merge."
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
  #speaker-note(time: 0.2)[
    "The building block is a guard gadget: one with two controllable exits, chosen by a comparison. The CPA keeps them apart because their locations differ."

    "They're common anywhere code dispatches through function pointers. This one is the loop in `__libc_csu_init`, which is already a favourite in prior work."

    "The `jne` either falls through to a `ret`, or calls a function pointer read from the patch."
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
  #speaker-note(time: 0.4)[
    "P-Code writes every branch condition as a boolean varnode, so a guard is just another SpIL value."

    "Matching the gadget's guard against the spec's guard gives us ordinary data movement."

    "So we constrain both exits independently, search for that residual as usual, then append the guard gadget. We also try the negated guard with the arms swapped."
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
  #speaker-note(time: 0.4)[
    "With the prefix fixed, the shorter path's arm slides right one offset at a time until it no longer overlaps the other path. That check is purely syntactic."

    "Each gap gets a padding chain that just advances the virtual PC by the size of the gap. Padding is memoised by size."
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
  #speaker-note(time: 0.2)[
    "The end result: prefix, arms and padding all share one region of memory, and both paths are padded to the same length."

    "They never constrain the same offset differently, so a single byte string serves either branch."
  ]
  #align(center + horizon, stack(
    spacing: 1.2em,
    image("../figures/guarded-patch.pdf", width: 92%),
    diag-label[Prefix, arms and padding share one region of memory; both paths are padded to the same length and merged.\ The two paths never place conflicting constraints on the same offset, so one byte string serves either branch.],
  ))
]

#cols-slide(title: [What is new in simulacrop?], columns: (2fr, 1fr))[
  #speaker-note(time: 0.2)[
    "So what's new in `simulacrop`? Four things: the gadget CPA, the algebra over SpIL, the backwards precondition search, and practical guarded synthesis."

    "It builds on the CPA framework and Ropbot's patches."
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
  #speaker-note(time: 0.4)[
    "Back to the three design goals. On expressive power: `crackers` covers part of what other tools support, since it can't chain function calls. `simulacrop` covers all of it, plus guarded chains no one else can express."

    "On flexibility: both avoid binning gadgets and architecture-specific assumptions, but only `simulacrop` handles multi-block and guard gadgets."

    "On scale: `crackers` only won on an idealised benchmark. `simulacrop` matches or beats current tools."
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


// ══ Evaluation ══════════════════════════════════════════════════════════
//
// Numbers come from data/*.json via results.typ: refresh them with `just data`.
// In-flight values render with a †; list or unlist them in results.typ's
// `in-flight`. Don't type result numbers here: look them up.

#import "../results.typ" as res: get, num, pct, wip, wip-note
#let tool(c, name) = text(font: mono-font, fill: c, weight: "medium", name)
#let sc = tool(ox.paper2)[simulacrop]
#let best(body) = text(fill: ox.paper2, weight: "bold", body)
#let na = muted[--]

// Derived numbers used on more than one slide.
#let abl-v(variant, arch) = get(
  "abl.facefeed." + arch + "." + variant + ".verified",
)
// aarch64 `facefeed` chains lost with a CPA feature off, e.g. "−27%".
#let abl-loss(variant) = pct(
  res.change(abl-v(variant, "aarch64"), abl-v("Full", "aarch64")),
  signed: true,
)
// The most a larger block bound (A) gains over Full, on any architecture.
#let a-gain = pct(res.max-of(("x64", "aarch64").map(a => res.change(
  abl-v("A", a),
  abl-v("Full", a),
))))
#let lin-total(tool) = res.sum(..res.linear-tasks.map(((t, a)) => get(
  "lin." + t + "." + a + "." + tool + ".verified",
)))
#let lin-gain = pct(res.change(lin-total("simulacrop"), lin-total("ropbot")))
// Ropbot's median chain-build time over ours, per linear task.
#let speedups = res.linear-tasks.map(((t, a)) => res.ratio(
  get("lin." + t + "." + a + ".ropbot.chain_median_sec"),
  get("lin." + t + "." + a + ".simulacrop.chain_median_sec"),
))
#let max-speedup = [#res.fmt(res.max-of(speedups))×]
// Our verified-chain change over Ropbot on one linear task, e.g. +0.83.
#let lin-change(t, a) = res.change(
  get("lin." + t + "." + a + ".simulacrop.verified"),
  get("lin." + t + "." + a + ".ropbot.verified"),
)
// A "win" is at least 10% more verified chains than Ropbot.
#let is-win(t, a) = lin-change(t, a).value >= 0.1
#let lin-wins = res.linear-tasks.filter(((t, a)) => is-win(t, a))
// How to name a linear task in prose: the x64 tasks by task, the rest by arch.
#let task-name(t, a) = if a == "x64" { raw(t) } else { [#a] }
#let and-list(items) = if items.len() < 2 { items.join() } else {
  items.slice(0, -1).join([, ]) + [ and ] + items.last()
}
// e.g. "mmap (+48%) and mipsel (+83%)"
#let lin-wins-text = and-list(lin-wins.map(((t, a)) => [#task-name(t, a) (#pct(
    lin-change(t, a),
    signed: true,
  ))]))
#let lin-wins-names = and-list(lin-wins.map(((t, a)) => task-name(t, a)))

#focus-slide[Evaluation #speaker-note(time: 0.1)[
    "So how well does it work? The headline is guarded synthesis: `simulacrop` is the only tool that can build guarded chains, and it does so on real binaries across four architectures."
  ]]

#cols-slide(title: [Benchmark], columns: (1.6fr, 1fr))[
  #speaker-note(time: 0.4)[
    "There's no existing benchmark for guarded synthesis, so we built one on top of Ropbot's: binaries from ALLSTAR, a 30-minute timeout per binary."

    "Failure handling: `mmap`, and exit cleanly if it fails. Targeting: only spawn a shell if we're root. And `g.dup+root` nests three guards."

    "Every chain goes through an independent angr validator with strict memory permissions. Validation is path-symbolic: the guard input stays symbolic, constrained only by the branch it's meant to take. Only fully verified chains count."
  ]
  #set text(size: 18pt)
  - Ropbot's dataset @zeng2026ropbot: ALLSTAR @allstar2019, 30-min timeout
  - Guarded tasks:
    - `g.facefeed`: if `rax == 0` then `facefeed` else `ca11ab1e(0)`
    - `g.mmap`: `mmap`; on $-1$, `exit(1)` #muted[(failure handling)]
    - `g.execve`: shell only if `geteuid() == 0` #muted[(targeting)]
    - `g.dup`: check both `dup2` results
    - `g.dup+root`: plus a root check: #stress[3 nested guards]
  - `g.facefeed` on all 4 architectures; the rest on x64
  - Each guarded task has a #stress[linear] twin, run as a baseline
][
  #grayed(text-size: 18pt)[
    #align(left)[
      Checked #stress[independently] by angr, strict memory permissions,
      #stress[path-symbolic] guards

      #v(.3em)
      #text(fill: ox.success)[*Verified*]: goal state reached \
      #text(fill: ox.danger)[*Invalid*]: wrong state or illegal access \
      #text(fill: ox.muted)[*Unknown*]: angr cannot run it
    ]
  ]
]

#slide(title: [Guarded results])[
  #speaker-note(time: 0.6)[
    "On x64 `g.facefeed`, #num("gua.guarded_facefeed.x64.verified") verified guarded chains, and #num("gua.guarded_facefeed.x64.invalid") invalid out of #num("gua.guarded_facefeed.x64.generated") generated."

    "Across architectures, a guarded chain succeeds on a fifth to a third of the binaries where a linear one does. That's the price of finding a guard gadget and two arms that fit together in one patch."

    "`g.mmap`, the failure-handling task, succeeds on #pct(get("rel.guarded_mmap.x64.score")) of the binaries where linear `mmap` does."

    - (`g.execve`, `g.dup`, `g.dup+root` are being re-run.)
  ]
  #set text(size: 17pt)
  #let ok(body) = text(fill: ox.success, weight: "bold", body)
  // One row per guarded run; `pending` hides Ver./Inv. while it is re-run.
  #let row(label, target, arch, pending: false) = {
    let p = "gua." + target + "." + arch
    let r = "rel." + target + "." + arch
    (
      label,
      [#arch],
      num(p + ".n"),
      num(p + ".generated"),
      ..if pending { (table.cell(colspan: 2, wip[re-running]),) } else {
        (ok(num(p + ".verified")), num(p + ".invalid"))
      },
      if pending or res.lookup(r) == none { na } else {
        pct(get(r + ".score"))
      },
    )
  }
  #align(center + horizon, table(
    columns: (auto, auto, auto, 4.5em, 4.5em, 4.5em, 7em),
    align: (left + horizon,) * 2 + (center + horizon,) * 5,
    stroke: none,
    inset: (x: .5em, y: .38em),
    table.header(
      stress[Task],
      stress[Arch],
      stress[$N$],
      stress[Gen.],
      stress[Ver.],
      stress[Inv.],
      stress[vs. linear],
    ),
    table.hline(stroke: 0.6pt + ox.rule),
    ..row([`g.facefeed`], "guarded_facefeed", "x64"),
    ..row([], "guarded_facefeed", "mipsel"),
    ..row([], "guarded_facefeed", "aarch64"),
    ..row([], "guarded_facefeed", "riscv"),
    table.hline(stroke: 0.4pt + ox.rule),
    ..row([`g.mmap`], "guarded_mmap", "x64"),
    ..row([`g.execve`], "guarded_execve", "x64", pending: true),
    ..row([`g.dup`], "guarded_dup", "x64", pending: true),
    ..row([`g.dup+root`], "guarded_dup_geteuid", "x64", pending: true),
  ))
  #align(
    center,
    diag-label[vs. linear = guarded verified / linear verified on the same binaries. #wip-note #todo[re-runs]],
  )
]

#cols-slide(title: [Head-to-head: ropc], columns: (1.1fr, 1fr))[
  #speaker-note(time: 0.4)[
    "`ropc` is the only other ROP compiler with conditional control flow, so it's the natural comparison. It's 32-bit x86 only, so we built a new x86 ALLSTAR dataset."

    "We wrote the same goals in its language, and patched it six times just to get it running. Every patch only helps `ropc`."

    "It produces nothing: it needs exact gadget shapes, like `esp += r` for every jump, which only 15 binaries have. `simulacrop` verifies 40 guarded chains on the same set."
  ]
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
      table.header([], stress[`g.facefeed`], stress[`facefeed`]),
      table.hline(stroke: 0.6pt + ox.rule),
      tool(ox.ink)[ropc], text(fill: ox.danger)[0], text(fill: ox.danger)[0],
      sc,
      text(fill: ox.success, weight: "bold")[40],
      text(fill: ox.success, weight: "bold")[242],
    ),
    diag-label[Verified chains of 339 #todo[re-check under new validator]],
    table(
      columns: (1fr, auto, auto),
      align: (left, center, center),
      stroke: none,
      inset: (x: .4em, y: .25em),
      table.header(muted[`ropc` failure], muted[g.ff], muted[ff]),
      table.hline(stroke: 0.4pt + ox.rule),
      [missing gadget class], [337], [322],
      [register allocation assert], [0], [14],
      [30-min timeout], [2], [3],
    ),
  ))
]

#slide(title: [Linear baseline])[
  #speaker-note(time: 0.4)[
    "Guarded chains are built out of linear ones, so the linear engine has to hold its own. It does: on the standard linear tasks, `simulacrop` is level with Ropbot, the current state of the art, and well ahead on #lin-wins-names."

    "On x64 we also ran Arcanist, exrop and `crackers`; Ropbot is the strongest of them, so that's the comparison shown."

    "The wins are nice, but they aren't the point. The point is that the richer spec language costs nothing in scale."
  ]
  #set text(size: 17pt)
  #let lin(task, arch, tool, field) = get(
    "lin." + task + "." + arch + "." + tool + "." + field,
  )
  #let row(task, arch) = (
    raw(task),
    [#arch],
    res.fmt(lin(task, arch, "ropbot", "verified")),
    {
      let body = res.fmt(lin(task, arch, "simulacrop", "verified"))
      if is-win(task, arch) { best(body) } else { body }
    },
  )
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 2em,
    align: horizon,
    table(
      columns: (auto, auto, 5.5em, 5.5em),
      align: (
        left + horizon,
        left + horizon,
        center + horizon,
        center + horizon,
      ),
      stroke: none,
      inset: (x: .5em, y: .32em),
      table.header(stress[Task], stress[Arch], tool(ox.ink)[ropbot], sc),
      table.hline(stroke: 0.6pt + ox.rule),
      ..res.linear-tasks.slice(0, 4).map(((t, a)) => row(t, a)).flatten(),
      table.hline(stroke: 0.4pt + ox.rule),
      ..res.linear-tasks.slice(4).map(((t, a)) => row(t, a)).flatten(),
    ),
    [
      - #stress[Parity or better] with the state of the art on every task
        - Well ahead on #lin-wins-text
      - Chain build faster on every task, #stress[up to #max-speedup], once gadgets are collected
        #if res.min-of(speedups).value <= 1 {
          todo[no longer faster on every task]
        }
      - No per-architecture code: everything from SLEIGH
      - Also run on x64: Arcanist, exrop, `crackers`
      - RiscyROP on aarch64, riscv: #wip[running] #todo[RiscyROP numbers]
    ],
  )
  #align(
    center,
    diag-label[Verified linear chains; bold: $>=$10% ahead of Ropbot. #wip-note],
  )
]

#slide(title: [Ablation: what the CPA buys])[
  #speaker-note(time: 0.4)[
    "To measure the CPA's contribution, we turn its features off one at a time."

    "B limits gadgets to a single basic block. C drops gadgets with incidental memory effects. A goes the other way, allowing three blocks per path."

    "On ARM, where useful gadgets are scarce, multi-block gadgets are worth a quarter of all chains and side-effect handling nearly half. On x64, gadgets are plentiful, so the effect is smaller, but it's the same direction."

    "And A shows the default bound is about right: a larger bound gains at most #a-gain, and costs far more timeouts."
  ]
  #set text(size: 18pt)
  #let delta(body) = text(size: .85em, fill: ox.danger, body)
  #let archs = ("x64", "aarch64")
  // Bold the best configuration per architecture; show B and C's loss on aarch64.
  #let cell(variant, arch) = {
    let m = abl-v(variant, arch)
    let top = calc.max(..("Full", "A", "B", "C").map(x => abl-v(x, arch).value))
    let body = res.fmt(m)
    if arch == "aarch64" and variant in ("B", "C") {
      body = [#body #delta[(#pct(res.change(m, abl-v("Full", arch)), signed: true))]]
    }
    if m.value == top { best(body) } else { body }
  }
  #align(center + horizon, table(
    columns: (auto, 1fr, 6em, 8em),
    align: (left + horizon, left + horizon, center + horizon, center + horizon),
    stroke: none,
    inset: (x: .6em, y: .45em),
    table.header([], stress[Configuration], stress[x64], stress[aarch64]),
    table.hline(stroke: 0.6pt + ox.rule),
    ..for (variant, label, desc) in (
      (
        "Full",
        stress[Full],
        [Default: $<= 2$ blocks per path, indirect effects],
      ),
      ("A", [A], [$<= 3$ blocks per path]),
      ("B", [B], [Single basic block only]),
      ("C", [C], [No indirect side-effects]),
    ) { (label, desc, ..archs.map(a => cell(variant, a))) },
  ))
  #align(
    center,
    diag-label[Verified `facefeed` chains. #wip-note #todo[guarded ablation once A finishes verifying]],
  )
]

// ══ Reviewer feedback ═══════════════════════════════════════════════════
//
// Source: simulacrop_paper/reviews/{sp2027,usenix2027}/review_{a,b}.md.
// One slide per concern: reviewers' words on the left, what changed on the right.

#let review(src, body) = block(
  width: 100%,
  fill: ox.surface,
  radius: 3pt,
  inset: (x: .8em, y: .6em),
  stroke: (left: 2.5pt + ox.muted),
  {
    set text(size: 15pt)
    emph[“#body”]
    v(.2em, weak: true)
    align(right, text(size: 12pt, fill: ox.muted, src))
  },
)
#let col-head(body) = text(
  size: 14pt,
  fill: ox.muted,
  weight: "medium",
  tracking: .05em,
  upper(body),
)
// Two top-aligned columns, so both headings sit on the same line.
#let feedback-slide(title: none, quotes: (), response) = slide(
  title: title,
  align(horizon, grid(
    columns: (1fr, 1.15fr),
    column-gutter: 2em,
    align: top,
    [
      #col-head[Reviewers]
      #v(.3em)
      #stack(spacing: .6em, ..quotes.map(((s, q)) => review(s, q)))
    ],
    [
      #col-head[What changed]
      #v(.3em)
      #set text(size: 18pt)
      #response
    ],
  )),
)

#focus-slide[Reviewer Feedback #speaker-note(time: 0.1)[
    "`simulacrop` has been through two rounds of review. I want to go through what the reviewers asked for, and what's changed in response."
  ]]

#slide(title: [Two rounds of review])[
  #speaker-note(time: 0.4)[
    "Four reviews across S&P and USENIX Security. All weak reject or reject, but they agree on what's good: guarded synthesis is new, the approach is technically sound, and the paper is well written."

    "Their objections were almost all about evidence: they wanted every claimed contribution backed by an experiment. That's a fixable problem, and most of it is now fixed."

    "There are six concrete asks. I'll take them one at a time."
  ]
  #set text(size: 17pt)
  #align(center + horizon, table(
    columns: (auto, auto, 1fr),
    align: (left + horizon, left + horizon, left + horizon),
    stroke: none,
    inset: (x: .6em, y: .5em),
    table.header(stress[Venue], stress[Scores], stress[Said well of it]),
    table.hline(stroke: 0.6pt + ox.rule),
    [IEEE S&P ’27],
    [Weak reject ×2],
    [“correct (and cool!)”; “very well written”; “a valuable step forward”],
    [USENIX Sec ’27],
    [Weak reject, reject],
    [Guarded synthesis “original”; independent validator; real-binary evaluation],
  ))
  #v(.6em)
  #grayed(text-size: 18pt)[
    Common thread: the ideas are novel and sound; #stress[back each contribution with evidence]
  ]
]

// Commits: simulacrop b0967bc removes the `a + a == c => a == c` rule; ee9859b / 41c1a94
// rule refactor + randomized z3 soundness suites (further fixes in 1ff403c, 58b1ec6);
// simulacrop_benchmarking ab1fc87 symbolic-guard validator.
#feedback-slide(
  title: [1\. Guarded chains: two real soundness bugs],
  quotes: (
    (
      [USENIX ’27, Rev. A],
      [This tests 2\*x == 0 modulo 2#super[32], which also holds for x = 0x80000000.],
    ),
    (
      [USENIX ’27, Rev. A],
      [Are these symbolic values constrained by the path predicate, or concrete representatives? Both branches could be exercised without detecting the example above.],
    ),
  ),
)[
  #speaker-note(time: 0.6)[
    "The most important review point. The reviewer found a guard that tests 2x = 0, which also accepts 0x80000000, and they were right. It came from two real bugs."

    "First, a simplifier bug. One rule rewrote x + x == 0 to x == 0, silently dropping the second root. We removed it, which fixes that case."

    "To keep it from happening again, we refactored the rest of the rules so every rule application can be tested on random terms, with z3 checking each one is sound. That found several more unsound rules, which are now fixed."

    "Second, a validator bug. It explored one concrete path per arm, so it never tried the bad input. As the reviewer suggested, the guard input now stays symbolic over the arm's whole domain."

    "We confirmed the new validator flags the unsound chain from the paper, and that our new chains pass it: #num("gua.guarded_facefeed.x64.verified") verified on x64 `g.facefeed`, with #num("gua.guarded_facefeed.x64.invalid") invalid."
  ]
  #let bug(body) = text(fill: ox.danger, weight: "medium", body)
  #set text(size: 16pt)
  #set list(spacing: .4em)
  #bug[Bug 1: the simplifier]
  - Rule #box[$x + x = 0 arrow.r.double x = 0$] dropped $x = 2^31$: #stress[removed]
  - All rules refactored for #stress[randomized testing], every application #stress[checked by z3]: found and fixed several more
  #v(.2em)
  #bug[Bug 2: the validator]
  - Explored #emph[one] concrete path per arm
  - Now, as suggested: guard input #stress[symbolic] over the arm's domain
  - #stress[Flags the paper's unsound chain], and the new chains pass
  #v(.1em)
  #align(center, text(size: 18pt)[
    x64 `g.facefeed`: #text(fill: ox.success, weight: "bold")[#num("gua.guarded_facefeed.x64.verified") verified], #num("gua.guarded_facefeed.x64.invalid") invalid
  ])
]

#feedback-slide(
  title: [2\. Evaluate the CPA],
  quotes: (
    (
      [S&P ’27, Rev. B],
      [The CPA part is not evaluated — the paper claims it allows the tool to be much faster.],
    ),
  ),
)[
  #speaker-note(time: 0.2)[
    "Reviewers asked what the CPA actually buys. The ablation answers that: switching off multi-block gadgets or side-effect handling costs a quarter and nearly a half of the chains on ARM."
  ]
  - New #stress[ablation study]: turn CPA features off one at a time
  - aarch64 `facefeed`:
    - Single-block gadgets only: #text(fill: ox.danger)[#abl-loss("B")] chains
    - No indirect side-effects: #text(fill: ox.danger)[#abl-loss("C")] chains
  - The default bound is right: a larger bound gains $<=$ #a-gain and adds timeouts
]

#feedback-slide(
  title: [3\. Compare guarded synthesis to others],
  quotes: (
    (
      [S&P ’27, Rev. B],
      [As arcanist and ropbot are reported to be able to use conditional gadgets, they should be considered for the guarded command synthesis evaluation.],
    ),
  ),
)[
  #speaker-note(time: 0.2)[
    "This reviewer was confused"

    "Arcanist and Ropbot can use a gadget that contains a branch, but they can't express a spec that branches. There's nothing to give them."

    "The one tool that can express it is `ropc`, so we compared against that, and it produces no chains."
  ]
  - Conditional #emph[gadgets] $!=$ conditional #emph[specifications]
    - Arcanist and Ropbot cannot express a guarded goal
  - Head-to-head against `ropc`, the #stress[only] tool that can:
    #align(center, text(size: 20pt)[
      `ropc` #text(fill: ox.danger)[0] vs. #text(fill: ox.success, weight: "bold")[40] verified `g.facefeed`
    ])
]

#feedback-slide(
  title: [4\. Why guarded chains, and how far do they go?],
  quotes: (
    (
      [S&P ’27, Rev. A],
      [In what scenarios would I use Simulac-ROP's guarded CR capability?],
    ),
    (
      [USENIX ’27, Rev. A],
      [The guarded experiments provide limited evidence for general conditional composition and its scalability.],
    ),
  ),
)[
  #speaker-note(time: 0.4)[
    "Two questions here: why would you want this, and does it scale."

    "Why: failure handling and targeting. And we have a real exploit: the wget bug, CVE-2017-13089, with a chain that only creates a file if the process is root."

    "How far: the S&P version had two guarded scenarios. There are now five, including three levels of nesting, on four architectures."
  ]
  - Motivated by concrete uses
    - #stress[Failure handling]: `g.mmap` (exit cleanly if `mmap` fails)
    - #stress[Targeting]: `g.execve` (shell only when root)
  - #stress[Real exploit]: wget CVE-2017-13089, file created only when running as root
  - Scope: 2 scenarios #sym.arrow #stress[5 tasks], up to #stress[3 nested guards], #stress[4 architectures]
]

#feedback-slide(
  title: [5\. Linear gains are real, but uneven],
  quotes: (
    (
      [S&P ’27, Rev. B],
      [Experiments on linear chains seem to suggest that ropbot performs better than your approach. Do you agree?],
    ),
    (
      [USENIX ’27, Rev. B],
      [The interest of this part of the work seems anyway marginal, as its performance are in line with ROPBOT.],
    ),
    (
      [USENIX ’27, Rev. A],
      [RiscyROP deserves a direct comparison … its absence makes the linear and multi-architecture contributions harder to assess.],
    ),
  ),
)[
  #speaker-note(time: 0.4)[
    "Several reviewers said our linear synthesis is no better than Ropbot. On the current numbers we do beat it: about #lin-gain more verified chains across all seven tasks, and chain building is several times faster."

    "But the gain is uneven. We're well ahead on #lin-wins-names, and level with Ropbot everywhere else."

    "So we disagree that it's no better. But a gain concentrated in a couple of tasks isn't a headline, and it shouldn't be one."

    "One reviewer also asked, rightly, why we left out RiscyROP, the closest prior work: P-Code gadget analysis with a backwards search, on ARM and RISC-V. We're adding that comparison now on aarch64 and riscv."

    "Which leads to the last point."
  ]
  - We #stress[do] beat Ropbot overall:
    #align(center, text(size: 20pt)[
      #text(fill: ox.paper2, weight: "bold")[#res.fmt(lin-total("simulacrop"))] vs. #res.fmt(lin-total("ropbot")) verified #muted[(#pct(res.change(lin-total("simulacrop"), lin-total("ropbot")), signed: true))]
    ])
    - Mostly from #lin-wins-text\; level elsewhere
    - Plus up to #max-speedup faster chain build
  - So not "no better", but #stress[not the paper's story]: the gains are task-specific
  - Adding #stress[RiscyROP] on aarch64 and riscv #wip[running]
    - Alongside Arcanist, exrop, `crackers` on x64
  - Repositioning next submission so linear synthesis is no longer foregrounded
]

#feedback-slide(
  title: [6\. Too many contributions],
  quotes: (
    (
      [USENIX ’27, Rev. B],
      [The paper chases far too many goals at the same time … Three unfinished contributions do not make a solid one.],
    ),
  ),
)[
  #speaker-note(time: 0.2)[
    "Finally, scope. The reviewer was right that the paper read as three contributions competing for space, and the linear results are part of why."

    "The revision has one claim: guarded synthesis. The CPA and the SpIL algebra are presented as what makes it possible, and are evaluated as such in the ablation. Linear synthesis is the baseline. That's what goes to WOOT."
  ]
  - #stress[One claim]: practical synthesis of guarded chains
  - CPA and SpIL algebra presented as the #emph[means], backed by the ablation
  - Linear synthesis mentioned in passing and presented in appendix
  - Expanded guarded evaluation includes another tool
  - Submitting the refocused paper to #stress[USENIX WOOT ’27]
]
