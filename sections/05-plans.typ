#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox

#title-slide[Plans for Submission #speaker-note(time: 0.1)[
    "Finally: what's left, and how it gets submitted."
  ]]

#slide(title: [Remaining Work])[
  #speaker-note(time: 0.4)[
    "The evaluation is organised around four research questions, and all four are in progress for the WOOT submission."

    "Some pieces are already done: the CPA ablation, the five-tool linear comparison, sound guarded validation, and the wget case study, CVE-2017-13089."

    "Still to come: RiscyROP on ARM and RISC-V, more real-world CVEs (paper if in time, otherwise the dissertation), and scaling with goal-set size and nesting depth."

    "On performance, guard prefix searches were spending their budget on candidates that could never pass the final check. Fixing that has cut timeouts, and the full re-run is going now."
  ]
  // One row per question the evaluation chapter / paper must answer.
  #let st(fill, body) = text(size: .8em, fill: fill, weight: "medium", body)
  #let wip-st = st(ox.oxsienna)[in progress]
  #let wip-no = st(ox.oxashgrey)[Not started]
  #set text(size: 17pt)
  #align(center + horizon, table(
    columns: (auto, 1fr, auto),
    align: (left + horizon, left + horizon, center + horizon),
    inset: (x: .6em, y: .45em),
    table.header(stress[Question], stress[Task/Experiment], stress[Status]),
    table.hline(stroke: 0.6pt + ox.rule),
    [RQ1: Realism],
    [Can we find more compelling existing CVEs that can show the benefits of guarded synthesis?],
    wip-st,
    [RQ2: Missing Evals],
    [Benchmark ropc #muted[(done)] and RiscyROP],
    wip-st,
    [RQ3: Re-baseline ],
    [I have recent improvements to the tool that merit re-running its evaluations.],
    wip-st,
    [RQ4: Crackers 2? ],
    [Experiment with using CPA to find gadgets and then attempting Crackers' synthesis algorithm?],
    wip-no,
    [RQ5: E-Graphs? ],
    [Replace Antichain Pruning with E-Graphs over goals?],
    wip-no,
  ))
]

// ── Publication plans ───────────────────────────────────────────────────

#slide(title: [Publication plan])[
  #speaker-note(time: 0.2)[
    "Here's how this maps onto publications. `crackers` is published at USENIX Security '25, and feeds chapters 3 to 5."

    "`simulacrop`, refocused on guarded synthesis, goes to USENIX WOOT '27 in December, after the S&P and USENIX rejections. That covers chapters 6 to 8."

    "If WOOT says no, the fallback is RAID or ACSAC '27, and I'll release a preprint and the code regardless. The thesis doesn't depend on acceptance."
  ]
  #set text(size: 17pt)
  #let tool(c, name) = text(font: mono-font, fill: c, weight: "medium", name)
  #align(center + horizon, table(
    columns: (auto, auto, 1fr, auto),
    align: (left + horizon,) * 4,
    inset: (x: .6em, y: .55em),
    table.header(stress[Work], stress[Venue], stress[Status], stress[Thesis]),
    table.hline(stroke: 0.6pt + ox.rule),
    tool(ox.paper1)[crackers],
    [USENIX Security ’25],
    text(fill: ox.success)[Published (Aug 2025)],
    [Ch. 3--5],

    tool(ox.paper2)[simulacrop],
    [USENIX WOOT ’27],
    [Refocused on guarded synthesis; submit 17 Dec 2026, notification Feb 2027],
    [Ch. 3, 6--8],
  ))
  #v(.6em)
  #grayed(text-size: 18pt)[
    If WOOT says no: RAID or ACSAC ’27, with preprint + code release regardless
  ]
]

// ── Thesis submission ───────────────────────────────────────────────────

