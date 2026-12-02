#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox
#import "@preview/cetz:0.3.4" as cetz
#import "@preview/fletcher:0.5.8" as fletcher
#import "../ratings.typ": *

#title-slide[`simulacrop`#footnote[Name subject to revision]: Goal-directed Synthesis #speaker-note(time: 0.1)[
    "Paper 2 is goal-directed synthesis, in a tool currently called `simulacrop`. The name may still change."
  ]]

// ── The running example: goals rewritten backwards through gadgets ──────
// Shown on the Approach and search slides.
#let wp-fig() = cetz.canvas(length: 1.3cm, {
  import cetz.draw: *
  let arrow = (stroke: diag.stroke, mark: diag.mark)
  let (w, h, dy) = (4.6, 0.75, 2.1)
  let goals = (
    `rax := 40, rdi := 0`,
    `rbx := 40`,
  )
  let gadgets = (
    stack(spacing: .35em, `mov rax, rbx`, `pop rdi`, `ret`),
    stack(spacing: .35em, `pop rbx`, `ret`),
  )
  let ys = range(goals.len() + 1).map(i => -i * dy)

  for (i, g) in goals.enumerate() {
    let y = ys.at(i)
    rect((-w / 2, y - h / 2), (w / 2, y + h / 2), ..diag-rect)
    content((0, y), text(size: 15pt, g))
    // Each gadget rewrites the goal into its precondition.
    line((0, y - h / 2), (0, ys.at(i + 1) + 0.45), ..arrow)
    content(
      (0.25, y - dy / 2),
      anchor: "west",
      text(size: 13pt, gadgets.at(i)),
    )
  }

  // Nothing left to achieve: a chain.
  let yt = ys.last()
  circle((0, yt), radius: 0.45, ..diag-node)
  content((0, yt), text(size: 16pt, fill: diag.on-node)[$emptyset$])
  content((0.65, yt), anchor: "west", diag-label[trivial: chain found])

  // Search runs down; the chain executes up.
  let x = -w / 2 - 0.5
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

#cols-slide(title: "Approach", columns: (1fr, 1.15fr))[
  #speaker-note(time: 0.3)[
    "Recall Ropbot, the state of the art. It synthesises by searching a graph: nodes are which registers it controls, edges are gadgets, and a chain is a path."

    "Ropbot's chief contribution is structuring its gadgets so that they can
    be used in any order, permitting a graph search."

    "That makes it fast, since the search can be handed off to off-the-shelf graph libraries."

    "But it isn't very expressive. And indirect side effects are explicitly not tolerated."

    - Say: Zeng = "dzuhng", rhymes with "sung" (Mark: "Zung").
  ]
  - Ropbot @zeng2026ropbot: #stress[graph search] over register control
  - #stress[Fast]: off-the-shelf graph search
  - #stress[Not expressive]: specs limited to register control
  - #stress[Not flexible]:
    - Branching gadgets are costly
    - No indirect side-effects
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

#cols-slide(title: "Approach", columns: (1.2fr, 1fr))[
  #speaker-note(time: 0.5)[
    "`simulacrop` searches the other way round: backwards, from the goal."

    "Here the goal is `rax` = 40 and `rdi` = 0. Pick a gadget that could run last, and ask what has to be true before it runs. `mov rax, rbx; pop rdi; ret` takes `rdi` from the stack, and turns `rax` := 40 into `rbx` := 40. Then `pop rbx; ret` handles that. Nothing is left, so that's a chain, and it executes bottom to top."

    "Because goals are expressions in an algebra, a spec can ask for any computation the algebra can express, and side effects are just more goals."

    "And gadgets that branch are fine: we join paths where they reconverge."
  ]
  - Search #stress[backwards] from the goal
    - Each gadget #stress[rewrites] what is left to do
    - Stop when nothing is left
  - Goals live in an #stress[algebra]
    - Any computation it expresses can be specified
    - Side-effects are just more goals
  - Gadgets may branch: paths #stress[join] where they reconverge
][
  #align(center + horizon, stack(spacing: 1em, wp-fig(), diag-label[
    Each gadget rewrites the goal into the\ goal that must hold #emph[before] it runs
  ]))
]

#slide(title: [simulacrop at a glance])[
  #speaker-note(time: 0.5)[
    "Here's the whole search loop. There are two inputs: the starting state, which is the spec's goals with no constraints yet, and the effects of every gadget, which the CPA computes once, up front."

    "The frontier holds search states: goals, plus the constraints built up so far. Pop one, and match it against every gadget. That gives a precondition: what still has to hold before that gadget runs, and the constraints it puts on the chain's data."

    "If the precondition is trivial, there's nothing left to do, so SMT concretises the chain. If that's satisfiable, we have a chain. If not, we drop it and carry on."

    "Otherwise the precondition is a new state. We push it, unless something already on the frontier dominates it. If the frontier runs dry, we fail."

    "The next parts take this apart: first where the effects come from, then matching, then the search itself."
  ]
  #align(center + horizon, image("../figures/search-loop.pdf", height: 100%))
]

#cols-slide(title: "Approach", columns: (2fr, 3fr))[
  #speaker-note(time: 0.2)[
    "Most significantly of all, we also allow specifications that no other practical CR tool does."

    "Guarded commands allow chains to have multiple paths gated on run-time system state."
  ]
  - Simulacrop's goal-based synthesis is a building block for #stress[Branching-time logic]

  - #stress[Guarded] behavior built from linear pieces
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
    "First: where do the effects come from? How does `simulacrop` describe gadgets?"
  ]]

