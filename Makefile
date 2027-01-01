# v32csharp -- a C# to C translator for v32cc (Vircon32)
#
#   make              build bin/v32csharp (the project was named v32cs until 20261227)
#   make check        run the tests (tests/run.sh: needs v32cc, v32as and v32sim, from V32CC, V32AS
#                     and V32SIM or PATH, and python3); `make test` is the same
#   make i18ncheck    check that the Spanish and French pages keep pace with the English ones
#   make mancheck     lint the man pages (English, man/es/man1, man/fr/man1)
#   make install      install the translator, its run time, the man page and the documents
#                     (default: ~/bin, ~/share/v32csharp/lib, ~/man and ~/share/doc/v32csharp; with
#                     PREFIX=... the v32tools layout below; DESTDIR, BINDIR, LIBDIR, MANDIR and DOCDIR
#                     are honoured)
#   make uninstall    remove what install put there
#   make sysinstall   make install PREFIX=/usr/local (or the PREFIX you give; may need sudo):
#                         $(PREFIX)/bin/v32csharp
#                         $(PREFIX)/Vircon32/v32tools/include/v32csharp/   csrt.h, csrt.c, System.cs, Collections.cs, Vircon32.cs (the run time)
#                         $(PREFIX)/Vircon32/v32tools/docs/v32csharp/      README.md, CHANGELOG.md, LICENSE, docs/USAGE.md, docs/SUBSET.md
#                         $(PREFIX)/share/man/man1/v32csharp.1
#                     the same layout `cmake --install` uses (see CMakeLists.txt)
#   make sysuninstall the reverse
#   make version      stamp the version of inc/v32csharp.h where it is repeated (the .TH line of the
#                     man pages and the Version line of the READMEs, in every language); VERSION=YYYYMMDD-status (or V=) writes that
#                     one first [MANDATE="Month d, yyyy"]
#   make dist         pack what is built (run make first) into v32csharp-<version>-<os>-<arch>.zip, laid
#                     out for unpacking into <Program Files>/Vircon32/v32tools (DISTZIP=name, DIST_OS=,
#                     DIST_ARCH=; needs zip)
#   make release-build   this system's release zip, in build/dist; make release-upload puts it into the release
#   make archive      zip the sources to ../v32csharp-project-YYYYMMDD.zip
#
# The version: the V32CSHARP_VERSION line of inc/v32csharp.h is the single source. No `sed -i`
# (BSD sed differs).

PROJ    = v32csharp
VERSION := $(shell sed -n 's/^\#define[[:space:]]*V32CSHARP_VERSION[[:space:]]*"\(.*\)".*/\1/p' inc/$(PROJ).h | head -n 1)
ifeq ($(origin V),command line)
  VERSION := $(V)
endif
MANDATE ?= $(shell LC_ALL=C date '+%B %-d, %Y')
# the date part (YYYYMMDD) of the version names the project archive
ARCHDATE = $(shell echo '$(VERSION)' | cut -c1-8)
ARCHIVE ?= ../$(PROJ)-project-$(ARCHDATE).zip
CC     ?= cc
CFLAGS ?= -O2 -g -Wall -Wextra -Wno-unused-parameter -Wno-sign-compare -Wno-missing-field-initializers -std=gnu99
BUILD  ?= build
ifneq ($(or $(filter Windows_NT,$(OS)),$(filter MINGW% MSYS% CLANG% UCRT%,$(shell uname -s))),)
  EXE = .exe
endif
BIN    ?= bin/$(PROJ)$(EXE)

# ---- where install puts things ------------------------------------------------------------------
# Without PREFIX: your own folders (a ~/bin in PATH, man-db's ~/man). With PREFIX (sysinstall:
# /usr/local) the Vircon32 tools layout the other v32 tools use, with the run time under
# v32tools/include. v32csharp finds its run time relative to itself in either layout (see
# find_runtime in src/main.c); LIBDIR is also built into the binary as the last place to look.
ifdef PREFIX
  VROOT  ?= $(PREFIX)/Vircon32/v32tools
  BINDIR ?= $(PREFIX)/bin
  LIBDIR ?= $(VROOT)/include/$(PROJ)
  MANDIR ?= $(PREFIX)/share/man
  DOCDIR ?= $(VROOT)/docs/$(PROJ)
