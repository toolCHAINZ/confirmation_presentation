// Evaluation results, read from data/*.json (refresh with `just data`).
//
// The JSON is written by `benchmark export-tables` in simulacrop_benchmarking,
// one file per paper table, unrounded. Slides look values up by path:
//
//   #num("lin.facefeed.x64.ropbot.verified")        637
//   #pct(get("rel.guarded_mmap.x64.score"))         58%
//
// Tables:  lin  linear results   {target}.{arch}.{tool}.{field}
//          gua  guarded results  {target}.{arch}.{field}
//          abl  ablation         {target}.{arch}.{Full|A|B|C}.{field}
//          rel  guarded/linear   {guarded target}.{arch}.{field}
// Fields:  n, generated, validated, verified, invalid, verifier_error, timeout,
//          gadget_median_sec, chain_median_sec, total_hours
//          (rel: n, guarded_success, linear_success, score)
//
// `get` returns a measure, (value: .., wip: bool); `sum`, `ratio` and
// `change` combine measures, and anything derived from an in-flight value is
// in-flight too. `num` and `pct` render one, with a † when it is in-flight.

#import "oxford-colors.typ" as ox

#let _load(name) = json("data/" + name + ".json")

#let _merge(a, b) = {
  let out = a
  for (k, v) in b {
    out.insert(k, if k in out and type(v) == dictionary {
      _merge(out.at(k), v)
    } else { v })
  }
  out
}

#let tables = (
  lin: _merge(_load("linear-results-x64"), _load("linear-results-multiarch")),
  gua: _merge(_load("guarded-results-x64"), _load("guarded-results-multiarch")),
  abl: _load("ablation-results"),
  rel: _load("guarded-relative-results"),
)

// ── In-flight values ────────────────────────────────────────────────────
//
// Every value under one of these paths gets a †. Delete the entry once the
// number is final. Runs whose chains are not all validated yet, and runs with
// no data, are flagged automatically. N (dataset size) is never flagged.
#let in-flight = (
  "lin.facefeed.x64.simulacrop": "x64 regression under investigation",
  "abl.facefeed.x64.Full": "x64 regression under investigation",
  "abl.guarded_facefeed.x64.C": "stale: predates the symbolic-guard validator",
  "gua.guarded_execve.x64": "re-running",
  "gua.guarded_dup.x64": "re-running",
  "gua.guarded_dup_geteuid.x64": "re-running",
)

// The seven linear tasks shared with Ropbot, in slide order.
#let linear-tasks = (
  ("facefeed", "x64"),
  ("mmap", "x64"),
  ("execve", "x64"),
  ("dup", "x64"),
  ("facefeed", "mipsel"),
  ("facefeed", "aarch64"),
  ("facefeed", "riscv"),
)

// ── Lookup ──────────────────────────────────────────────────────────────

/// The raw value at `path`; none when the run has no data yet.
/// Panics on a path that doesn't exist, so typos fail the build.
#let lookup(path) = {
  let parts = path.split(".")
  let node = tables
  for (i, k) in parts.enumerate() {
    if node == none { return none }
    assert(
      type(node) == dictionary and k in node,
      message: "results.typ: no value at `"
        + parts.slice(0, i + 1).join(".")
        + "`",
    )
    node = node.at(k)
  }
  node
}

/// Is the run at `record` (a path to a stats record) in flight?
#let _flagged(record) = {
  let listed = in-flight
    .keys()
    .any(k => record == k or record.starts-with(k + "."))
  let r = lookup(record)
  let unvalidated = (
    type(r) == dictionary and "validated" in r and r.validated < r.generated
  )
  r == none or listed or unvalidated
}

/// The value at `path` as a measure: (value: .., wip: bool).
#let get(path) = {
  let parts = path.split(".")
  let value = lookup(path)
  let record = parts.slice(0, -1).join(".")
  let wip = value == none or (parts.last() != "n" and _flagged(record))
  if parts.first() == "rel" and parts.last() != "n" {
    // A ratio is only as final as the two runs behind it.
    let (_, target, arch, ..) = parts
    let linear = lookup("rel." + target + "." + arch + ".linear_target")
    wip = (
      wip
        or _flagged("gua." + target + "." + arch)
        or _flagged("lin." + linear + "." + arch + ".simulacrop")
    )
  }
  (value: value, wip: wip)
}

// ── Arithmetic on measures ──────────────────────────────────────────────

#let _none-if(ms) = ms.any(m => m.value == none)

#let sum(..ms) = {
  let ms = ms.pos()
  (
    value: if _none-if(ms) { none } else { ms.map(m => m.value).sum() },
    wip: ms.any(m => m.wip),
  )
}

#let ratio(a, b) = (
  value: if _none-if((a, b)) or b.value == 0 { none } else {
    a.value / b.value
  },
  wip: a.wip or b.wip,
)

/// Relative change from `base` to `new`, e.g. -0.27.
#let change(new, base) = {
  let r = ratio(new, base)
  (value: if r.value == none { none } else { r.value - 1 }, wip: r.wip)
}

#let max-of(ms) = {
  let best = ms.fold(none, (acc, m) => if acc == none
    or (
      m.value != none and m.value > acc.value
    ) { m } else { acc })
  (value: best.value, wip: ms.any(m => m.wip))
}

#let min-of(ms) = {
  let best = ms.fold(none, (acc, m) => if acc == none
    or (
      m.value != none and m.value < acc.value
    ) { m } else { acc })
  (value: best.value, wip: ms.any(m => m.wip))
}

// ── Rendering ───────────────────────────────────────────────────────────

#let wip(body) = box[#text(fill: ox.oxsienna, body)#super(text(
    fill: ox.oxsienna,
  )[†])]
#let wip-note = text(fill: ox.oxsienna)[† not final]

#let _mark(m, body) = if m.wip { wip(body) } else { [#body] }

#let _round(v, digits) = if digits == 0 { str(int(calc.round(v))) } else {
  str(calc.round(v, digits: digits))
}

/// A measure as a number; "--" when there is no data yet.
#let fmt(m, digits: 0) = _mark(m, if m.value == none { "--" } else {
  _round(m.value, digits)
})

/// A fraction (0.35) as a percentage (35%). `signed` adds + / −.
#let pct(m, digits: 0, signed: false) = _mark(m, if m.value == none {
  "--"
} else {
  let v = m.value * 100
  let sign = if not signed { "" } else if v < 0 { "−" } else { "+" }
  sign + _round(if signed { calc.abs(v) } else { v }, digits) + "%"
})

/// Shorthand: the number at `path`.
#let num(path, digits: 0) = fmt(get(path), digits: digits)
