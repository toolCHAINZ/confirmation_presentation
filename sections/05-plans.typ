#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox

#title-slide[Plans for Submission #speaker-note(time: 0.1)[
    - What's left, and how it gets submitted.
  ]]

// ── Remaining work ──────────────────────────────────────────────────────

#cols-slide(title: [Remaining work])[
  #speaker-note(time: 0.5)[
    - Frame this as the direct response to the reviews.
    - Code: sound guarded validation, checking each prefix link against both the taken and not-taken paths; preservation obligations, so an arm's inputs survive the prefix and padding; and a release with a Dockerised benchmark.
    - Experiments: add RiscyROP, run Arcanist and Ropbot on guarded tasks, rerun the guarded suite under path-symbolic validation with more real-world guards, and measure scaling.
  ]
  #stress[Code changes]
  - Sound guarded validation: check each prefix link against the guard's taken / not-taken paths
  - Preservation obligations: an arm's inputs must survive the guard prefix and padding
  - Release `simulacrop` + Dockerised benchmark (ropbot dataset, angr validator)
][
  #stress[Experiments]
  - Add RiscyROP (aarch64, riscv); run Arcanist and ropbot on guarded tasks
  - Re-run guarded suite under path-symbolic validation; real-world guards beyond wget
  - Scaling with goal-set size and guard nesting depth
]

#slide(title: [Evaluation plan])[
  #speaker-note(time: 0.25)[
    - Four research questions: expressiveness and performance are partly done; scale and guarded chains haven't started.
    - Guarded chains get path-symbolic revalidation plus the wget CVE-2017-13089 case study and more real targets.
  ]
  // One row per question the evaluation chapter / paper must answer.
  #let st(fill, body) = text(size: .8em, fill: fill, weight: "medium", body)
  #let done = st(ox.success)[done]
  #let partial = st(ox.oxsienna)[partial]
  #let todo-st = st(ox.danger)[not started]
  #set text(size: 17pt)
  #align(center + horizon, table(
    columns: (auto, 1fr, auto),
    align: (left + horizon, left + horizon, center + horizon),
    inset: (x: .6em, y: .45em),
    table.header(stress[Question], stress[Experiment], stress[Status]),
    table.hline(stroke: 0.6pt + ox.rule),
    [RQ1: Expressiveness],
    [Spec-mechanism comparison table across tools; non-trivial SpIL goals],
    partial,
    [RQ2: Performance],
    [Linear suite vs. ropbot, Arcanist, exrop, `crackers`; CPA ablation],
    partial,
    [RQ3: Scale],
    [Time and success vs. goal-set size and guard nesting depth],
    todo-st,
    [RQ4: Guarded chains],
    [Path-symbolic revalidation; wget CVE-2017-13089 and further real targets],
    todo-st,
  ))
]

// ── Publication plans ───────────────────────────────────────────────────

#slide(title: [Publication plan])[
  #speaker-note(time: 0.25)[
    - `crackers` is published at USENIX Security '25 and feeds chapters 3 to 5.
    - `simulacrop` goes to USENIX WOOT '27 around December, after the S&P and USENIX rejections; chapters 6 and 8.
    - Guarded synthesis becomes a separate third paper, CCS '27 or USENIX Security '28, once its validation is sound; chapter 7.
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
    [Revising after S&P ’27 and USENIX Sec ’27; submit \~Dec 2026],
    [Ch. 6, 8],

    tool(ox.ongoing)[guarded synthesis],
    [CCS ’27 or USENIX Sec ’28],
    [Separate third paper, once guarded validation is sound],
    [Ch. 7],
  ))
]

#cols-slide(title: [Revising simulacrop], columns: (1fr, 1fr, 1.2fr))[
  #speaker-note(time: 0.5)[
    - Reviewers said: too many contributions, unclear novelty against Ropbot, Arcanist and RiscyROP; guarded chains unsound; CPA and SpIL not evaluated.
    - So: split off guarded synthesis, make validation sound and revalidate everything, add an ablation, a spec comparison table and RiscyROP.
    - If WOOT says no: RAID or ACSAC '27, and a preprint and code release regardless. The thesis doesn't depend on acceptance.
  ]
  #stress[What reviewers said]
  - Too many contributions; novelty vs. ropbot, Arcanist, RiscyROP
  - Guarded chains unsound ($2x = 0$)
  - CPA, SpIL not evaluated
][
  #stress[What we are changing]
  - Split off guarded synthesis
  - Sound validation, revalidate all
  - Ablation, spec table, RiscyROP
][
  #stress[If WOOT says no]
  - RAID ’27 or ACSAC ’27
  - Preprint + code release anyway
  - Thesis doesn't hinge on acceptance
]

// ── Thesis submission ───────────────────────────────────────────────────

#slide(title: [Thesis structure])[
  #speaker-note(time: 0.25)[
    - Nine chapters. Background, P-Code modelling and conflict-driven synthesis are drafted; the introduction and goal-directed synthesis are in progress.
    - The rest are outlines, but each maps onto a written paper, so it's mostly porting and expanding, not new writing.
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
    [1], [Introduction], [], partial,
    [2], [Background], [], drafted,
    [3], [P-Code Modeling], src(ox.paper1)[crackers], drafted,
    [4], [Conflict-Driven Synthesis], src(ox.paper1)[crackers], drafted,
    [5], [Evaluation: Conflict-Driven], src(ox.paper1)[crackers], stub,
    [6], [Goal-Directed Synthesis], src(ox.paper2)[simulacrop], partial,
    [7], [Guarded Synthesis], src(ox.ongoing)[guarded], stub,
    [8], [Evaluation: Goal-Directed], src(ox.paper2)[simulacrop], stub,
    [9], [Prospects], [], stub,
  ))
]

#slide(title: [Submission timeline])[
  #speaker-note(time: 0.5, check: true)[
    - Code freeze at the WOOT deadline, 17 December. After that it's writing.
    - Chapter 5 over December and January, chapters 6 to 8 in January, introduction and prospects in February, full draft to Tom by the end of February.
    - Revisions in March and submission at the end of Hilary, viva around June. All dates are provisional; say plainly if any feel tight.
    - Close: recap the arc (P-Code foundation, conflict-driven, goal-directed and guarded, then sound validation) and invite questions.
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
    )[Code changes + experiments],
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