#cols-slide(title: "Gadget-Finding with CPA", columns: (1.2fr, 1fr))[
  #speaker-note(time: 0.2)[
    "`simulacrop` analyses gadgets with a Configurable Program Analysis, or CPA, from Beyer et al. It's essentially abstract interpretation over P-Code."

    "The analysis is bounded and loop-free. Where paths reconverge, their states merge, and several simple analyses compose into one compound state."

    "Its output is one or more effects, written in SpIL, our own small IL. Each describes the cumulative effect of a path through the P-Code control-flow graph. In the figure, both the linear run and the branch that reconverges count as gadgets."

    - Say: Beyer = "BYE-er", like "buyer".
  ]
  - A #stress[Configurable Program Analysis] (CPA) @beyer2007cpa over P-Code
    - Bounded, loop-free; states #stress[merge] where paths reconverge
  - Output: #stress[effects] in SpIL, our IL, each covering one or more _paths_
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
        text(size: 12pt, fill: ox.header)[effects],
        name: <pl>,
        stroke: none,
        fill: none,
      )
      fletcher.node(
        (2, 7),
        text(size: 12pt, fill: ox.accent)[effects],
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

#cols-slide(title: [The compound state], columns: (1fr, 1.4fr))[
  #speaker-note(time: 0.3)[
    "The compound state has two parts. The first is the location: where is control? Either a constant address in the gadget, or an indirect branch, whose target we track as a value."

    "The second is the values: what does each varnode hold? Each is a symbolic value over the entry state."

    "Both lattices are flat: two equal elements join to themselves, anything else joins to top. A write on only one path also goes to top. Different locations joining to top is what separates paths that reconverge from flows that diverge."

    "A join loses precision but never soundness: a top value can't satisfy any semantic requirement, so losing it is safe."
  ]
  #stress[Location]: where is control?
  - A #stress[Const] address, or an #stress[Indirect] branch target
  #v(.4em)
  #stress[Values]: what is in memory?
  - Symbolic values over the entry state
  #v(.4em)
  Both #stress[flat]: unequal elements join to $top$
][
  #set align(center + horizon)
  #stack(
    spacing: 1.2em,
    flat-lattice(
      (
        ([`0x401a2c`], [Const]),
        ([`0x401a31`], [Const]),
        ([`rax`], [Indirect]),
        ([`[rsp]`], [Indirect]),
      ),
      width: 16,
    ),
    flat-lattice(
      (
        ([$1$], [Const]),
        ([`rdx`], [Entry]),
        ([`rsp + 16`], [BinOp]),
      ),
      gap: 3,
      width: 16,
    ),
  )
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
#let ins(addr, code) = [#text(fill: diag.label, raw(addr)) #h(.4em) #code]

#cols-slide(
  title: [Gadget analysis with the compound state],
  columns: (1.1fr, 1fr),
  gutter: 1.5em,
)[
  #speaker-note(time: 0.7)[
    "Here are both lattices at work on two gadgets, both expressed as ending effects."

    "On the left, the branch around `mov rdx, 1` reconverges at `pop rdi; ret`. The paths join: `rsi` is known, `rdx` becomes top, and control comes from the stack."

    "So a multi-block gadget gets one effect set, essentially for free. Earlier tools pay for this: symbolic execution explodes in paths, or every path becomes its own gadget."

    "On the right, one exit is `jmp rax` and the other is `ret`. Their locations differ, so they don't merge: they stay separate, as two effects."

    "A gadget with two controllable exits we term a guard gadget. That's the key to guarded synthesis later."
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
        $ell$ = `0x401008` \
        `rsi ↦ rbx` \
        `rdx ↦ rdx`
      ],
      label-side: left,
      label-pos: 0.6,
      label-sep: .6em,
    )
    ex(
      <a0>,
      <a2>,
      label: st[
        $ell$ = `0x40100f` \
        `rsi ↦ rbx` \
        `rdx ↦ rdx`
      ],
      label-side: right,
      label-sep: .6em,
    )
    ex(
      <a1>,
      <a2>,
      label: st[
        $ell$ = `0x40100f` \
        `rsi ↦ rbx` \
        `rdx ↦ 1`
      ],
      label-side: left,
      label-pos: 0.3,
      label-sep: .6em,
    )
    exit-node((0, 3), <a3>, ox.success)[
      $ell$ = `[rsp+8]` \
      `rdi ↦ [rsp]`, `rsi ↦ rbx`, \
      `rdx ↦ `$top$, `rsp ↦ rsp + 16`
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
        label: st[`rcx != 0`],
        label-side: right,
        label-sep: .5em,
      )
      ex(
        <b0>,
        <b2>,
        label: st[`rcx == 0`],
        label-side: left,
        label-sep: .5em,
      )
      let exit-lbl(name, v) = align(center, text(
        size: 11pt,
      )[#name \ $ell$ = #v])
      exit-node((0, 2), <b3>, ox.header, inset: .5em, exit-lbl([effect 1], `rax`))
      exit-node((1, 2), <b4>, ox.header, inset: .5em, exit-lbl([effect 2], `[rsp]`))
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


#focus-slide[Matching Effects to Goals #speaker-note(time: 0.1)[
    "We have effects. Next: goals, and matching the two to get preconditions. Linear chains first; guarded ones come after."
  ]]

// Spec authors on the SpIL slide: Lucide's `user` and `bot` icons (ISC),
// recoloured from `currentColor` to the diagram blue.
#let lucide(name, size: 1.7cm) = image(
  bytes(read("../figures/lucide-" + name + ".svg").replace(
    "currentColor",
    ox.header.to-hex(),
  )),
  format: "svg",
  height: size,
)
#let author-icons = grid(
  columns: 3,
  column-gutter: .6em,
  align: horizon,
  lucide("user"), text(size: 14pt, fill: ox.muted)[or], lucide("bot"),
)