else
  BINDIR ?= $(HOME)/bin
  LIBDIR ?= $(HOME)/share/$(PROJ)/lib
  MANDIR ?= $(HOME)/man
  DOCDIR ?= $(HOME)/share/doc/$(PROJ)
endif
SYSPREFIX = $(if $(PREFIX),$(PREFIX),/usr/local)

SRCS = src/util.c src/tmx.c src/lex.c src/parse.c src/sema.c src/expr.c src/emit.c src/scripts.c src/main.c
OBJS = $(SRCS:src/%.c=$(BUILD)/%.o)
RUNTIME = lib/$(PROJ)/csrt.h lib/$(PROJ)/csrt.c lib/$(PROJ)/System.cs lib/$(PROJ)/Collections.cs lib/$(PROJ)/Vircon32.cs
DOCS    = README.md README.es.md README.fr.md CHANGELOG.md LICENSE $(PAGES)
PAGES   = $(foreach p,USAGE SUBSET,docs/$(p).md docs/$(p).es.md docs/$(p).fr.md)
MANPAGE = man/man1/$(PROJ).1
MANPAGES = $(MANPAGE) $(wildcard man/es/man1/$(PROJ).1 man/fr/man1/$(PROJ).1)

all: $(BIN)

$(BUILD)/%.o: src/%.c inc/$(PROJ).h inc/emit_int.h inc/tmx.h
	@mkdir -p $(BUILD)
	$(CC) $(CFLAGS) -Iinc -c $< -o $@

# the run-time folder is built into main.o: rebuild it when LIBDIR changes
$(BUILD)/main.o: override CFLAGS += -DV32CSHARP_LIBDIR='"$(LIBDIR)"'
$(BUILD)/main.o: $(BUILD)/libdir.stamp
$(BUILD)/libdir.stamp: FORCE
	@mkdir -p $(BUILD)
	@echo '$(LIBDIR)' | cmp -s - $@ || echo '$(LIBDIR)' > $@

$(BIN): $(OBJS)
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(LDFLAGS) $(OBJS) -o $@ -lm

# tests/run.sh needs v32cc, v32as, v32sim and python3 (V32CC, V32AS, V32SIM, PATH, or the builds in
# the sibling folders ../v32cc, ../v32as, ../v32sim, as v32tools has them under tools/).
# check: all of it, or fail; test: the same when they are there, else translation only and the man
# page lint (what `make test` in v32tools runs)
check: $(BIN) i18ncheck
	sh tests/run.sh $(BIN)
test: $(BIN) mancheck i18ncheck
	OPTIONAL=1 sh tests/run.sh $(BIN)

mancheck:
	@sh tests/mancheck.sh $(MANPAGES)

# the Spanish and French pages keep pace with the English ones
i18ncheck:
	@if command -v python3 >/dev/null 2>&1; then python3 -I tests/checki18n.py; else echo "skip checki18n (no python3)"; fi

