#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox

// Text (left) + stack-overflow diagram (right).
#let stack-slide(title: none, diagram, body) = slide(title: title)[
  #cols(columns: (1fr, 1fr), gutter: 1.5em, align(horizon, body), align(
    center + horizon,
    image(diagram, width: 100%),
  ))
]

// ── Before/after stack view ─────────────────────────────────────────────
// Addresses increase going down, so an overflow writes downward from buf[0].
// `before` and `notes` are lists of (span:, body:, ..) segments that together
// cover every row; `after` gives one (body, fill) pair per row.
#let stk = (
  ctrl: ox.header.lighten(82%), // control data, before the overflow
  pay: ox.oxpeach.lighten(55%), // bytes the attacker wrote
  ptr: ox.accent.lighten(40%), // code addresses the attacker wrote
)

#let stack-compare(addrs, before, after, notes: (), widths: (3.4cm, 4cm)) = {
  let cell-text(body) = text(size: 11pt, body)
  let box-cell(body, fill: diag.fill, rowspan: 1) = grid.cell(
    rowspan: rowspan,
    fill: fill,
    stroke: diag.stroke,
    inset: (x: .45em, y: .22em),
    align: center + horizon,
    cell-text(body),
  )
  // Row index -> segment that starts there.
  let starts(segs) = {
    let m = (:)
    let r = 0
    for s in segs {
      m.insert(str(r), s)
      r += s.span
    }
    m
  }
  let b = starts(before)
  let nt = starts(notes)
  let cells = (
    align(right, diag-label[addr #sym.arrow.b]),
    diag-label[*Before*],
    diag-label[*After*],
    [],
  )
  for (i, a) in addrs.enumerate() {
    cells.push(grid.cell(
      align: right + horizon,
      inset: (right: .4em, y: .22em),
      text(size: 10pt, fill: diag.label, font: mono-font, a),
    ))
    if str(i) in b {
      let s = b.at(str(i))
      cells.push(box-cell(rowspan: s.span, fill: s.at("fill", default: diag.fill), s.body))
    }
    let (body, fill) = after.at(i)
    cells.push(box-cell(fill: fill, body))
    if notes.len() == 0 {
      cells.push([])
    } else if str(i) in nt {
      let s = nt.at(str(i))
      cells.push(grid.cell(
        rowspan: s.span,
        align: left + horizon,
        inset: (left: .6em, y: .22em),
        stroke: if s.at("bar", default: true) { (left: 1.2pt + diag.ink) } else { none },
        cell-text(s.body),
      ))
    }
  }
  grid(
    columns: (auto, widths.at(0), widths.at(1), auto),
    column-gutter: (0pt, 1.2em, .5em),
    ..cells,
  )
}

// Colour key for the stack views.
#let stack-key(..pairs) = {
  let swatch(fill) = box(width: .9em, height: .9em, fill: fill, stroke: diag.stroke, baseline: .1em)
  diag-label(pairs.pos().map(((fill, body)) => [#swatch(fill) #body]).join(h(1.5em)))
}

#let hex(body) = text(font: mono-font, body)

#title-slide("Code-Reuse Attacks")

#stack-slide(title: [Stack frames and control data], "../figures/c-stack-callsite.pdf")[
  The #stress[stack] holds each function's local context.

  Most of it is just data, but the #stress[return address] decides where
  execution goes next.
]

#stack-slide(title: [Buffer Overflows], "../figures/c-stack-buffer.pdf")[
  Legacy languages with no memory safety guarantees (e.g. C) allow programmers
  to make dumb mistakes

  One common mistake: stack buffer overflows

  #framed("Control data corruption " + $->$ + " exploits")
]

#slide(title: [Shellcode])[
  #set align(center + horizon)
  #stack-compare(
    widths: (3cm, 7.4cm),
    ("+0x00", "+0x03", "+0x04", "+0x0e", "+0x0f", "+0x10", "+0x11", "+0x14", "+0x16", "+0x17", "+0x19", "+0x40", "+0x48"),
    (
      (span: 11, body: [`buf[64]`]),
      (span: 1, body: [saved `rbp`], fill: stk.ctrl),
      (span: 1, body: [return address], fill: stk.ctrl),
    ),
    (
      (hex("48 31 F6"), stk.pay),
      (hex("56"), stk.pay),
      (hex("48 BF 2F 62 69 6E 2F 2F 73 68"), stk.pay),
      (hex("57"), stk.pay),
      (hex("54"), stk.pay),
      (hex("5F"), stk.pay),
      (hex("48 31 D2"), stk.pay),
      (hex("6A 3B"), stk.pay),
      (hex("58"), stk.pay),
      (hex("0F 05"), stk.pay),
      (hex("41 41 … 41"), stk.pay),
      (hex("41 41 41 41 41 41 41 41"), stk.pay),
      (strong(hex("BUF_ADDR")), stk.ptr),
    ),
    notes: (
      (span: 1, body: [`xor rsi, rsi`]),
      (span: 1, body: [`push rsi`]),
      (span: 1, body: [`mov rdi, "/bin//sh"`]),
      (span: 1, body: [`push rdi`]),
      (span: 1, body: [`push rsp`]),
      (span: 1, body: [`pop rdi`]),
      (span: 1, body: [`xor rdx, rdx`]),
      (span: 1, body: [`push 59`]),
      (span: 1, body: [`pop rax`]),
      (span: 1, body: [`syscall`]),
      (span: 1, body: diag-label[padding], bar: false),
      (span: 1, body: diag-label[padding], bar: false),
      (span: 1, body: diag-label[#sym.arrow.t back to `+0x00`], bar: false),
    ),
  )
  #v(.4em)
  #stack-key((stk.pay, [injected bytes]), (stk.ptr, [overwritten return address]))
  #v(.2em)
  #diag-label[On return, the CPU runs the injected bytes: `execve("/bin/sh", NULL, NULL)`]
]

#slide(title: [Mitigations])[
  Two common ones, #muted[not an exhaustive list]:

  #cols(columns: (1fr, 1fr), gutter: 1.5em)[
    #framed(title: [Non-executable memory])[
      - No memory is both writable and executable: $W xor X$
      - Also called #stress[DEP] (Windows) or the #stress[NX] / #stress[XD] bit
      - Injected shellcode can't run. #stress[This is the one that matters here]
    ]
  ][
    #framed(title: [ASLR])[
      - The memory layout changes on every execution
      - Usually defeated with an address leak
      - #muted[Not our focus here]
    ]
  ]
]