#slide(title: [Preconditions through Matching])[
  #speaker-note(time: 0.4)[
    "SpIL has two kinds of statements. Effects, which we've just seen, say what a gadget does; the CPA computes them. Goals say what the chain must achieve; that's the spec, from a person or an agent."

    "Match the two, and you get the precondition: what must hold before the gadget. Here, `rbx` must be 40 and the stack must hold 0."

    "Effects concatenate, and goals merge, which can conflict. That's the whole algebra."
  ]
  #let lane(head, sub, foot: none, ..lines) = stack(
    spacing: .9em,
    stack(spacing: .45em, stress(head), text(size: 13pt, fill: ox.muted, sub)),
    stack(spacing: .5em, ..lines.pos()),
    if foot != none { text(size: 13pt, fill: ox.muted, foot) },
  )
  #set text(size: 16pt)
  #show raw: set text(size: 15pt)
  #align(center + horizon, fletcher.diagram(
    ..diag-fletcher,
    spacing: (2.6em, 2.2em),
    node-inset: .7em,
    {
      let n(pos, body, name, ..args) = fletcher.node(
        pos,
        body,
        name: name,
        ..args,
      )
      let plain = (stroke: none, fill: none)
      n((0, 0), diag-gadget(`mov rax, rbx`, `pop rdi`, `ret`), <g>, ..plain)
      n((0, 1), author-icons, <u>, ..plain)
      n(
        (1, 0),
        lane([Effects], [what a gadget #emph[does]], foot: [combine by concatenation], spil-effect(`rax ↦ rbx`), spil-effect(`rdi ↦ [rsp]`), spil-effect(`rsp ↦ rsp + 16`)),
        <e>,
        shape: fletcher.shapes.rect,
      )
      n(
        (1, 1),
        lane([Goals], [what a chain #emph[must achieve]], foot: [combine by merging (may conflict)], spil-goal(`rax := 40`), spil-goal(`rdi := 0`)),
        <s>,
        shape: fletcher.shapes.rect,
      )
      n((2, 0.5), stress[match], <m>, ..plain)
      n(
        (3, 0.5),
        lane([Before the gadget], [what is left to achieve], foot: [#spil-goal[goals] plus #spil-constraint[constraints] on chain data], spil-goal(`rbx := 40`), spil-constraint[`[rsp] = 0`]),
        <r>,
        shape: fletcher.shapes.rect,
      )
      fletcher.edge(<g>, <e>, "-|>", label: text(size: 13pt)[CPA], label-side: left)
      fletcher.edge(<u>, <s>, "-|>")
      fletcher.edge(<e>, <m>, "-|>")
      fletcher.edge(<s>, <m>, "-|>")
      fletcher.edge(<m>, <r>, "-|>")
    },
  ))
]

// Down-arrow from the goals after a gadget to what must hold before it, with
// the effect that rewrites them sitting on its middle. The label is placed, so
// it takes no width and the arrow stays on its column's centre; its opaque
// fill hides the shaft behind it. Used on the matching and side-effect slides.
#let effect-arrow(..effects) = box({
  fletcher.diagram(
    ..diag-fletcher,
    fletcher.edge((0, 0), (0, 2), "-|>", stroke: 1.2pt + diag.ink),
  )
  place(center + horizon, box(width: 16em, align(center, stack(
    spacing: .15em,
    ..effects.pos().map(spil-effect),
  ))))
})

#slide(title: [Matching gadgets against goals])[
  #speaker-note(time: 0.6)[
    "Four cases cover matching."

    "Discharged: `pop rax` reads from the stack, which we control. The goal becomes a constraint on the stack, and disappears."

    "Moved: `mov rax, rcx` turns the goal into one on `rcx`. Goals it doesn't touch, like `rsi`, pass through."

    "Decomposed: expressions match term by term, so `rcx + 8` against `rbx + 8` leaves `rcx := rbx`."

    "Rejected: now `rcx` must be both 5 and 6. The merge fails, and the gadget is out. So is any gadget that makes no progress."
  ]
  // One column per rule, laid out as a grid so each row lines up across the
  // rules: name, gadget, goals after, the effect that rewrites them (on the
  // arrow), and what must hold before.
  #let gad(..lines) = diag-box(inset: (x: .7em, y: .55em), stack(spacing: .55em, ..lines))
  #let col(..xs) = stack(spacing: .45em, ..xs.pos())
  #let g = spil-goal
  #align(center, text(size: 18pt)[
    What must hold #stress[before] the gadget, so the goals hold #stress[after]?
  ])
  #set text(size: 16pt)
  #show raw: set text(size: 15pt)
  #align(center + horizon, grid(
    columns: 4,
    column-gutter: 3.6em,
    row-gutter: (1.1em, 1.2em, .7em, .7em),
    align: center + horizon,
    stress[Discharged], stress[Moved], stress[Decomposed], stress[Rejected],
    gad(`pop rax`, `ret`),
    gad(`mov rax, rcx`, `ret`),
    gad(box(`lea rax, [rcx+8]`), `ret`),
    gad(`mov rax, rcx`, `ret`),
    g(`rax := 5`),
    col(g(`rax := 5`), g(`rsi := 7`)),
    g(`rax := rbx + 8`),
    col(g(`rax := 5`), g(`rcx := 6`)),
    effect-arrow(`rax ↦ [rsp]`),
    effect-arrow(`rax ↦ rcx`),
    effect-arrow(`rax ↦ rcx + 8`),
    effect-arrow(`rax ↦ rcx`),
    align(top, spil-constraint[`[rsp] = 5`]),
    align(top, col(g(`rcx := 5`), g(`rsi := 7`))),
    align(top, g(`rcx := rbx`)),
    // The clashing goals, bracketed, with the marker hung off to the right
    // (placed, so the goals stay centred under the arrow like the others).
    align(top, context {
      let gs = col(g(`rcx := 5`), g(`rcx := 6`))
      let h = measure(gs).height
      let s = 1pt + ox.danger
      box(gs + place(left + horizon, dx: 100% + .35em, stack(
        dir: ltr,
        spacing: .4em,
        box(width: .3em, height: h, stroke: (top: s, right: s, bottom: s)),
        text(size: 14pt, fill: ox.danger)[#cross-mark conflict],
      )))
    }),
  ))
]

#cols-slide(title: [Side-effect tolerance])[
  #speaker-note(time: 0.2)[
    "Gadgets often touch memory incidentally. Previous efforts have either rejected these gadgets, or accepted them while incurring considerable runtime cost. `simulacrop` is side-effect tolerant without that cost."

    "In SpIL, an incidental write is just another effect, and matching turns it into constraints: the pointer has to be controlled, and has to point at legal memory."

    "For example, `mov [rbx+8], rax` leaves `rbx` bound to a value whose `+8` is writable."
  ]
  - Gadgets often touch memory #emph[incidentally]
    - Prior tools either reject them, or accept them at considerable runtime cost @bailluet2025arcanist 
  - In SpIL it's just another effect: #spil-effect[`[rbx+8] ↦ rax`]
  - Matching makes it a #stress[constraint]: pointer controlled, memory legal
][
  // Same look as a column of the matching slide.
  #set text(size: 16pt)
  #show raw: set text(size: 15pt)
  #align(center + horizon, stack(
    spacing: .9em,
    diag-gadget(([`mov [rbx+8], rax`], diag.highlight), [`pop rdi`], [`ret`]),
    spil-goal[`rdi := 0`],
    effect-arrow(`[rbx+8] ↦ rax`, `rdi ↦ [rsp]`),
    stack(
      spacing: .45em,
      spil-goal[`rbx := b`],
      spil-constraint[`b + 8` writable],
      spil-constraint[`[rsp] = 0`],
    ),
  ))
]

