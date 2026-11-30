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
// Addresses increase going up, so an overflow writes upward from buf[0].
// Rows are listed in address order (lowest first) and drawn bottom-to-top.
// `before` and `notes` are lists of (span:, body:, ..) segments that together
// cover every row; `after` gives one (body, fill) pair per row.
#let stk = (
  ctrl: ox.oxvividgreen.lighten(75%), // control data, as in the stack figures
  pay: ox.accent.lighten(82%), // bytes the attacker wrote
  ptr: diag.highlight, // code addresses the attacker wrote
)

#let stack-compare(
  addrs,
  before,
  after,
  notes: (),
  widths: (3.4cm, 4cm),
  row: 0.66cm,
) = {
  // Styled after the patch figures: each column is one rounded strip with
  // thin dividers between cells.
  let edge = 1pt + ox.oxceruleanblue
  let divider = 0.5pt + ox.oxceruleanblue.lighten(30%)
  let cell-text(body) = text(size: 11pt, body)
  // A column of cells, each `span` rows tall, inside a rounded outline.
  let strip(segs) = block(
    stroke: edge,
    radius: 4pt,
    clip: true,
    stack(dir: btt, ..segs
      .enumerate()
      .map(((i, s)) => block(
        width: 100%,
        height: s.span * row,
        fill: s.at("fill", default: diag.fill),
        stroke: if i > 0 { (bottom: divider) } else { none },
        inset: (x: .6em),
        align(center + horizon, cell-text(s.body)),
      ))),
  )
  let rows(segs) = segs.map(((body, fill)) => (span: 1, body: body, fill: fill))
  let addr-col = stack(dir: btt, ..addrs.map(a => block(
    height: row,
    align(right + horizon, text(
      size: 10pt,
      fill: diag.label,
      font: mono-font,
      a,
    )),
  )))
  let note-col = stack(dir: btt, ..notes.map(s => block(
    height: s.span * row,
    inset: (y: .2em),
    block(
      height: 100%,
      stroke: if s.at("bar", default: true) { (left: 1.2pt + diag.ink) } else {
        none
      },
      inset: (left: .6em),
      align(left + horizon, cell-text(s.body)),
    ),
  )))
  grid(
    columns: (auto, widths.at(0), widths.at(1), auto),
    column-gutter: (.4em, 1.2em, .5em),
    row-gutter: .45em,
    align: (right + bottom, center + bottom, center + bottom, left),
    cell-text(muted[addr #sym.arrow.t]),
    cell-text(strong[Before]),
    cell-text(strong[After]),
    [],
    // Strips carry a 1pt outline; nudge the labels so rows line up with cells.
    pad(top: 1pt, addr-col),
    strip(before),
    strip(rows(after)),
    pad(top: 1pt, note-col),
  )
}

// Colour key for the stack views.
#let stack-key(..pairs) = {
  let swatch(fill) = box(
    width: .9em,
    height: .9em,
    fill: fill,
    stroke: 0.6pt + ox.oxceruleanblue,
    radius: 2pt,
    baseline: .1em,
  )
  diag-label(
    pairs.pos().map(((fill, body)) => [#swatch(fill) #body]).join(h(1.5em)),
  )
}

#let hex(body) = text(font: mono-font, body)

#title-slide[Code-Reuse Attacks #speaker-note(time: 0.1)[
    - Background for anyone outside security. If the assessors know ROP well, move quickly through this section.
  ]]

#stack-slide(
  title: [Stack frames and control data],
  "../figures/c-stack-callsite.pdf",
)[
  #speaker-note(time: 0.25)[
    - Every function call gets a stack frame: its locals, the saved `rbp`, and the return address.
    - Almost all of that is plain data. The return address is the exception: `ret` jumps to whatever is stored there.
  ]
  The #stress[stack] holds each function's local context.

  Most of it is just data, but the #stress[return address] decides where
  execution goes next.
]

#stack-slide(title: [Buffer Overflows], "../figures/c-stack-buffer.pdf")[
  #speaker-note(time: 0.25)[
    - C and friends don't bounds-check, so writing past the end of `buf` runs up the stack into the saved `rbp` and the return address.
    - Whoever controls those bytes controls where execution goes on return: control-data corruption is the root of these exploits.
  ]
  Legacy languages with no memory safety guarantees (e.g. C) allow programmers
  to make dumb mistakes

  One common mistake: stack buffer overflows

  #framed("Control data corruption " + $->$ + " exploits")
]

#slide(title: [Shellcode])[
  #speaker-note(time: 0.25)[
    - The classic attack: put machine code in the buffer, and overwrite the return address with `&buf`.
    - Walk the bytes: zero `rsi`, push `"/bin//sh"` (double slash to fill 8 bytes), point `rdi` at it, zero `rdx`, `rax` = 59, `syscall`.
    - That is `execve("/bin/sh", NULL, NULL)`: a shell. Padding fills out the rest up to the return address.
  ]
  #set align(center + horizon)
  #stack-compare(
    widths: (3cm, 8.4cm),
    (
      "+0x00",
      "+0x03",
      "+0x04",
      "+0x0e",
      "+0x0f",
      "+0x10",
      "+0x11",
      "+0x14",
      "+0x16",
      "+0x17",
      "+0x19",
      "+0x40",
      "+0x48",
    ),
    (
      (span: 11, body: [`buf[64]`]),
      (span: 1, body: [saved `rbp`], fill: stk.ctrl),
      (span: 1, body: [ret. address], fill: stk.ctrl),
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
      (strong(hex("&buf")), stk.ptr),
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
      (span: 1, body: muted[padding], bar: false),
      (span: 1, body: muted[padding], bar: false),
      (span: 1, body: muted[#sym.arrow.b back to `+0x00`], bar: false),
    ),
  )
  #v(.4em)
  #stack-key(
    (stk.pay, [injected bytes]),
    (stk.ptr, [overwritten return address]),
  )
  #v(.2em)
  #diag-label[On return, the CPU runs the injected bytes: `execve("/bin/sh", NULL, NULL)`]
]

