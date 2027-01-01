# v32csharp

**English** | [Español](README.es.md) | [Français](README.fr.md) <!-- langlinks -->

v32csharp is C# for the Vircon32 console. The `v32csharp` command turns `.cs` files into C, and v32cc
(`--hosted`) and v32as take it the rest of the way, as with V32BASIC. Classes, interfaces,
structs, enums, properties, generics, delegates and lambdas, events, switch expressions and
patterns, string interpolation, and `List`, `Dictionary`, `Queue`, `Stack` and `StringBuilder`
work as in C#. The `Vircon32` namespace reaches the console: textures and sprites, the
gamepads, sounds, V32SYNTH music, the frame timer and the memory card.

Like v32c++, it keeps the costly parts behind switches: nothing is garbage collected unless you
build with `--alloc=gc` (or use an arena, `--alloc=arena`), and exceptions are off unless you
build with `--exceptions`. The default is objects that live until `v32.Delete`, and a `throw`
that stops the program with its message.

Version: `20270101-release` (see "Status" below).

```sh
make                                     # bin/v32csharp
bin/v32csharp hello.cs                       # hello.c
bin/v32csharp hello.cs -o hello.vbin         # runs v32cc --hosted and v32as too
bin/v32csharp game.cs -o obj/game.vbin --rom-xml=obj/game.xml   # packrom's definition, Make.sh and Make.bat
./Make.sh                                # the whole cartridge: bin/game.v32
make check                               # tests/run.sh: needs v32cc, v32as, v32sim (also beside it, as in v32tools)
make version [VERSION=YYYYMMDD-dev]      # show the version, or set it everywhere
make archive                             # ../v32csharp-project-YYYYMMDD.zip
```

**Release zips on your own computer.** `make release-build` makes this system's release zip, tests it and puts it in
`build/dist/`, as the release workflow does; `make release-upload` adds it to the release on GitHub, with its checksum
(it asks first, and needs `gh`). This is for when GitHub has no Mac free: the workflow's macOS zips are optional. On a
Mac, `MAC_ARCH=x86_64` or `arm64` makes the other kind. `make archive` copies these zips to `../` too.

```csharp
#title "hello"
using System;
using System.Collections.Generic;

static class Program
{
    static void Main()
    {
        var names = new List<string> { "Ann", "Bo" };
        foreach (var n in names)
            Console.WriteLine($"Hello, {n}!");
    }
}
```

## How it fits the toolchain

| step | tool | what |
|---|---|---|
| 1 | `v32csharp` | `.cs` files -> one `.c` (the program and the library it uses, then `#include "csrt.c"`) |
| 2 | `v32cc --hosted -I <runtime dir>` | `.c` -> `.asm` |
| 3 | `v32as` | `.asm` -> `.vbin` |
| 4 | `packrom` | `.vbin` (and textures and sounds) -> `.v32` cartridge |

`-o x.asm` or `-o x.vbin` runs steps 2 and 3 for you (v32cc and v32as from `$V32CC`/`$V32AS`,
beside `v32csharp`, or `PATH`). With `-g`, `#line` markers carry the C# lines into v32cc's debug
information, so v32sim and v32prof report `game.cs:LINE`. Cartridge lines (`#title`,
`#version`, `#saveid`, `#texture`, `#sound`, `#tone`) work as in v32cc and V32BASIC, and
`#tilemap Name "level.tmx"` gives a Tiled map as `Name[y, x]`, in ROM (`#tilemap Name "ground.vmap" 40`: a converted one, 40 tiles wide).

## The documents

- [docs/SUBSET.md](docs/SUBSET.md): "C# for Vircon32", the language: what works, what works
  differently (one 32-bit word per value, `double` is `float`), and what is left out (LINQ,
  async, reflection, nullable value types, tuples).
- [docs/USAGE.md](docs/USAGE.md): the command, a game's frame loop, memory in a game,
  debugging, the memory card, music, the tests.
- `man v32csharp`: the options.

## Costs that are opt-in or opt-out

- **Memory**: `--alloc=malloc` (default) frees on `v32.Delete` (which calls `Dispose()`, so a
  `List` frees its storage too); `--alloc=arena` frees everything since a mark at once;
  `--alloc=gc` adds a mark-and-sweep collector. v32csharp warns about strings built in a loop that
  nothing frees.
- **Exceptions**: off; `--exceptions` adds a setjmp handler stack. `finally` and `using` work
  either way.