version:
	@v='$(VERSION)'; \
	if [ -z "$$v" ]; then echo "make version: no V32CSHARP_VERSION in inc/$(PROJ).h" >&2; exit 1; fi; \
	case "$$v" in *[!A-Za-z0-9._+-]*) echo "make version: '$$v' is not a valid version (letters, digits and . _ + - only)" >&2; exit 1 ;; esac
	@sed 's/^\(#define[[:space:]]*V32CSHARP_VERSION[[:space:]]*\)"[^"]*"/\1"$(VERSION)"/' inc/$(PROJ).h > inc/$(PROJ).h.tmp && \
	    if cmp -s inc/$(PROJ).h inc/$(PROJ).h.tmp; then rm -f inc/$(PROJ).h.tmp; else mv inc/$(PROJ).h.tmp inc/$(PROJ).h; echo "stamped inc/$(PROJ).h"; fi
	@set -- $$(echo '$(MANDATE)' | tr -d ,); \
	n=$$(echo January February March April May June July August September October November December | tr ' ' '\n' | grep -n -x "$$1" | cut -d: -f1); \
	if [ -z "$$n" ] || [ -z "$$3" ]; then echo "make version: MANDATE='$(MANDATE)' is not \"Month d, yyyy\"" >&2; exit 1; fi; \
	es="$$2 de $$(echo enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre | cut -d' ' -f$$n) de $$3"; \
	fr="$$2 $$(echo janvier février mars avril mai juin juillet août septembre octobre novembre décembre | cut -d' ' -f$$n) $$3"; \
	if [ "$$2" = 1 ]; then fr="1er $${fr#1 }"; fi; \
	for f in $(MANPAGES); do \
	    case "$$f" in man/es/*) d=$$es ;; man/fr/*) d=$$fr ;; *) d='$(MANDATE)' ;; esac; \
	    sed "s/^\(\.TH [^ ]* [^ ]*\) \"[^\"]*\" \"$(PROJ) [^\"]*\"/\1 \"$$d\" \"$(PROJ) $(VERSION)\"/" "$$f" > "$$f.tmp" || exit 1; \
	    if cmp -s "$$f" "$$f.tmp"; then rm -f "$$f.tmp"; else mv "$$f.tmp" "$$f"; echo "stamped $$f"; fi; \
	done
	@for f in README.md README.es.md README.fr.md; do \
	    [ -f "$$f" ] || continue; \
	    sed -e 's/^Version: `[^`]*`/Version: `$(VERSION)`/' -e 's/^Versión: `[^`]*`/Versión: `$(VERSION)`/' \
	        -e 's/^Version : `[^`]*`/Version : `$(VERSION)`/' "$$f" > "$$f.tmp" || exit 1; \
	    if cmp -s "$$f" "$$f.tmp"; then rm -f "$$f.tmp"; else mv "$$f.tmp" "$$f"; echo "stamped $$f"; fi; \
	done
	@echo "$(PROJ) $(VERSION)"
	@grep -H '^#define[[:space:]]*V32CSHARP_VERSION' inc/$(PROJ).h
	@grep -H '^\.TH' $(MANPAGES)
	@grep -H -E '^(Version|Versión) ?:' $(wildcard README.md README.es.md README.fr.md)

# ---- installation -------------------------------------------------------------------------------
install: all
	install -d $(DESTDIR)$(BINDIR) $(DESTDIR)$(LIBDIR) $(DESTDIR)$(MANDIR)/man1 $(DESTDIR)$(DOCDIR)/docs
	install -m 755 $(BIN) $(DESTDIR)$(BINDIR)/
	install -m 644 $(RUNTIME) $(DESTDIR)$(LIBDIR)/
	install -m 644 $(MANPAGE) $(DESTDIR)$(MANDIR)/man1/
	for l in es fr; do install -d $(DESTDIR)$(MANDIR)/$$l/man1 && \
	    install -m 644 man/$$l/man1/$(PROJ).1 $(DESTDIR)$(MANDIR)/$$l/man1/ || exit 1; done
	install -m 644 README.md README.es.md README.fr.md CHANGELOG.md LICENSE $(DESTDIR)$(DOCDIR)/
	install -m 644 $(PAGES) $(DESTDIR)$(DOCDIR)/docs/
	@echo "installed: $(DESTDIR)$(BINDIR)/$(PROJ)$(EXE), its run time in $(DESTDIR)$(LIBDIR),"
	@echo "the man page in $(DESTDIR)$(MANDIR)/man1 and the documents in $(DESTDIR)$(DOCDIR)"

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/$(PROJ)$(EXE)
	rm -f $(addprefix $(DESTDIR)$(LIBDIR)/,$(notdir $(RUNTIME)))
	rm -f $(DESTDIR)$(MANDIR)/man1/$(PROJ).1 $(DESTDIR)$(MANDIR)/es/man1/$(PROJ).1 $(DESTDIR)$(MANDIR)/fr/man1/$(PROJ).1
	rm -f $(addprefix $(DESTDIR)$(DOCDIR)/,$(DOCS))
	-@rmdir $(DESTDIR)$(LIBDIR) $(DESTDIR)$(DOCDIR)/docs $(DESTDIR)$(DOCDIR) 2>/dev/null; true

# system-wide: PREFIX (default /usr/local) and DESTDIR are honoured
sysinstall: all
	$(MAKE) install PREFIX=$(SYSPREFIX)

sysuninstall:
	$(MAKE) uninstall PREFIX=$(SYSPREFIX)

# also the archives of earlier versions: ../v32csharp-project- with a date of eight digits, and no others
clean:
	rm -rf $(BUILD) build-* bin bin-* dist tests/out
	rm -f tests/tone/v32synth_*.wav samples/*.c samples/*.asm samples/*.vbin samples/*.xml samples/Make.sh samples/Make.bat
	rm -f ../$(PROJ)-project-[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9].zip

# make dist [DIST_OS=linux DIST_ARCH=x86_64]: a release zip, laid out for unpacking into
# <Program Files>/Vircon32/v32tools (or /usr/local/Vircon32/v32tools), like the other v32 tools:
#     v32csharp[.exe]          the translator (stripped by the release workflow)
#     include/v32csharp/           csrt.h, csrt.c and the library's .cs files: the run time (v32csharp finds it here)
#     LICENSE
#     docs/v32csharp/              README.md, CHANGELOG.md, docs/USAGE.md, docs/SUBSET.md
#     docs/v32csharp/man/man1/     v32csharp.1
# DISTKEEP=1 leaves the staging folder dist/ in place. It packs what is built and builds nothing.
DIST_OS   ?= $(shell uname -s | tr 'A-Z' 'a-z' | sed -e 's/^darwin$$/macos/' -e 's/^mingw.*/windows/' -e 's/^msys.*/windows/' -e 's/^ucrt.*/windows/' -e 's/^clang.*/windows/')
DIST_ARCH ?= $(shell uname -m | sed 's/^aarch64$$/arm64/;s/^amd64$$/x86_64/')
DISTZIP   ?= $(PROJ)-$(VERSION)-$(DIST_OS)-$(DIST_ARCH).zip

