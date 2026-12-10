SHELL=bash

PANDOC ?= pandoc

PROGRAM=besm2_fmt

# The -2e fixtures of the golden tests, the same files the Oberon-2
# ports' make rst, make pdf and make hmm read.  (test-data/ holds the
# older set from besm-tools, still the benchmark's default source.)
TEST_DATA=$(wildcard test/data/*-2e.yaml)

# This is the list of generated reST files using reST grid tables
# (Format_Grid, the default output).
TEST_OUTPUT=$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix .gen.rst,$(basename $(f))))

# This is the list of generated reST files using terse output
# (-t/--terse).
TEST_TERSEOUTPUT=$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -terse.gen.rst,$(basename $(f))))

# This is the list of generated reST files using TBL tables in a raw
# ms block (-m/--raw-ms-tables).
TEST_TBLOUTPUT=$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -tbl.gen.rst,$(basename $(f))))

# -n/--no-unicode-minus comparison variants: same reST-grid and tbl
# output as above, but with ASCII hyphen-minus instead of the default
# Unicode MINUS SIGN for negative numbers (defect points, and
# enhancement/limiter signs), for side-by-side comparison against the
# default output. (besm2-rst's -n is the other way round, turning the
# Unicode minus on; these were once misnamed -unicode-minus for that
# reason.) There's no ascii-minus variant of terse or h-m-m output --
# both render defect points as a "N BP"/"N CP" suffix
# (Format_*.Label_Points), never a sign glyph, so -n changes only
# enhancement and limiter signs there (of the fixtures, only
# synthetic-2e's). h-m-m itself (-H/--hmm) isn't reST at all
# (a tab-indented outline), so pandoc can't turn it into a PDF the way
# it can grid/terse/tbl; make hmm builds it (TEST_HMMOUTPUT, below).
TEST_ASCII_MINUS_OUTPUT=$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -ascii-minus.gen.rst,$(basename $(f))))
TEST_ASCII_MINUS_TBLOUTPUT=$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -tbl-ascii-minus.gen.rst,$(basename $(f))))

# -nosubtotals variants: each of the five reST variants above again,
# but without -s/--subtotals, so the output with and without the
# subtotals (and the skill points total) can be compared side by side.
TEST_NOSUBTOTALS_OUTPUT=\
	$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -nosubtotals.gen.rst,$(basename $(f)))) \
	$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -terse-nosubtotals.gen.rst,$(basename $(f)))) \
	$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -tbl-nosubtotals.gen.rst,$(basename $(f)))) \
	$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -ascii-minus-nosubtotals.gen.rst,$(basename $(f)))) \
	$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -tbl-ascii-minus-nosubtotals.gen.rst,$(basename $(f))))

# This is the list of generated h-m-m outlines (-H/--hmm), with items
# in their entity's node, and as separate nodes (-S/--hmm-separate).
# No PDF, since h-m-m isn't reST.
TEST_HMMOUTPUT=\
	$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix .gen.hmm,$(basename $(f)))) \
	$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -separate.gen.hmm,$(basename $(f))))

# This is the list of letter-sized PDFs for every variant above.
TEST_LETTEROUTPUT=\
	$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix .ms.pdf,$(basename $(f)))) \
	$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -terse.ms.pdf,$(basename $(f)))) \
	$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -tbl.ms.pdf,$(basename $(f)))) \
	$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -ascii-minus.ms.pdf,$(basename $(f)))) \
	$(foreach f,$(notdir $(TEST_DATA)),build/$(addsuffix -tbl-ascii-minus.ms.pdf,$(basename $(f)))) \
	$(TEST_NOSUBTOTALS_OUTPUT:.gen.rst=.ms.pdf)

# PDF renderings of the two top-level comparison docs (performance,
# source size), via pandoc's ms writer (like the reST test output
# below) rather than its LaTeX default.
COMPARISON_PDFS=build/PERFORMANCE-COMPARISON.ms.pdf build/SOURCE-COMPARISON.ms.pdf

# HTML renderings of the same two comparison docs.
COMPARISON_HTML=build/PERFORMANCE-COMPARISON.html build/SOURCE-COMPARISON.html

.PHONY: all rst pdf hmm test golden golden-regenerate case-tables benchmark benchmark-alibfyaml-liveness pdf-comparison html-comparison install clean testclean

# The Unicode Character Database that case_tables.py and
# test/utf8_case.py read: UnicodeData.txt's simple case mappings, for
# BESM2_Fmt.Utf8_Case (PLAN.md, "UTF-8 case mapping").  pounicode, which
# the poc ports use, reads the same directory by default.
UCD ?= /usr/share/unicode/ucd
PYTHON ?= python3

all: $(PROGRAM)

# Always ask gprbuild, which relinks only if something changed,
# including in the Arg_Parser and alibfyaml libraries, which make
# can't see. (FORCE isn't .PHONY, so what depends on $(PROGRAM) is
# remade only if gprbuild actually relinked it.) Those libraries come
# from GPR_PROJECT_PATH: to build against their source checkouts
# instead of the installed copies, use e.g.
#   make GPR_PROJECT_PATH=$$HOME/Repos/Ada/arg_parser:$$HOME/Repos/Ada/alibfyaml
$(PROGRAM): FORCE
	gprbuild -p -P besm2_fmt.gpr

FORCE:

# Installs $(PROGRAM) under $HOME/local (besm2_fmt.gpr's Install
# package Prefix) via gprinstall.
install:
	gprbuild $(GPROPTS) -p -P besm2_fmt.gpr
	gprinstall --mode=usage --install-name=besm2_fmt -f $(GPROPTS) -P besm2_fmt.gpr

rst: $(PROGRAM) \
	$(TEST_OUTPUT) $(TEST_TERSEOUTPUT) $(TEST_TBLOUTPUT) \
	$(TEST_ASCII_MINUS_OUTPUT) $(TEST_ASCII_MINUS_TBLOUTPUT) \
	$(TEST_NOSUBTOTALS_OUTPUT)

pdf: rst $(TEST_LETTEROUTPUT)

hmm: $(PROGRAM) $(TEST_HMMOUTPUT)

# Unit tests, BESM2_Fmt.Utf8_Case against the UCD and an oracle
# (test/utf8_case.py), then golden-output tests (test/golden.sh, with
# the cases in test/golden.cases), then command-line tests
# (test/cli.sh), then the upgraded fixtures against their originals
# (test/upgraded.sh).
test: $(PROGRAM)
	cd test && gprbuild -p -P test.gpr && ./test_text_layout
	gprbuild -q -p -P test/utf8_case_check.gpr
	$(PYTHON) -I test/utf8_case.py obj/test/utf8_case_check $(UCD)
	test/golden.sh check ./$(PROGRAM)
	test/cli.sh ./$(PROGRAM)
	test/upgraded.sh ./$(PROGRAM)

# Write the golden files that are missing (for new cases in
# test/golden.cases) from ./$(PROGRAM)'s output. Review them before
# committing.
golden: $(PROGRAM)
	test/golden.sh generate ./$(PROGRAM)

# Rewrite every golden file, after a deliberate change to the output;
# review the changes with git diff.
golden-regenerate: $(PROGRAM)
	test/golden.sh regenerate ./$(PROGRAM)

# Rewrite src/besm2_fmt-utf8_case-tables.ads from the UCD.  Only when
# the UCD changes, and ova_fmt's and pounicode's tables with it, so
# every version still gives the same bytes.
case-tables:
	$(PYTHON) -I case_tables.py $(UCD) >src/besm2_fmt-utf8_case-tables.ads.new
	mv src/besm2_fmt-utf8_case-tables.ads.new src/besm2_fmt-utf8_case-tables.ads

# Reproduces PERFORMANCE-COMPARISON.md's besm2_fmt-vs-besm2-rst-family
# performance numbers -- see tools/benchmark.sh's header comment for the
# BESM2_RST/BESM2_RST_F/BESM2_RST_E/BESM2_RST_FE/BENCH_N/BENCH_ENTITIES/
# BENCH_SOURCE environment variables it accepts (each besm2-rst-family
# binary is independently optional). Prints its Markdown report to
# stdout; redirect it yourself (e.g. `make benchmark > /tmp/report.md`)
# to capture one.
benchmark: $(PROGRAM)
	./tools/benchmark.sh

# Reproduces ALIBFYAML-LIVENESS-PERFORMANCE.md's numbers -- compares
# this build of besm2_fmt (BESM2_FMT_NEW, defaulting to $(PROGRAM),
# built here if missing) against BESM2_FMT_OLD, a besm2_fmt binary
# already built against a different alibfyaml commit (there's no
# sensible default for this one -- building it requires a separate
# alibfyaml checkout at that other commit, outside this repo; see
# ALIBFYAML-LIVENESS-PERFORMANCE.md's "Reproducing this" section for
# the exact recipe). See tools/benchmark-alibfyaml-liveness.sh's own
# header comment for BENCH_N/BENCH_ENTITIES/BENCH_SOURCE too. Prints
# its Markdown report to stdout; redirect it yourself (e.g.
# `make benchmark-alibfyaml-liveness > /tmp/report.md`) to capture one.
benchmark-alibfyaml-liveness: $(PROGRAM)
	BESM2_FMT_NEW=$${BESM2_FMT_NEW:-./$(PROGRAM)} ./tools/benchmark-alibfyaml-liveness.sh

pdf-comparison: $(COMPARISON_PDFS)

html-comparison: $(COMPARISON_HTML)

build/%.gen.rst : test/data/%.yaml $(PROGRAM)
	./$(PROGRAM) -s $< >$@

build/%-terse.gen.rst : test/data/%.yaml $(PROGRAM)
	./$(PROGRAM) -s -t $< >$@ # terse

build/%-tbl.gen.rst : test/data/%.yaml $(PROGRAM)
	./$(PROGRAM) -s -m $< >$@ # ms tables

build/%-ascii-minus.gen.rst : test/data/%.yaml $(PROGRAM)
	./$(PROGRAM) -s -n $< >$@ # ASCII minus sign

build/%-tbl-ascii-minus.gen.rst : test/data/%.yaml $(PROGRAM)
	./$(PROGRAM) -s -m -n $< >$@ # ms tables, ASCII minus sign

build/%-nosubtotals.gen.rst : test/data/%.yaml $(PROGRAM)
	./$(PROGRAM) $< >$@ # no subtotals

build/%-terse-nosubtotals.gen.rst : test/data/%.yaml $(PROGRAM)
	./$(PROGRAM) -t $< >$@ # terse, no subtotals

build/%-tbl-nosubtotals.gen.rst : test/data/%.yaml $(PROGRAM)
	./$(PROGRAM) -m $< >$@ # ms tables, no subtotals

build/%-ascii-minus-nosubtotals.gen.rst : test/data/%.yaml $(PROGRAM)
	./$(PROGRAM) -n $< >$@ # ASCII minus sign, no subtotals

build/%-tbl-ascii-minus-nosubtotals.gen.rst : test/data/%.yaml $(PROGRAM)
	./$(PROGRAM) -m -n $< >$@ # ms tables, ASCII minus sign, no subtotals

build/%.gen.hmm : test/data/%.yaml $(PROGRAM)
	./$(PROGRAM) -s -H $< >$@ # h-m-m

build/%-separate.gen.hmm : test/data/%.yaml $(PROGRAM)
	./$(PROGRAM) -s -H -S $< >$@ # h-m-m, items as separate nodes

#MS_COLUMNS=-V twocolumns
build/%.ms.pdf : build/%.gen.rst
	$(PANDOC) -r rst -w ms --template=tkb $(MS_COLUMNS) -o $@ $<

build/PERFORMANCE-COMPARISON.ms.pdf : PERFORMANCE-COMPARISON.md
	$(PANDOC) -r markdown -w ms --template=tkb -o $@ $<

build/SOURCE-COMPARISON.ms.pdf : SOURCE-COMPARISON.md
	$(PANDOC) -r markdown -w ms --template=tkb -o $@ $<

build/PERFORMANCE-COMPARISON.html : PERFORMANCE-COMPARISON.md
	$(PANDOC) -s -r markdown -w html -o $@ $<

build/SOURCE-COMPARISON.html : SOURCE-COMPARISON.md
	$(PANDOC) -s -r markdown -w html -o $@ $<

clean: testclean
	-rm -f $(PROGRAM)

testclean:
	-rm -v build/*.gen.rst build/*.gen.hmm build/*.ms.pdf build/*.html build/bench-*.yaml

.PRECIOUS: \
	build/%.gen.rst build/%-terse.gen.rst build/%-tbl.gen.rst \
	build/%-ascii-minus.gen.rst build/%-tbl-ascii-minus.gen.rst \
	build/%-nosubtotals.gen.rst build/%-terse-nosubtotals.gen.rst \
	build/%-tbl-nosubtotals.gen.rst build/%-ascii-minus-nosubtotals.gen.rst \
	build/%-tbl-ascii-minus-nosubtotals.gen.rst \
	build/%.gen.hmm build/%-separate.gen.hmm

print-%  : ; @echo $* = $($*)