#slide(title: [Branch destinations resolve themselves])[
  #speaker-note(time: 0.3)[
    "The same mechanism handles where a gadget sends control. Its exit location, ell, is just another effect, and matching constrains it like any other."

    "For `jmp rax`, `rax` just gets a goal: it must hold a bound value, `b`. Which value, the next gadget's address, is only decided when we concretise. Earlier gadgets will have to load it."

    "For a table dispatch like `jmp [r12 + rbx*8]`, every register and load in the destination gets its own variable: `r12` and `rbx` become goals, the table slot becomes a memory goal holding `b`, and a constraint says the slot is readable."

    "So we never need to find gadgets that return to the stack. The destination is chain data, and SMT picks the actual values when it concretises the chain."
  ]
  #let g = spil-goal
  #let c = spil-constraint
  // What must hold before, goals beside constraints.
  #let before(goals, cons) = grid(
    columns: 2,
    column-gutter: 1em,
    align: left + top,
    stack(spacing: .45em, ..goals),
    stack(spacing: .45em, ..cons),
  )
  #align(center, text(size: 18pt)[
    Matching turns the exit location $ell$ into #stress[chain data]
  ])
  #set text(size: 16pt)
  #show raw: set text(size: 15pt)
  #align(center + horizon, grid(
    columns: 2,
    column-gutter: 6em,
    row-gutter: (1.1em, 1.2em, .7em, .7em),
    align: center + horizon,
    stress[Register], stress[Table dispatch],
    diag-gadget([`pop rdi`], ([`jmp rax`], diag.highlight)),
    diag-gadget([`pop rdi`], ([`jmp [r12 + rbx*8]`], diag.highlight)),
    g(`rdi := 0`), g(`rdi := 0`),
    effect-arrow(`rdi ↦ [rsp]`, [$ell$ `↦ rax`]),
    effect-arrow(`rdi ↦ [rsp]`, [$ell$ `↦ [r12 + rbx*8]`]),
    align(top, before(
      (g(`rax := b`),),
      (c[`[rsp] = 0`],),
    )),
    align(top, before(
      (g(`r12 := a`), g(`rbx := i`), g(`[a + i*8] := b`)),
      (c[`[rsp] = 0`], c[`a + i*8` readable]),
    )),
  ))
]

#slide(title: [Search Frontier])[
  #speaker-note(time: 0.7)[
    "Here's the search on the running example. It's a breadth-first search over goal sets: the frontier. Start from the spec's goals and match every gadget; each match gives a new state, what must hold before that gadget."

    "Some gadgets never make it onto the frontier: `mov rdi, rax` would need `rax` to be both 0 and 40, so the merge fails."

    "And this is the key to keeping the search tractable: dominance. After `mov rax, rcx` we'd still need `rdi := 0`, plus more. But `pop rax` already reached `rdi := 0` on its own, so the bigger state can only be worse, and it's pruned. No state on the frontier dominates another: it's an antichain."

    "We stop at the first state with nothing left. The chain is that path read backwards, so the first gadget we found runs last: `pop rbx; ret`, then `mov rax, rbx; pop rdi; ret`. SMT is only used to concretise that finished chain; if it fails we drop it and carry on."

    "The closest prior work is RiscyROP, from Cloosters et al. in 2022: symbolic gadget analysis for RISC-V and ARM, which also searches backwards from the goal, but with backtracking. It scales poorly in Ropbot's evaluation."
  ]
  #let goal(..gs) = stack(spacing: .4em, ..gs.pos())
  // Columns: spec goals | gadget | frontier state | next gadget | result.
  // Rows: kept, dominated (by the row above), found, and a failed merge.
  #let frontier = fletcher.diagram(
    ..diag-fletcher,
    spacing: (1.1em, 1.4em),
    edge-stroke: diag.stroke,
    {
      let n(pos, body, name, ..args) = fletcher.node(
        pos,
        text(size: 14pt, body),
        name: name,
        inset: .5em,
        shape: fletcher.shapes.rect,
        ..args,
      )
      let gad(pos, body, name) = fletcher.node(pos, text(size: 13pt, body), name: name, stroke: none, fill: none, inset: .25em)
      let note(pos, body, c, name: none) = fletcher.node(pos, text(size: 13pt, fill: c, body), name: name, stroke: none, fill: none)
      let e(a, b, ..args) = fletcher.edge(a, b, "-|>", ..args)
      let pruned = ox.accent
      note((2, -0.8), smallcaps[frontier], ox.muted)
      n((0, 1.5), goal(`rax := 40`, `rdi := 0`), <r>)
      gad((1, 0), `pop rax; ret`, <ga>)
      gad((1, 1), `mov rax, rcx; ret`, <gc>)
      gad((1, 2), `mov rax, rbx; pop rdi; ret`, <gb>)
      gad((1, 3), `mov rdi, rax; ret`, <gd>)
      n((2, 0), `rdi := 0`, <a>)
      n(
        (2, 1),
        // The whole state is pruned: one slash from the box's top-left corner
        // to its bottom-right (steeper than a slash over the text alone).
        context {
          let body = align(center, stack(
            spacing: .75em,
            [`rcx := 40, rdi := 0`],
            text(size: 12pt, fill: pruned, weight: "bold")[pruned],
          ))
          let m = measure(body)
          box(body + place(
            top + left,
            line(
              start: (-.5em, -.5em),
              end: (m.width + .5em, m.height + .5em),
              stroke: 1.2pt + pruned,
            ),
          ))
        },
        <c>,
        fill: pruned.lighten(85%),
        stroke: 1.6pt + pruned,
      )
      n((2, 2), `rbx := 40`, <b>)
      note((2, 3), [#cross-mark merge fails: `rax := 0` vs. `rax := 40`], ox.danger)
      gad((3, 2), `pop rbx; ret`, <gb2>)
      n((4, 2), [∅ #h(.3em) chain found], <b2>, fill: ox.success.lighten(88%), stroke: 0.6pt + ox.success)
      for (gg, st) in ((<ga>, <a>), (<gc>, <c>), (<gb>, <b>)) {
        fletcher.edge(<r>, gg, stroke: diag.stroke)
        e(gg, st)
      }
      // The failed merge: tried, but never reaches the frontier.
      fletcher.edge(<r>, <gd>, stroke: (paint: ox.danger, thickness: 0.6pt, dash: "dashed"))
      // `rdi := 0` needs a subset of the goals, so it dominates.
      fletcher.edge(
        <a>,
        <c>,
        "-|>",
        bend: -55deg,
        stroke: 1.4pt + pruned,
        label: text(size: 13pt, fill: pruned, weight: "bold")[dominates],
        label-side: right,
        label-sep: .3em,
      )
      fletcher.edge(<b>, <gb2>, stroke: diag.stroke)
      e(<gb2>, <b2>)
    },
  )
  #align(center + horizon, stack(
    spacing: 1.2em,
    frontier,
    diag-label[Breadth-first over goal sets. First gadget found #stress[runs last]. Closest prior work: RiscyROP @cloosters2022riscyrop],
  ))
]

#cols-slide(title: [Output: Patches], columns: (1fr, 1fr))[
  #speaker-note(time: 0.4)[
    "Last piece of the linear story: what the search outputs. We borrow Ropbot's idea of a patch: the stretch of the chain's stack that a chain owns. Each gadget reads its values and its next PC at fixed offsets in it, measured from a virtual PC, which needn't be the stack pointer."
    "Patches are constructed so that concatenating them in space concatenates their effects in time."

    "The output of our linear synthesis is a patch. Our patches hold SpIL equality constraints, which
    embody discharged SpIL goals."

    ""
  ]
  #stress[Patch] (from Ropbot @zeng2026ropbot): a stretch of stack owned by a chain
  - Constructed so that concatenating patches in space concatenates chains in time:
    $ underbrace(p_1 dot p_2, "adjacent in memory") quad arrow.r.double quad underbrace(Phi_1 ";" Phi_2, "their effects, in sequence") $
  #v(.4em)
  - Linear synthesis #stress[outputs a patch]
  - Ours hold #stress[SpIL equality constraints]

][
  #align(center + horizon, stack(
    spacing: .7em,
    image("../figures/patch-basic.pdf", width: 100%),
    diag-label[One gadget's patch: its data and next PC at offsets from vPC],
    v(.8em),
    image("../figures/patch-concat.pdf", width: 100%),
    diag-label[Adjacent patches: gadget $k$'s next PC is gadget $k + 1$],
  ))
]