#slide(title: [Thesis structure])[
  #speaker-note(time: 0.2)[
    "The thesis has nine chapters. Background, P-Code modelling and conflict-driven synthesis are drafted; the introduction and goal-directed synthesis are in progress."

    "The rest are outlines, but each one maps onto a written paper, so it's mostly porting and expanding rather than new writing."
  ]
  // Word counts as of 27 Nov 2026 (dissertation/text/ch*.tex).
  #let st(fill, body) = text(size: .8em, fill: fill, weight: "medium", body)
  #let drafted = st(ox.success)[drafted]
  #let partial = st(ox.oxsienna)[in progress]
  #let stub = st(ox.danger)[outline]
  #let src(c, name) = text(font: mono-font, size: .85em, fill: c, name)
  #set text(size: 16pt)
  #align(center + horizon, table(
    columns: (auto, auto, auto, auto),
    align: (right + horizon, left + horizon, left + horizon, center + horizon),
    inset: (x: .6em, y: .32em),
    table.header([], stress[Chapter], stress[Source], stress[Status]),
    table.hline(stroke: 0.6pt + ox.rule),
    [1], [Introduction], [], drafted,
    [2], [Background], [], drafted,
    [3], [P-Code Modeling], src(ox.paper1)[crackers], drafted,
    [4], [Conflict-Driven Synthesis], src(ox.paper1)[crackers], drafted,
    [5], [Evaluation: Conflict-Driven], src(ox.paper1)[crackers], stub,
    [6], [Goal-Directed Synthesis], src(ox.paper2)[simulacrop], partial,
    [7], [Guarded Synthesis], src(ox.paper2)[simulacrop], stub,
    [8], [Evaluation: Goal-Directed], src(ox.paper2)[simulacrop], stub,
    [9], [Prospects], [], stub,
  ))
]

#slide(title: [Submission timeline])[
  #speaker-note(time: 0.4, check: true)[
    "Code freeze is at the WOOT deadline, 17 December. After that, it's all writing."

    "Chapter 5 over December and January, chapters 6 to 8 in January, the introduction and prospects in February, and a full draft to Tom by the end of February."

    "Then revisions in March, submission at the end of Hilary, and a viva around June."

    - All dates are provisional; say plainly if any feel tight.

    "To wrap up: P-Code as the foundation, then conflict-driven synthesis, then goal-directed and guarded synthesis, and now finishing the evaluation for WOOT. Thanks, and I'm happy to take questions."
  ]
  // All dates provisional. WOOT ’27 cycle 1: due 17 Dec 2026 (AoE), notification Feb 2027.
  // Code freeze at the WOOT deadline; everything after is writing. Hilary 2027
  // full term is 17 Jan -- 13 Mar: draft to supervisor and submission both fall in it.
  #align(center + horizon, box(width: 92%, gantt(
    start: (2026, 12),
    end: (2027, 6),
    gt-group[Research],
    gt-task(
      (2026, 12),
      (2026, 12),
      color: ox.ongoing,
    )[Experiments (for WOOT)],
    gt-group[Publication],
    gt-milestone((2026, 12))[`simulacrop` → WOOT ’27 (17 Dec)],
    gt-milestone((2027, 2))[WOOT notification],
    gt-group[Thesis],
    gt-task((2026, 12), (2027, 1), color: ox.paper1)[Ch. 5 (from `crackers`)],
    gt-task((2027, 1), (2027, 1), color: ox.paper2)[Ch. 6--8],
    gt-task((2027, 2), (2027, 2), color: ox.oxsienna)[Ch. 1, 9, polish],
    gt-milestone((2027, 2))[Full draft to supervisor],
    gt-task((2027, 3), (2027, 3), color: ox.oxsienna)[Revisions],
    gt-milestone(key: true, (2027, 3))[Submission (end of Hilary)],
    gt-milestone((2027, 6))[Viva],
    gt-group[Term],
    gt-task((2027, 1), (2027, 3), color: ox.rule.darken(15%))[Hilary 2027],
  )))
]
