#import "../oxford-theme.typ": *
#import "../oxford-colors.typ" as ox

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
    "This thesis is about synthesis of code-reuse attacks. First: what is a code-reuse attack, and why do we care?"

    "I'll be using some computer architecture jargon. If anything doesn't make sense or you want something clarified, please let me know."
  ]]

#cols-slide(title: [Stack frames and control data], columns: (1fr, 1fr))[
  #set align(horizon)
  #speaker-note(time: 0.2)[
    "High-level languages have constructs like functions, which have local context. When a compiler compiles them to run on a real machine, it has to put that local context somewhere, normally in a structure called the stack."

    "Here's the stack while `caller` is calling `callee`. Each frame holds the function's local variables, `x` and `y`, `a` and `b`, and also control data: data that isn't part of the program's own logic, but the compiler's bookkeeping for where to resume when a function returns."

    "The two sit side by side on the stack. The locals are just data, but the return address decides where execution goes next."
  ]
  Compilers place each function's local context on the #stress[stack].

  Local variables are "just data"#footnote[Sometimes local variables also have control-flow implications, but that is another topic #todo[cite dop stuff]], but the #stress[return address] decides where
  execution goes next.
][
  #set align(horizon)
  #show raw.where(block: true): set text(size: 11pt)
  // Unbreakable so a tight fit beside the footnote can't split the listing
  // and figure across two pages.
  #block(breakable: false, stack(
    spacing: .6em,
    // The listing the figure is drawn from (thesis fig:stack-callsite); the
    // callee frame's return address points back to line 9.
    ```c
    void callee() {
      int x = 1;
      int y = 2;
    }

    void caller() {
      int a = 1;
      int b = 2;
      callee(); // line 9
    }
    ```,
    align(center, image(
      "../figures/c-stack-callsite.pdf",
      width: 75%,
    )),
  ))
]

#cols-slide(title: [Stack Buffer Overflows], columns: (1.4fr, 1fr))[
  #set align(horizon)
  #speaker-note(time: 0.2)[
    "Many languages, like C and C++, aren't memory safe: they won't stop you reading or writing past the bounds of a buffer, and that can corrupt memory."

    "One common kind is a stack buffer overflow. Here the buffer is 8 bytes, and `memcpy` copies `strlen(s)` bytes into it. C doesn't stop a copy off the end, so the compiled code overwrites the saved `rbp` and the return address."

    "Whoever controls those bytes controls where execution goes on return."
  ]
  Lack of memory safety $->$ #stress[memory corruption]

][
  #set align(horizon)
  #show raw.where(block: true): set text(size: 14pt)
  #stack(
    spacing: 1em,
    ```c
    void greet(char *s) {
      char buf[8];
      memcpy(buf, s, strlen(s));
    }
    ```,
    // The figure carries whitespace below the drawing; trim it.
    pad(bottom: -1.2em, align(center, image(
      "../figures/c-stack-buffer.pdf",
      width: 90%,
    ))),
    align(
      center,
      diag-label[`strlen(s) > 8` overwrites the saved `rbp`\ and the return address],
    ),
  )
]

#slide(title: [Shellcode])[
  #speaker-note(time: 0.2)[
    "Here's a 64-byte buffer, then the saved base pointer, then the saved return address."

    "The attacker fills the buffer with native code and puts the buffer's own address in the return address. On return, the CPU jumps into the injected code."

    "This is called shellcode, because it usually gets you a shell: here, `execve("/bin/sh", NULL, NULL)`."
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

#cols-slide(title: [Mitigations \*], footer: "* Not an exhaustive list")[
  #speaker-note(time: 0.2)[
    "Many mitigations have been developed against this. Chief among these are non-executable memory and ASLR."

    "With non-executable memory, memory can be writable or executable, but not both: W xor X. Injected shellcode can't run. This is the one that matters for this talk."

    "ASLR randomizes the memory layout at program start. It's usually beaten with an address leak, and it's out of scope here."
  ]
  #grid(
    columns: (1fr, 1fr),
    gutter: 1.5em,
    align: top,
    [
      #stress[Non-executable memory]
      - No memory is both writable and executable: $W xor X$
      - Also called DEP (Windows) or the NX / XD bit
      - Injected shellcode can't run
    ],
    [
      #stress[ASLR]
      - The memory layout changes on every execution
      - Usually defeated with an address leak
    ],
  )
]

#cols-slide(title: [Return-Oriented Programming], columns: (1.3fr, 1.6fr))[
  #speaker-note(time: 0.6)[
    "Code-reuse attacks sidestep W xor X by never injecting code. They use code already in the process's memory, in an order it was never meant to run in."

    "This diagram shows a typical ROP chain. The process is tricked into returning to the `pop rax; ret` gadget, then runs each gadget in sequence, through fake little stack frames."

    "ROP is the most common type of code-reuse attack."
  ]
  $W xor X$ stops #stress[injected] code, but the program's #stress[own] code is
  already executable.

  - Return to a #stress[gadget]: existing code ending in `ret`
  - Each `ret` pops the next address: the stack becomes the program
  - Nothing injected to block
  #grayed(text-size: 18pt)[ROP: the most-common Code-Reuse Attack]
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

#slide(title: [Code-Reuse Attacks are widely used and mitigated])[
  #speaker-note(time: 0.2)[
    "Code reuse is usually explained with a stack overflow, but it isn't limited to them: heap use-after-free, type confusion and other bugs work too."

    "It matters enough that there are now defences that target it directly: shadow stacks and control-flow integrity. Neither is universally deployed yet."
  ]
  - Any corruption of control data will do
    - e.g. a heap #stress[use-after-free] hijacks a function pointer, then
      pivots the stack onto attacker data
  - Newer defences target code reuse directly:
    - #stress[Shadow stacks]: a protected copy of each return address, checked
      on `ret` (e.g. Intel CET) @burow2019sok @intel2020cet
    - #stress[Control-flow integrity (CFI)]: indirect jumps and calls may only
      reach targets in the program's control-flow graph @abadi2005cfi
  - Neither is universally deployed yet: older CPUs, embedded targets, legacy binaries

  #framed[Broad applicability, and still widespread in modern exploitation @burow2019sok]
]

// I need to put something somewhere in here about ROP and turing completeness. Not sure
// if here or the next section

#slide(title: [Terminology])[
  #speaker-note(time: 0.4)[
    "Some terminology I'll be using."

    "ROP is the subset of code reuse that only uses code ending in `ret`, but people often use it informally for code reuse in general."

    "Exploit practitioner is Dullien's term for non-academic security researchers: industry researchers, hackers and so on."

    - Say: Dullien = "DOOL-yen" (unverified).
  ]
  - #stress[Code-Reuse (CR) Attacks]: attacks that violate control-flow integrity by chaining pieces of existing code
  - #stress[Return-Oriented Programming (ROP)]: a particular subset of CR attack
    - Only uses pieces of code ending in `ret`
    - Often used informally as a term for CR
  - #stress[Gadget/ROP Gadget]: a small piece of code used in a CR/ROP attack
  - #stress[Chain/ROP Chain]: a sequence of gadgets; the ending artifact of a CR/ROP attack
  - #stress[Exploit Practitioner]: A term coined by Dullien @dullien2020weirdmachine to describe non-academic security researchers (e.g. industrial researchers, hackers, etc)
]