#focus-slide[Guarded Synthesis #speaker-note(time: 0.1)[
    "Now the branching-time part of the title: guarded chains."
  ]]

#slide(title: [Guarded chains])[
  #speaker-note(time: 0.4)[
    "Guarded chains follow Dijkstra's guarded commands: if a predicate over the chain's runtime state holds, run one chain; otherwise, run the other. The arms are ordinary chains, and they can nest."

    "Why would you want this? Failure handling, like exiting if `mmap` returns -1. Or targeting, like only spawning a shell when running as root."

    "No other tool can even express these specs."
  ]
  #let case(head, body) = box(
    width: 100%,
    fill: ox.surface,
    radius: 3pt,
    inset: (x: 1em, y: .8em),
    align(center, stack(spacing: .6em, stress(head), body)),
  )
  #align(center + horizon, stack(
    spacing: 1.4em,
    text(size: 32pt)[$"if" f(v) "then" C_1 "else" C_2$],
    diag-label[After Dijkstra's guarded commands: $f(v)$ is checked at #emph[runtime], and arms may nest],
    v(1.2em),
    box(width: 80%, grid(
      columns: (1fr, 1fr),
      column-gutter: 1.5em,
      case[Failure handling][`mmap` fails #sym.arrow `exit`],
      case[Targeting][`geteuid() == 0` #sym.arrow shell],
    )),
    v(.8em),
    text(size: 20pt)[No other tool can #emph[express] these],
  ))
]

#slide(title: [Building a guarded chain])[
  #speaker-note(time: 0.3)[
    "Three ingredients: a guard gadget, two controllable exits chosen by a comparison, and the two arms, each an ordinary compiled chain."

    "Four steps put them together. Synthesise a prefix ending in the guard gadget; schedule the arms so they don't overlap; pad the gaps; and merge everything into one guarded patch. Only the two tinted steps call linear synthesis; scheduling and merging are cheap, syntactic checks."
  ]
  // Ingredients (white boxes) feed a four-step pipeline that ends in one chain.
  // Steps that invoke linear synthesis are tinted in simulacrop's colour.
  #let synth = ox.paper2
  #let build-fig = cetz.canvas(length: 1cm, {
    import cetz.draw: *
    let (bw, bh, gap) = (4.3, 1.3, 0.9)
    let xs = range(5).map(i => i * (bw + gap))
    let ih = 1.2
    let (ys, yi, ye) = (0, 2.5, -2.5 + 1.3 - 1.2)
    let arrow = (stroke: diag.stroke, mark: diag.mark)
    let box-at(x, y, body, fill: diag.fill, stroke: diag.stroke, h: bh) = {
      rect((x, y), (x + bw, y + h), fill: fill, stroke: stroke, radius: diag.radius)
      content((x + bw / 2, y + h / 2), body)
    }
    // Steps, each with a solid numbered badge; 1 and 3 run linear synthesis.
    let steps = ([Guard prefix], [Schedule], [Pad], [Merge])
    for (k, label) in steps.enumerate() {
      let x = xs.at(k)
      let is-synth = k in (0, 2)
      box-at(
        x,
        ys,
        none,
        fill: if is-synth { synth.lighten(82%) } else { diag.fill },
        stroke: if is-synth { diag.stroke.thickness + synth } else { diag.stroke },
      )
      let badge = if is-synth { synth } else { diag.node }
      circle((x + 0.5, ys + bh / 2), radius: 0.3, fill: badge, stroke: none)
      content((x + 0.5, ys + bh / 2), text(
        size: 13pt,
        weight: "bold",
        fill: diag.on-node,
        str(k + 1),
      ))
      content((x + 0.95, ys + bh / 2), anchor: "west", text(size: 15pt, label))
      if k < 3 {
        line((x + bw + 0.1, ys + bh / 2), (xs.at(k + 1) - 0.1, ys + bh / 2), ..arrow)
      }
    }
    // Output.
    line((xs.at(3) + bw + 0.1, ys + bh / 2), (xs.at(4) - 0.1, ys + bh / 2), ..arrow)
    box-at(
      xs.at(4),
      ys,
      align(center, text(size: 15pt)[one guarded\ patch]),
      fill: ox.success.lighten(88%),
      stroke: diag.stroke.thickness + ox.success,
    )
    // Ingredients: white boxes. Guard gadget above step 1; the If arm above
    // Schedule and the Else arm below it.
    let ing(cx, y, body, up: false) = {
      let w = bw * 0.82
      rect((cx - w / 2, y), (cx + w / 2, y + ih), fill: white, stroke: diag.stroke, radius: diag.radius)
      content((cx, y + ih / 2), text(size: 15pt, body))
      if up {
        line((cx, y + ih + 0.1), (cx, ys - 0.1), ..arrow)
      } else {
        line((cx, y - 0.1), (cx, ys + bh + 0.1), ..arrow)
      }
    }
    ing(xs.at(0) + bw / 2, yi, [Guard gadget])
    ing(xs.at(1) + bw / 2, yi, [If $C_1$])
    ing(xs.at(1) + bw / 2, ye, [Else $C_2$], up: true)
  })
  #let key(fill, stroke, body) = box(baseline: 15%, rect(
    width: .9em,
    height: .9em,
    fill: fill,
    stroke: stroke,
    radius: 2pt,
  )) + h(.4em) + body
  #align(center + horizon, stack(
    spacing: 1.4em,
    build-fig,
    diag-label[
      #key(synth.lighten(82%), 0.6pt + synth)[invokes linear synthesis]
      #h(2em)
      #key(diag.fill, diag.stroke)[syntactic]
    ],
  ))
]