- **Checks**: array bounds are checked (`--no-bounds-check` drops them); integer division by
  zero is always checked, because the hardware would halt; null is checked where the hardware
  would not catch it (`--null-checks` checks every access).
- **Generics** are expanded per type, as C++ templates are: fast, at some cost in code size.
- **`long`** is 64-bit (v32cc's `--long-long=64`, passed only when the program uses it).

## Build and install

You need a C99 compiler and `make` (`gmake` on the BSDs); v32csharp uses nothing but the C library.

```sh
make                      # bin/v32csharp
make check                # the tests (needs v32cc, v32as, v32sim; V32CC, V32AS, V32SIM name them)
make test                 # the same when they are found, else only the translation to C
make install              # to your home folder: ~/bin/v32csharp, ~/share/v32csharp/lib, ~/man
make sysinstall           # to /usr/local, in the v32tools layout (sudo as needed)
make uninstall            # remove the home-folder install (sysuninstall: the /usr/local one)
make dist                 # v32csharp-VERSION-OS-ARCH.zip, laid out for the v32tools folder
```

Until December 27, 2026 the program was called v32cs. Installing v32csharp does not remove an old v32cs install: take
it out with v32cs's own `make uninstall` or `make sysuninstall`, or delete `v32cs`, its run time and its man page by hand.
The old names still work for now: `V32CS_LIB` is read when `V32CSHARP_LIB` is not set, the symbols `V32CS`, `V32CS_GC`
and so on are still defined beside `V32CSHARP`, `V32CSHARP_GC` and the rest, and a program without `#saveid` or `#title`
still signs its memory card `V32CS`, so saves made before the rename are kept.

`make sysinstall` puts `v32csharp` in `/usr/local/bin`, the run time and the library in
`/usr/local/Vircon32/v32tools/include/v32csharp`, the docs in `/usr/local/Vircon32/v32tools/docs/v32csharp`
and the manual page in `/usr/local/share/man` (`SYSPREFIX=` names another prefix; `DESTDIR=`
stages it).

CMake does the same:

```sh
cmake -S . -B build-cmake
cmake --build build-cmake
ctest --test-dir build-cmake    # the full suite only when v32cc, v32as, v32sim and python3 are found
sudo cmake --install build-cmake
cmake --build build-cmake --target uninstall
```

On Windows, `cmake --install` also copies the DLLs that v32csharp loads from MSYS2 (libgcc, libwinpthread and the like) beside it, so it runs outside the MSYS2 shell (CMake 3.21 or later).

The zip from `make dist` unpacks into the v32tools folder (`/usr/local/Vircon32/v32tools`, or
`C:\Program Files\Vircon32\v32tools`): `v32csharp`, `include/v32csharp/` with the run time and the
library, `LICENSE` and `docs/v32csharp/`. The program finds its run time beside itself;
`v32csharp --print-runtime-dir` shows where (`V32CSHARP_LIB` names another).

v32csharp needs v32cc 20261224-dev or later (`#tilemap`, `--long-long=64`, `<v32synth.h>`, hosted malloc and free,
asm blocks with labels).

## Status

Early, but used for a whole game (Embers of Qasira, an RPG): the subset in [docs/SUBSET.md](docs/SUBSET.md) works end to end and is tested
in v32sim (`make check`: 42 checks). Next, in about this order: local
functions, nullable value types, tuples, then a smaller run time for
programs that do not use the console text screen.

## Layout

```
src/            lex.c parse.c sema.c expr.c emit.c scripts.c main.c util.c tmx.c (the translator, C99)
inc/            v32csharp.h (shared declarations), emit_int.h (the code generator's)
lib/v32csharp/      csrt.h csrt.c (the run time, compiled by v32cc);
                System.cs Collections.cs Vircon32.cs (the library, in C#, read with each program)
samples/        hello.cs; catch.cs (+ gfx/, sfx/: sprites, sounds, the best score on the memory card)
tests/          run.sh, feature tests, expected screens, gfx/, sfx/, tone/, maps/,
                mkcart.py (vbin + PNGs + WAVs -> cartridge; --blank-card for v32sim -M)
tests/mancheck.sh, tests/package_test.sh   lint the manual page; test an unpacked release zip
docs/           SUBSET.md (the language), USAGE.md (the workflow)
man/man1/       v32csharp.1
CMakeLists.txt, cmake/   the CMake build
.github/        workflows: ci.yml (each push), release-builds.yml (zips for every system)
```

## License

BSD 3-Clause (see LICENSE).