dist:
	@test -f $(BIN) || { echo "make dist: $(BIN) is not built (run make first)" >&2; exit 1; }
	@test -n "$(VERSION)" || { echo "make dist: no version in inc/$(PROJ).h" >&2; exit 1; }
	rm -rf dist $(DISTZIP)
	mkdir -p dist/include/$(PROJ) dist/docs/$(PROJ)/docs dist/docs/$(PROJ)/man/man1 dist/docs/$(PROJ)/man/es/man1 dist/docs/$(PROJ)/man/fr/man1
	cp $(BIN) dist/
	cp $(RUNTIME) dist/include/$(PROJ)/
	cp LICENSE dist/
	cp README.md README.es.md README.fr.md CHANGELOG.md dist/docs/$(PROJ)/
	cp $(PAGES) dist/docs/$(PROJ)/docs/
	cp $(MANPAGE) dist/docs/$(PROJ)/man/man1/
	for l in es fr; do cp man/$$l/man1/$(PROJ).1 dist/docs/$(PROJ)/man/$$l/man1/ || exit 1; done
	cd dist && zip -qry $(abspath $(DISTZIP)) .
	@if [ -z "$(DISTKEEP)" ]; then rm -rf dist; fi
	@echo "built $(DISTZIP)"

# make release-build: this system's release zip, as the release workflow makes it, tried out; into build/dist. It builds a copy of the sources, so
# bin/ stays as it is. make release-upload: into that release on GitHub, with its checksum (needs gh). For when GitHub has no Mac, for example; on a
# Mac, MAC_ARCH=x86_64 or arm64 is the other kind. See scripts/release-build.sh and scripts/release-upload.sh
.PHONY: release-build release-upload keep-release
release-build:
	@MAKE="$(MAKE)" sh scripts/release-build.sh
release-upload:
	@sh scripts/release-upload.sh $(FILES)
# for make archive: this version's release zips go beside the archive, before `make clean` deletes them
keep-release: | $(filter release-build,$(MAKECMDGOALS))
	@for z in build/dist/v32csharp-$(VERSION)-*.zip; do \
	    [ -f "$$z" ] || continue; n=$${z##*/}; \
	    cp -p "$$z" "../$$n.part" && mv -f "../$$n.part" "../$$n" || exit 1; echo "copied ../$$n"; \
	done

# archive: a zip of the project beside it, named by the version's date (../v32csharp-project-YYYYMMDD.zip)
archive: keep-release
	@$(MAKE) --no-print-directory clean
	@rm -f $(ARCHIVE)
	@zip -qr $(ARCHIVE) . -x '.git' '.git/*' 'build/*' 'build-*/*' 'bin/*' 'dist/*' 'tests/out/*' '*.zip' '*.patch' '*.vbin' '*.v32' '*.memc' \
	    '*.o' '*~' '.*.sw[op]' '*.DS_Store' '*.tmp'
	@echo "wrote $(ARCHIVE)"

FORCE:

.PHONY: all check test mancheck i18ncheck version install uninstall sysinstall sysuninstall clean dist archive FORCE