#slide(title: [Step 1: the guard prefix])[
  #speaker-note(time: 0.5)[
    "Step one, the guard prefix, is built around a guard gadget: one whose two exits are chosen by a comparison. Here's the one from the CPA slide, as a CFG: if `rcx` is zero it returns, reading its target from the stack; otherwise it jumps to `rax`."

    "Each part of it becomes part of a synthesis query. The guard is just a SpIL value, so matching it against the spec's guard gives a goal: `rcx` must hold what `rdi` holds."

    "Then each exit has to land on the right arm. The `ret` exit already reads its target from the stack, so that's just a constraint: the stack holds the address of C1. The `jmp rax` exit needs `rax` to point at C2: one more goal."

    "That's an ordinary linear synthesis query. Solve it, append the gadget, and you have the guard prefix. If that fails, we also try the negated guard with the arms swapped. Real guard gadgets are common wherever code dispatches through function pointers, like the `__libc_csu_init` loop."
  ]
  // One colour per part of the gadget's CFG, reused on the query row it produces.
  #let (cg, c1, c2) = (ox.accent, ox.success, ox.header)
  #let chip(c, body) = box(
    fill: c.lighten(85%),
    stroke: 0.6pt + c,
    inset: (x: .45em, y: .3em),
    radius: 2pt,
    body,
  )
  #let to = text(fill: ox.muted, sym.arrow.r)
  #let cfg = fletcher.diagram(
    ..diag-fletcher,
    spacing: (1.2em, 2.2em),
    edge-stroke: diag.stroke,
    {
      let n(pos, body, name, ..args) = fletcher.node(
        pos,
        text(size: 15pt, body),
        name: name,
        inset: .55em,
        ..args,
      )
      n((0.5, 0), stack(spacing: .35em, `test rcx, rcx`, `jz L`), <b0>, fill: cg.lighten(85%), stroke: 0.6pt + cg)
      n((1, 1), `jmp rax`, <b1>)
      n((0, 1), `L: ret`, <b2>)
      n((1, 2), [to `rax`], <x1>, fill: c2.lighten(85%), stroke: 0.6pt + c2)
      n((0, 2), [to `[rsp]`], <x2>, fill: c1.lighten(85%), stroke: 0.6pt + c1)
      ex(<b0>, <b1>, label: text(size: 13pt)[`rcx != 0`], label-side: left, label-sep: .4em)
      ex(<b0>, <b2>, label: text(size: 13pt)[`rcx == 0`], label-side: right, label-sep: .4em)
      ex(<b1>, <x1>)
      ex(<b2>, <x2>)
    },
  )
  // Plain code here: the colours, not syntax highlighting, carry the mapping.
  #asm-plain(grid(
    columns: (auto, 1fr),
    column-gutter: 3em,
    align: horizon,
    align(center, stack(
      spacing: .7em,
      text(size: 14pt, fill: ox.muted)[spec],
      text(size: 18pt)[$"if" #raw("rdi == 0") "then" C_1 "else" C_2$],
      v(1em),
      text(size: 14pt, fill: ox.muted)[guard gadget],
      cfg,
    )),
    {
      set text(size: 18pt)
      table(
        columns: (auto, auto, auto),
        align: (left + horizon, center + horizon, left + horizon),
        inset: (x: .5em, y: .6em),
        table.header(
          text(size: 14pt, fill: ox.muted)[from the gadget],
          [],
          text(size: 14pt, fill: ox.muted)[guard-prefix query],
        ),
        chip(cg)[guard `rcx == 0`], to, spil-goal[`rcx := rdi`],
        chip(c1)[exit to `[rsp]`], to, spil-constraint[`[rsp] = &C₁`],
        chip(c2)[exit to `rax`], to, spil-goal[`rax := &C₂`],
      )
      v(.6em)
      grayed(text-size: 17pt)[Solve with #stress[linear synthesis], then append the gadget]
    },
  ))
]

#slide(title: [The guard prefix: two patches])[
  #speaker-note(time: 0.2)[
    "So step one actually gives us two patches, one per exit of the guard gadget. They start at the same address and share the prefix's constraints, but end at different destinations and advance the vPC by different amounts. Steps two and three lay each arm onto its own patch."
  ]
  #align(center + horizon, stack(
    spacing: 1.2em,
    image("../figures/divergent-patches.pdf", width: 85%),
    diag-label[#stress[Two patches] sharing a prefix: same start and constraints,\ different destinations and vPC shifts],
  ))
]

#cols-slide(title: [Steps 2–3: scheduling and padding], columns: (1fr, 1.35fr))[
  #speaker-note(time: 0.4)[
    "With the prefix fixed, the shorter path's arm slides right one offset at a time until it no longer overlaps the other path. That check is purely syntactic."

    "Each gap gets a padding chain that just advances the virtual PC by the size of the gap: one more linear synthesis query. Padding is memoised by gap size, and skipped after a call that never returns."
  ]
  #set align(horizon)
  #stress[Schedule] #muted[(syntactic)]

  Slide the shorter arm right until nothing overlaps
  #v(1.2em)
  #stress[Pad] #muted[(linear synthesis)]

  Fill each gap: #box[`vPC := vPC + k`]
][
  #align(center + horizon, image(
    "../figures/guarded-scheduling.pdf",
    width: 100%,
  ))
]

#slide(title: [Step 4: the guarded patch])[
  #speaker-note(time: 0.2)[
    "Step four, the merge. Prefix, arms and padding now all share one patch, and both paths are padded to the same length."

    "They never constrain the same offset differently, so a single byte string serves either branch."
  ]
  #align(center + horizon, stack(
    spacing: 1.2em,
    image("../figures/guarded-patch.pdf", width: 92%),
  ))
]

