#!/bin/sh
# usage: package_test.sh PACKAGE_DIR VERSION
# The release zip (make dist), unpacked into PACKAGE_DIR, as a user would have it: every file is
# there, the translator runs from there, names its version, finds the run time packed beside it
# (include/v32csharp) and translates a program to C. With V32CC set (or v32cc in PATH) the C is
# also compiled against that run time.
unset V32CSHARP_LIB   # the packed run time, not one named in the environment
[ $# -eq 2 ] || { echo "usage: package_test.sh PACKAGE_DIR VERSION" >&2; exit 2; }
P=$(cd "$1" && pwd) || exit 2
V=$2
if [ -f "$P/v32csharp.exe" ]; then X=.exe; else X=; fi
T=$(mktemp -d "${TMPDIR:-/tmp}/v32csharppkg.XXXXXX") || exit 2
trap 'rm -rf "$T"' EXIT
pass=0 fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $*"; }
there() { if [ -f "$P/$1" ]; then ok; else bad "missing from the package: $1"; fi; }

for f in v32csharp$X LICENSE include/v32csharp/csrt.h include/v32csharp/csrt.c \
         include/v32csharp/System.cs include/v32csharp/Collections.cs include/v32csharp/Vircon32.cs \
         docs/v32csharp/README.md docs/v32csharp/CHANGELOG.md docs/v32csharp/docs/USAGE.md docs/v32csharp/docs/SUBSET.md \
         docs/v32csharp/man/man1/v32csharp.1; do
    there "$f"
done

out=$("$P/v32csharp$X" --version 2>&1)
case "$out" in
    "v32csharp $V") ok ;;
    *) bad "--version: wanted 'v32csharp $V', got: $out" ;;
esac

# the run time it uses must be the packed one (V32CSHARP_LIB unset, run from another folder)
cd "$T" || exit 2
rt=$("$P/v32csharp$X" --print-runtime-dir 2>&1)
if [ -f "$rt/csrt.h" ] && cmp -s "$rt/csrt.h" "$P/include/v32csharp/csrt.h"; then ok; else bad "--print-runtime-dir gave '$rt', not the packed include/v32csharp"; fi

printf 'using System;\nclass P { static void Main() { Console.WriteLine("HELLO"); } }\n' >hello.cs
if "$P/v32csharp$X" hello.cs >log 2>&1 && grep -q '#include "csrt.h"' hello.c; then ok
else bad "v32csharp hello.cs"; cat log; fi

V32CC=${V32CC:-v32cc}
if command -v "$V32CC" >/dev/null 2>&1; then
    if "$P/v32csharp$X" hello.cs -o hello.asm >log 2>&1 && [ -s hello.asm ]; then ok
    else bad "v32csharp hello.cs -o hello.asm (with $V32CC)"; cat log; fi
else
    echo "package_test.sh: no v32cc: the C was not compiled"
fi

echo "package_test.sh: $pass passed, $fail failed"
[ "$fail" = 0 ]