#cols-slide(title: [Code-Reuse Attacks], columns: (1fr, 1.6fr))[
  $W xor X$ stops #stress[injected] code from running.

  But the program's #stress[own] code is already executable.

  - Overwrite the return address with the address of a #stress[gadget]: a few
    existing instructions ending in `ret`
  - Each `ret` pops the next address, so the stack becomes the program
  - Nothing injected, nothing to bypass
][
  #set align(center + horizon)
  #stack-compare(
    widths: (3cm, 3.6cm),
    ("+0x00", "+0x40", "+0x48", "+0x50", "+0x58", "+0x60", "+0x68", "+0x70", "+0x78", "+0x80", "+0x88", "+0x90", "+0x98", "+0xa0"),
    (
      (span: 1, body: [`buf[64]`]),
      (span: 1, body: [saved `rbp`], fill: stk.ctrl),
      (span: 1, body: [return address], fill: stk.ctrl),
      (span: 11, body: [caller's frame]),
    ),
    (
      (hex("41 41 … 41"), stk.pay),
      (hex("41 41 … 41"), stk.pay),
      (strong(hex("POP_RAX_RET")), stk.ptr),
      (hex("\"/bin/sh\\0\""), stk.pay),
      (hex("POP_RDI_RET"), stk.ptr),
      (hex("WRITABLE_ADDR"), stk.pay),
      (hex("STORE_RET"), stk.ptr),
      (hex("POP_RSI_RET"), stk.ptr),
      (hex("0"), stk.pay),
      (hex("POP_RDX_RET"), stk.ptr),
      (hex("0"), stk.pay),
      (hex("POP_RAX_RET"), stk.ptr),
      (hex("59"), stk.pay),
      (hex("SYSCALL"), stk.ptr),
    ),
    notes: (
      (span: 2, body: diag-label[padding], bar: false),
      (span: 2, body: [`pop rax; ret`]),
      (span: 2, body: [`pop rdi; ret`]),
      (span: 1, body: [`mov [rdi], rax; ret`]),
      (span: 2, body: [`pop rsi; ret`]),
      (span: 2, body: [`pop rdx; ret`]),
      (span: 2, body: [`pop rax; ret`]),
      (span: 1, body: [`syscall`]),
    ),
  )
  #v(.4em)
  #stack-key((stk.pay, [attacker data]), (stk.ptr, [addresses of existing code]))
  #v(.2em)
  #diag-label[Seven gadgets: `execve("/bin/sh", NULL, NULL)`]
]

#slide(title: [Not just stack overflows])[
  - Any corruption of control data will do
    - e.g. a heap #stress[use-after-free] hijacks a function pointer, then
      pivots the stack onto attacker data
  - Newer defences target code reuse directly:
    - #stress[Shadow stacks]: a protected copy of each return address, checked
      on `ret` (e.g. Intel CET) @burow2019sok @intel2020cet
    - #stress[Control-flow integrity (CFI)]: indirect jumps and calls may only
      reach targets in the program's control-flow graph @abadi2005cfi
  - Neither is everywhere yet: older CPUs, embedded targets, legacy binaries

  #framed[Broad, and still widespread in modern exploitation @burow2019sok]
]

// I need to put something somewhere in here about ROP and turing completeness. Not sure
// if here or the next section

#slide(title: [Terminology])[
  - #stress[Code-Reuse (CR) Attacks]: attacks that violate control-flow integrity using existing code
  - #stress[Return-Oriented Programming (ROP)]: a particular subset of CR attack
    - Only `ret`-type gadgets
    - Formalized by Shacham @shacham2007geometry
    - Turing-Complete
    - Often used informally as a term for CR
  - #stress[Gadget/ROP Gadget]: a small piece of code used in a CR attack/ROP attack
  - #stress[Chain/ROP Chain]: a sequence of gadgets; the ending artifact of a CR/ROP attack
  - #stress[Exploit Practitioner]: A term coined by Dullien (cite) to describe non-academic security researchers (e.g. industrial researchers, hackers, etc)
]