#cols-slide(title: [What is new in simulacrop?], columns: (2fr, 1fr))[
  #speaker-note(time: 0.2)[
    "So what's new in `simulacrop`? First and foremost, practical guarded synthesis: specs no other tool can express. Supporting it: the gadget CPA, which makes branching gadgets cheap; the SpIL algebra, which goes beyond data movement; and the precondition search, which handles those richer specs at scale."

    "It builds on the CPA framework and Ropbot's patches."
  ]
  #set text(size: 20pt)
  #set align(horizon)
  #table(
    columns: (auto, auto),
    stroke: none,
    inset: (x: .6em, y: .6em),
    table.header(stress[Contribution], stress[Addresses]),
    table.hline(stroke: 0.6pt + ox.rule),
    table.cell(fill: ox.paper2.lighten(88%))[#stress[Guarded synthesis]],
    table.cell(fill: ox.paper2.lighten(88%))[Specs no tool can express],
    stress[Gadget CPA], [Costly branching gadgets],
    stress[SpIL algebra], [Narrow specs],
    stress[Precondition search], [Richer specs, at scale],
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

    "On flexibility: both are side-effect tolerant and avoid architecture-specific assumptions, but only `simulacrop` handles multi-block and guard gadgets."

    "I would say that overall, crackers ended up a disappointment, but simulacrop met all my goals."
  ]
  // ✓ met · ~ partly met · ✗ not met. Columns coloured by paper.
  #let mark(fill, body) = text(size: 1.35em, fill: fill, weight: "bold", body)
  #let yes = mark(ox.success, check-mark)
  #let part = mark(ox.oxsienna)[\~]
  #let no = mark(ox.danger, cross-mark)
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
    ..row([Side-effect tolerant], yes, yes),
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
// How many linear tasks we build chains faster on, e.g. "5 of 7".
#let n-faster = speedups.filter(m => m.value != none and m.value > 1).len()
#let faster-count = if n-faster == speedups.len() [every task] else [#n-faster of #speedups.len() tasks]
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
  - #stress[Linear]: Ropbot's benchmark (built on `crackers`')
  - #stress[Guarded] tasks, new:
    - `g.facefeed`: if `rax == 0` then `facefeed` else `ca11ab1e(0)`
    - `g.mmap`: `mmap`; on $-1$, `exit(1)` #muted[(failure handling)]
    - `g.execve`: shell only if `geteuid() == 0` #muted[(targeting)]
    - `g.dup`: check both `dup2` results
    - `g.dup+root`: plus a root check: #stress[3 nested guards]
  - `g.facefeed` on all 4 architectures; the rest on x64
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
  #speaker-note(time: 0.4)[
    "Guarded `g.facefeed` is in the same ballpark on every architecture: #pct(get("rel.guarded_facefeed.aarch64.score")) to #pct(get("rel.guarded_facefeed.x64.score")) of linear's successes."

    "On the other x64 tasks, bigger binaries did better: more code, more guard gadgets, more opportunities for success."

    "`g.dup+root` is the extreme. Its binaries average about 7 MB, and nearly every one that works linearly also works guarded, with three nested guard, though the runtime is slower."
  ]
  #set text(size: 17pt)
  #let ok(body) = text(fill: ox.success, weight: "bold", body)
  // One row per guarded run.
  #let row(label, target, arch) = {
    let p = "gua." + target + "." + arch
    let r = "rel." + target + "." + arch
    (
      label,
      [#arch],
      num(p + ".n"),
      num(p + ".generated"),
      ok(num(p + ".verified")),
      num(p + ".invalid"),
      if arch not in res.tables.rel.at(target, default: (:)) { na } else {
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
    ..row([`g.execve`], "guarded_execve", "x64"),
    ..row([`g.dup`], "guarded_dup", "x64"),
    ..row([`g.dup+root`], "guarded_dup_geteuid", "x64"),
  ))
  #align(
    center,
    diag-label[vs. linear = guarded verified / linear verified on the same binaries. #wip-note],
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
    diag-label[Verified chains of 339],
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
    Linear specs give us an opportunity to compare simulacrop directly against linear-only tools.
    On the standard linear tasks, `simulacrop` is level with Ropbot, the current state of the art, and well ahead on #lin-wins-names.

    "On x64 we also ran Arcanist, exrop and `crackers`; Ropbot is the strongest of them, so that's the comparison shown."

    "This shows that our approach succeeds in increasing expressive power and flexibility without harming its scalability."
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
      - Chain build faster on #faster-count once gadgets are collected
      - Also ran other tools
        - Arcanist, exrop, `crackers`, #wip[RiscyROP], #wip[SGC]
    ],
  )
  #align(
    center,
    diag-label[Verified linear chains; bold: $>=$10% ahead of Ropbot. #wip-note],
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
// Which submission a fix went into: S&P feedback was addressed in the USENIX
// version; USENIX feedback is addressed for WOOT.
// `size: none` inherits the surrounding size. A smaller tag is raised so its
// caps are centred on the surrounding caps rather than sitting on the baseline.
#let sub-tag(fill, body, size: 12pt) = context {
  let outer = text.size
  let inner = if size == none { outer } else { size }
  let raise = calc.max(0.35 * (outer - inner), 0pt)
  box(
    fill: fill.lighten(85%),
    radius: 2pt,
    inset: (x: .3 * inner, y: .15 * inner),
    baseline: .15 * inner - raise,
    text(size: inner, fill: fill, weight: "medium", body),
  )
}
#let sp = sub-tag(ox.oxsienna)[S&P ’27]
#let usenix = sub-tag(ox.paper2)[USENIX ’27]
#let woot = sub-tag(ox.ongoing)[WOOT ’27]
// On a fix: the version it went into.
#let in-usenix = sub-tag(ox.paper2)[#sym.arrow USENIX ’27]
#let for-woot = sub-tag(ox.ongoing)[#sym.arrow WOOT ’27]
// Two top-aligned columns, so both headings sit on the same line.
#let feedback-slide(title: none, quotes: (), when: none, response) = slide(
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
      #col-head[What changed] #h(.3em) #when
      #v(.3em)
      #set text(size: 21pt)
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

    "The rounds build on each other. What S&P asked for went into the USENIX version, and what USENIX asked for is going into WOOT. Each colour is one version of the paper: quotes are tagged with who said them, and an arrow tag means the change went into that version."

    "There are six concrete asks. I'll take them one at a time."
  ]
  #align(center, text(size: 16pt)[
    // Drop the arrows to the tags' visual centre.
    #let to = text(baseline: .1em, sym.arrow)
    #sub-tag(ox.oxsienna, size: none)[S&P ’27] #to #sub-tag(ox.paper2, size: none)[USENIX ’27] #to #sub-tag(ox.ongoing, size: none)[WOOT ’27]
  ])
  #v(.4em)
  #set text(size: 17pt)
  #align(center + horizon, table(
    columns: (auto, auto, 1fr),
    align: (left + horizon, left + horizon, left + horizon),
    stroke: none,
    inset: (x: .6em, y: .5em),
    table.header(stress[Venue], stress[Scores], stress[Said well of it]),
    table.hline(stroke: 0.6pt + ox.rule),
    [#sp],
    [Weak reject ×2],
    [“correct (and cool!)”; “very well written”; “a valuable step forward”],
    [#usenix],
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
  title: [1\. Soundness Issue in Guarded Synthesis],
  when: for-woot,
  quotes: (
    (
      [#usenix Rev. A],
      [This tests 2\*x == 0 modulo 2#super[32], which also holds for x = 0x80000000.],
    ),
    (
      [#usenix Rev. A],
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
  #set text(size: 19pt)
  #set list(spacing: .5em)
  #bug[Bug 1: the simplifier]
  - #box[$x + x = 0 arrow.r.double x = 0$] #stress[removed]
  - All rules #stress[z3-checked] on random terms
  #v(.2em)
  #bug[Bug 2: the validator]
  - Concrete #sym.arrow #stress[symbolic] guard input
  - #stress[Catches the paper's unsound chain]
  #v(.1em)
  #align(center, text(size: 18pt)[
    x64 `g.facefeed`: #text(fill: ox.success, weight: "bold")[#num("gua.guarded_facefeed.x64.verified") verified], #num("gua.guarded_facefeed.x64.invalid") invalid
  ])
]

#feedback-slide(
  title: [2\. CPA Ablations],
  when: in-usenix,
  quotes: (
    (
      [#sp Rev. B],
      [The CPA part is not evaluated — the paper claims it allows the tool to be much faster.],
    ),
  ),
)[
  #speaker-note(time: 0.3)[
    "S&P asked what the CPA actually buys, so the USENIX version added an ablation: turn its features off one at a time. USENIX didn't raise it again."

    "On ARM, where useful gadgets are scarce, it matters a lot: single-block gadgets only costs #abl-loss("B") of chains, and dropping gadgets with side-effects costs #abl-loss("C"). A larger block bound gains at most #a-gain, and times out more."
  ]
  - CPA #stress[ablation]: switch features off
  - aarch64 `facefeed`:
    - Single-block only: #text(fill: ox.danger)[#abl-loss("B")]
    - No side-effects: #text(fill: ox.danger)[#abl-loss("C")]
  - Larger bound: $<=$ #a-gain, more timeouts
]

#feedback-slide(
  title: [3\. Guarded Synthesis Competitors],
  quotes: (
    (
      [#sp Rev. B],
      [As arcanist and ropbot are reported to be able to use conditional gadgets, they should be considered for the guarded command synthesis evaluation.],
    ),
  ),
)[
  #speaker-note(time: 0.2)[
    "This reviewer conflated two things."

    "Arcanist and Ropbot can use a gadget that contains a branch, but they can't express a spec that branches. There's nothing to give them."

    "The one tool that can express it is `ropc`, so we compared against that, and it produces no chains."
  ]
  - Conditional #emph[gadgets] $!=$ conditional #emph[goals]
  - Only `ropc` can express one: #for-woot
    #align(center, text(size: 20pt)[
      `ropc` #text(fill: ox.danger)[0] vs. #text(fill: ox.success, weight: "bold")[40] verified `g.facefeed`
    ])
]