#slide(title: [Mitigations])[
  #speaker-note(time: 0.25)[
    - W⊕X: no page is both writable and executable (DEP on Windows, the NX or XD bit). Injected shellcode can't run. This is the one that matters for this talk.
    - ASLR randomises the layout on each run. It's usually beaten with an address leak, and it's out of scope here.
    - These are two common defences, not a complete list.
  ]
  #v(1fr)
  #grid(
    columns: (1fr, 1fr),
    gutter: 1.5em,
    align: top,
    [
      #stress[Non-executable memory]
      - No memory is both writable and executable: $W xor X$
      - Also called DEP (Windows) or the NX / XD bit
      - Injected shellcode can't run
      - #stress[The one that matters here]
    ],
    [
      #stress[ASLR]
      - The memory layout changes on every execution
      - Usually defeated with an address leak
      - #muted[Not our focus here]
    ],
  )
  #v(1fr)
  #grayed(text-size: 18pt)[Two common ones, not an exhaustive list]
]

#cols-slide(title: [Code-Reuse Attacks], columns: (1.3fr, 1.6fr))[
  #speaker-note(time: 0.75)[
    - W⊕X stops injected code, but the program's own code is already executable. So reuse it.
    - Return into a gadget: existing code that ends in `ret`. Each `ret` pops the next address, so the stack becomes the program.
    - Walk the chain: pop "/bin/sh" into `rax`, a writable address into `rdi`, store it, zero `rsi` and `rdx`, set `rax` = 59, `syscall`. Seven gadgets for one `execve`.
    - This `execve` chain was long the only target of automated tools: it's easy to specify and the string fits in one register.
  ]
  $W xor X$ stops #stress[injected] code, but the program's #stress[own] code is
  already executable.

  - Return to a #stress[gadget]: existing code ending in `ret`
  - Each `ret` pops the next address: the stack becomes the program
  - Nothing injected to block
][
  #set align(center + horizon)
  #stack-compare(
    widths: (3cm, 3.6cm),
    (
      "+0x00",
      "+0x40",
      "+0x48",
      "+0x50",
      "+0x58",
      "+0x60",
      "+0x68",
      "+0x70",
      "+0x78",
      "+0x80",
      "+0x88",
      "+0x90",
      "+0x98",
      "+0xa0",
    ),
    (
      (span: 1, body: [`buf[64]`]),
      (span: 1, body: [saved `rbp`], fill: stk.ctrl),
      (span: 1, body: [ret. address], fill: stk.ctrl),
      (span: 11, body: [caller's frame]),
    ),
    (
      (hex("41 41 … 41"), stk.pay),
      (hex("41 41 … 41"), stk.pay),
      (hex("&POP_RAX_RET"), stk.ptr),
      (hex("\"/bin/sh\\0\""), stk.pay),
      (hex("&POP_RDI_RET"), stk.ptr),
      (hex("WRITABLE_ADDR"), stk.pay),
      (hex("&STORE_RET"), stk.ptr),
      (hex("&POP_RSI_RET"), stk.ptr),
      (hex("0"), stk.pay),
      (hex("&POP_RDX_RET"), stk.ptr),
      (hex("0"), stk.pay),
      (hex("&POP_RAX_RET"), stk.ptr),
      (hex("59"), stk.pay),
      (hex("&SYSCALL"), stk.ptr),
    ),
    notes: (
      (span: 2, body: muted[padding], bar: false),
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
  #stack-key(
    (stk.pay, [attacker data]),
    (stk.ptr, [addresses of existing code]),
  )
  #v(.2em)
  #diag-label[Seven gadgets: `execve("/bin/sh", NULL, NULL)`]
]

#slide(title: [Not just stack overflows])[
  #speaker-note(time: 0.25)[
    - It isn't only stack overflows. Any control-data corruption works, e.g. a use-after-free that hijacks a function pointer and then pivots the stack onto attacker data.
    - Newer defences target code reuse directly: shadow stacks (Intel CET) check each return address, and CFI restricts indirect jumps to the control-flow graph.
    - Neither is everywhere yet: older CPUs, embedded targets, legacy binaries. Code reuse is still standard practice in real exploits (Burow et al.).
  ]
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
  #speaker-note(time: 0.5)[
    - CR attacks: anything that breaks control-flow integrity using existing code.
    - ROP is the `ret`-only subset, formalised by Shacham in 2007 and shown Turing-complete. People often say ROP when they mean CR in general.
    - Gadget: one small piece of reused code. Chain: the sequence of gadgets, the end product.
    - Exploit practitioner is Dullien's term for non-academic researchers: industry, hackers. The citation on this slide is still a placeholder.
  ]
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
