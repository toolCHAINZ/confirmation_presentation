export TYPST_FONT_PATHS := justfile_directory() + "/fonts"

dissertation := "../dissertation/diagrams/dist"
crackers     := "../code_reuse_synthesis"
paper        := "../simulacrop_paper"

default: build

# Copy figures from sibling projects (Typst can't read outside the project root).
figures:
    mkdir -p figures
    cp {{dissertation}}/c-stack-example.pdf \
       {{dissertation}}/c-stack-callsite.pdf \
       {{dissertation}}/c-stack-buffer.pdf \
       {{dissertation}}/c-stack-canary.pdf \
       {{dissertation}}/example-stack.pdf \
       {{dissertation}}/execve-chain.pdf \
       {{dissertation}}/shellcode.pdf \
       {{dissertation}}/pcode-smt-layers.pdf \
       {{dissertation}}/array-sort.pdf \
       {{dissertation}}/step-partitions.pdf \
       {{dissertation}}/synthesis-loop.pdf \
       {{dissertation}}/chain-model.pdf \
       {{dissertation}}/search-loop.pdf \
       {{dissertation}}/patch-encoding.pdf \
       {{dissertation}}/basic-constraints.pdf \
       {{dissertation}}/register-overlap.pdf \
       {{dissertation}}/divergent-patches.pdf \
       {{dissertation}}/guarded-patch.pdf \
       {{dissertation}}/guarded-scheduling.pdf \
       {{dissertation}}/scatter-x64-facefeed-chain.pdf \
       {{dissertation}}/scatter-x64-facefeed-gadget.pdf \
       figures/
    cp ../dissertation/figures/newlogo.pdf figures/oxford-logo.pdf
    cp ../simulacrop_paper/listings/guarded_gadget.pdf figures/guarded-gadget.pdf
    cp {{paper}}/diagrams/dist/basic.pdf figures/patch-basic.pdf
    cp {{paper}}/diagrams/dist/basic-concat.pdf figures/patch-concat.pdf
    cp {{crackers}}/src/evaluation/images/all-tool-cropped.pdf figures/crackers-all-tool.pdf
    cp {{crackers}}/presentation/flowchart.svg figures/crackers-flowchart.svg
    cp {{crackers}}/presentation/Ghidra_logo.svg figures/ghidra.svg

# Copy evaluation results (Typst can't read outside the project root). These are
# written by `benchmark export-tables` in ../simulacrop_benchmarking, beside the
# paper's .tex tables; results.typ loads them.
data:
    mkdir -p data
    cp {{paper}}/data/*.json data/

# Slides plus main.pdfpc, so pdfpc's presenter view always matches the PDF.
build *inputs: (pdf inputs) (pdfpc inputs)

pdf *inputs:
    typst compile {{inputs}} main.typ

# pdfpc reads speaker notes from main.pdfpc, page by page. Regenerated from the
# #speaker-note calls in the slide source (typst >= 0.15 for `typst eval`).
# Pass the same --input flags as the PDF build, or the pages won't line up.
pdfpc *inputs:
    typst eval {{inputs}} --in main.typ '{ import "speaker-notes.typ": pdfpc; pdfpc() }' > main.pdfpc

# The same notes as notes.pdf, to keep open beside the slides.
notes *inputs:
    mkdir -p out
    typst eval {{inputs}} --in main.typ '{ import "speaker-notes.typ": notes-data; notes-data() }' > out/notes.json
    typst compile notes.typ notes.pdf

# Slides, main.pdfpc and notes.pdf.
all *inputs: (build inputs) (notes inputs)

# Present with pdfpc; in Zoom, share only the audience window. One screen:
# `just present --windowed=both` opens both views as ordinary windows.
present *flags: build
    pdfpc {{flags}} main.pdf

watch:
    typst watch main.typ

# Render PNGs; pass a font preset, e.g. `just png plex-serif`.
png fonts="plex":
    mkdir -p out
    typst compile --input fonts={{fonts}} main.typ 'out/{p}.png' --ppi 50

# List every #todo in the slides.
todos:
    @grep -rn --include='*.typ' '#todo' sections main.typ || echo "No TODOs 🎉"

# Build with all #todo tags hidden.
final: (build "--input todos=hide")

# Format all typst documents
fmt:
    typstyle -i .