#feedback-slide(
  title: [4\. Guarded Synthesis Motivation and Evidence],
  quotes: (
    (
      [#sp Rev. A],
      [In what scenarios would I use Simulac-ROP's guarded CR capability?],
    ),
    (
      [#usenix Rev. A],
      [The guarded experiments provide limited evidence for general conditional composition and its scalability.],
    ),
  ),
)[
  #speaker-note(time: 0.4)[
    "Two questions here: why would you want this, and does it scale."

    "Why: failure handling and targeting. And we have a real exploit: the wget bug, CVE-2017-13089, with a chain that only creates a file if the process is root."

    "How far: S&P's complaint was that we only had two guarded scenarios. That's why the USENIX version has five, including three levels of nesting, on four architectures, plus the wget case study."

    "USENIX still found that range thin, so finding more real-world cases is part of the plan for WOOT."
  ]
  - Uses: #stress[failure handling], #stress[targeting]
  - wget CVE-2017-13089 #in-usenix
  - 2 #sym.arrow #stress[5 tasks], #stress[3-deep] nesting #in-usenix
  - More real-world cases #for-woot
]

#feedback-slide(
  title: [5\. Linear Performance vs State of the Art],
  quotes: (
    (
      [#sp Rev. B],
      [Experiments on linear chains seem to suggest that ropbot performs better than your approach. Do you agree?],
    ),
    (
      [#usenix Rev. B],
      [The interest of this part of the work seems anyway marginal, as its performance are in line with ROPBOT.],
    ),
    (
      [#usenix Rev. A],
      [RiscyROP deserves a direct comparison … its absence makes the linear and multi-architecture contributions harder to assess.],
    ),
  ),
)[
  #speaker-note(time: 0.4)[
    "Several reviewers said our linear synthesis is no better than Ropbot. On the current numbers we do beat it: about #lin-gain more verified chains across all seven tasks, and chain building is faster on #faster-count, by up to #max-speedup."

    "But the gain is uneven. We're well ahead on #lin-wins-names, and level with Ropbot everywhere else."

    "So we disagree that it's no better. But a gain concentrated in a few tasks isn't a headline, and it shouldn't be one."

    "S&P also said one competitor wasn't enough, so the USENIX version added Arcanist, exrop and `crackers` on x64. Then a USENIX reviewer asked, rightly, why we left out RiscyROP, the closest prior work: P-Code gadget analysis with a backwards search, on ARM and RISC-V. We're adding that comparison now on aarch64 and riscv."

    "Which leads to the last point."
  ]
  #align(center, text(size: 22pt)[
    #text(fill: ox.paper2, weight: "bold")[#res.fmt(lin-total("simulacrop"))] vs. #res.fmt(lin-total("ropbot")) #muted[(#pct(res.change(lin-total("simulacrop"), lin-total("ropbot")), signed: true))]
  ])
  #align(center, text(size: 14pt, fill: ox.muted)[verified chains, `simulacrop` vs. Ropbot])
  #set text(size: 20pt)
  - Significant performance gains between each review cycle
  - $+$ Arcanist, exrop, crackers #in-usenix
  - $+$ #stress[RiscyROP], ropc #for-woot
  - De-emphasize linear synthesis #for-woot
    - Even large gains would likely be unconvincing
]

#feedback-slide(
  title: [6\. Positioning and Scope],
  when: for-woot,
  quotes: (
    (
      [#usenix Rev. B],
      [The paper chases far too many goals at the same time … Three unfinished contributions do not make a solid one.],
    ),
  ),
)[
  #speaker-note(time: 0.2)[
    "Finally, scope. The reviewer was right that the paper read as three contributions competing for space, and the linear results are part of why."

    "The revision has one claim: guarded synthesis. The CPA and the SpIL algebra are presented as what makes it possible, and are evaluated as such in the ablation. Linear synthesis is the baseline. That's what goes to WOOT."
  ]
  - #stress[One claim]: first practical non-linear CR synthesizer
  - Linear comparison $->$ appendix
]
