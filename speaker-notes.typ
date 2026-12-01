// Speaker notes that live next to each slide in the source.
//
// Put a note anywhere inside the slide it belongs to, usually first:
//
//   #slide(title: [Buffer Overflows])[
//     #speaker-note(time: 1)[
//       - C has no bounds checks, so a write past `buf` reaches control data.
//       - Overflow the return address and you own the program counter.
//     ]
//     ...
//   ]
//
// For focus and section slides the note goes inside the brackets:
//   #focus-slide[Evaluation #speaker-note(time: .25)[...]]
//
// `time` is in minutes. `check: true` flags a note that is a guess and needs
// reading before the talk. The note body is ordinary Typst markup; lists,
// `raw`, *strong* and _emph_ survive into pdfpc (as Markdown) and notes.pdf.
// Avoid maths in notes: it doesn't convert to plain text.
//
// The slide functions in oxford-theme.typ drop an invisible marker on every
// page, so the build can map pages to slides without help from the notes:
//   just pdfpc   regenerates main.pdfpc (run by `just build`)
//   just notes   renders notes.pdf from the same notes

// ── Content → Markdown ──────────────────────────────────────────────────

#let _is(it, name) = repr(it.func()) == name

/// Plain Markdown for a piece of content: what pdfpc shows and notes.pdf parses.
#let to-md(it) = {
  if it == none { return "" }
  if type(it) == str { return it }
  if type(it) != content { return str(it) }
  if it.func() == text { return it.text }
  if _is(it, "space") { return " " }
  if it.func() == linebreak { return "\n" }
  if it.func() == parbreak { return "\n\n" }
  if it.func() == smartquote { return if it.double { "\"" } else { "'" } }
  if it.func() == raw { return "`" + it.text + "`" }
  if it.func() == strong { return "**" + to-md(it.body) + "**" }
  if it.func() == emph { return "*" + to-md(it.body) + "*" }
  if it.func() == footnote { return "" }
  if it.func() == metadata { return "" }
  if it.func() == list.item or it.func() == enum.item {
    let marker = if it.func() == enum.item { "1. " } else { "- " }
    let lines = to-md(it.body).trim().split("\n")
    return marker + lines.map(l => l).join("\n  ")
  }
  if _is(it, "sequence") {
    let out = ""
    let after-item = false
    for c in it.children {
      let is-item = c.func() == list.item or c.func() == enum.item
      // Items start on their own line; the spaces between them are dropped.
      if is-item {
        if out != "" and not out.ends-with("\n") { out += "\n" }
        out += to-md(c)
        after-item = true
      } else if after-item and (_is(c, "space") or c.func() == parbreak) {
        continue
      } else {
        if after-item { out += "\n" }
        out += to-md(c)
        after-item = false
      }
    }
    return out
  }
  if it.has("body") { return to-md(it.body) }
  if it.has("child") { return to-md(it.child) } // styled, e.g. text(fill: ..)[..]
  if it.has("children") { return it.children.map(to-md).join() }
  if it.has("text") { return it.text }
  ""
}

/// One line of plain text, for slide titles.
#let _plain(it) = to-md(it).replace(regex("\\s+"), " ").trim()

// ── Markers ─────────────────────────────────────────────────────────────

// typslides counts subslide pages here; logical slide = page - extra pages.
#let _extra-pages = counter("typslides-extra-pages")
#let _logical() = counter(page).get().first() - _extra-pages.get().first()

/// Invisible per-page marker; the theme's slide functions emit one per page.
#let slide-marker(title, kind: "slide") = context [#metadata((
  slide: _logical(),
  title: if title == none { none } else { _plain(title) },
  kind: kind,
)) <ox-slide>]

/// A speaker note for the slide it sits in. See the header of this file.
/// `title` names an untitled slide (blank slides) in notes.pdf.
#let speaker-note(time: none, check: false, title: none, body) = [#metadata((
  time: time,
  check: check,
  title: if title == none { none } else { _plain(title) },
  text: to-md(body).trim(),
)) <speaker-note>]

// ── Collecting notes (call inside `typst eval --in main.typ`) ─────────

/// One entry per logical slide, in order:
///   (slide, title, kind, pages, time, check, note)
/// Pages without a marker (the bibliography, stray top-level content) count
/// as one slide each, following the last marked page.
#let notes-data() = {
  let ends = query(<ox-end>)
  let total = if ends.len() > 0 { ends.last().location().page() } else { 0 }
  let marks = (:)
  for m in query(<ox-slide>) {
    let p = str(m.location().page())
    if p not in marks { marks.insert(p, m.value) }
  }
  // Page → logical slide.
  let slides = ()
  let (last-page, last-slide) = (0, 0)
  for p in range(1, total + 1) {
    let m = marks.at(str(p), default: none)
    let (s, title, kind) = if m != none { (m.slide, m.title, m.kind) } else {
      // The reference list runs over several pages; name the later ones.
      let prev = slides.at(-1, default: none)
      if prev != none and prev.kind == "references" {
        (last-slide + (p - last-page), prev.title, "references")
      } else {
        (last-slide + (p - last-page), none, "unmarked")
      }
    }
    (last-page, last-slide) = (p, s)
    if slides.len() > 0 and slides.at(-1).slide == s {
      slides.at(-1).pages.push(p)
    } else {
      slides.push((
        slide: s,
        title: title,
        kind: kind,
        pages: (p,),
        time: none,
        check: false,
        note: none,
      ))
    }
  }
  // Notes, by the page they landed on. The first note on a slide wins.
  let index = (:)
  for (i, s) in slides.enumerate() {
    for p in s.pages { index.insert(str(p), i) }
  }
  for n in query(<speaker-note>) {
    let i = index.at(str(n.location().page()))
    if slides.at(i).note == none {
      slides.at(i).time = n.value.time
      slides.at(i).check = n.value.check
      slides.at(i).note = n.value.text
      if slides.at(i).title == none { slides.at(i).title = n.value.title }
    }
  }
  slides
}

/// Minutes as m:ss.
#let clock(minutes) = {
  let secs = calc.round(minutes * 60)
  let s = calc.rem(secs, 60)
  str(calc.quo(secs, 60)) + ":" + if s < 10 { "0" } else { "" } + str(s)
}

/// The main.pdfpc file for pdfpc's presenter view, as a dictionary.
/// `typst eval` prints it as JSON.
#let pdfpc() = {
  let slides = notes-data()
  let elapsed = 0
  let pages = ()
  for s in slides {
    let note = if s.note == none { none } else {
      let head = ()
      if s.time != none {
        elapsed += s.time
        head.push("⏱ " + str(s.time) + " min, done by " + clock(elapsed))
      }
      if s.check { head.push("(check: drafted, not yet confirmed)") }
      (head.join(" · ") + "\n\n" + s.note).trim()
    }
    for (k, p) in s.pages.enumerate() {
      // No `label`: pdfpc (4.7) uses a label to find the page by the PDF's own
      // page labels, ignoring `idx`. Typst writes none, so pdfpc's labels are
      // physical page numbers; ours would be logical slide numbers and every
      // note after the first #pause slide would land on the wrong page.
      let page = (
        idx: p - 1,
        overlay: k,
        forcedOverlay: k > 0,
        hidden: false,
      )
      if note != none { page.insert("note", note) }
      pages.push(page)
    }
  }
  (
    pdfpcFormat: 2,
    disableMarkdown: false,
    duration: calc.ceil(elapsed),
    pages: pages,
  )
}
