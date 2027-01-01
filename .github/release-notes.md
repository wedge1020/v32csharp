**v32csharp** is C# for the [Vircon32](https://www.vircon32.com) console. It translates a subset of the language to C, which v32cc (`--hosted`) compiles, v32as assembles and `packrom` turns into a cartridge; `--rom-xml` also writes build scripts (`Make.sh`, `Make.bat`) that do all of that in one go. Write C# as you would for a small Unity or MonoGame game, and it runs on the console with no virtual machine under it.

This is the first release (`@VERSION@`). The subset is already enough for a whole game: *Embers of Qasira*, an RPG of about 3000 lines, was written with it.

## What it does

- **The language:** classes with single inheritance, interfaces, structs, enums, properties and indexers, operators, generics, delegates, lambdas and events, iterators (`yield`), `foreach`, `switch` with patterns and switch expressions, string interpolation, and 64-bit `long`.
- **The library:** `List`, `Dictionary`, `Queue`, `Stack`, `StringBuilder`, `Math`, `Random`, `Array`, the methods of `string`, and `Console` on an 80x24 text screen.
- **The console:** the `Vircon32` classes reach textures and sprites, whole tile layers, sounds, V32SYNTH music, the gamepads, the frame timer and memory card saves that are read back to make sure they are there.
- **Assets named in the source:** `#title`, `#version`, `#texture`, `#sound`, `#tone` (V32SYNTH music and effects) and `#tilemap` (a layer of a [Tiled](https://www.mapeditor.org) map in ROM, from a `.tmx` or a `.vmap`).
- **Costs are switches:** as in v32c++, there is no garbage collector and there are no exceptions by default. An object lives until `v32.Delete`; `--alloc=arena` or `--alloc=gc` choose another memory mode, and `--exceptions` turns on `try`/`catch`. Array bounds are checked, and `--no-bounds-check` turns that off.
- **Fast enough for games:** generics are expanded for each type, constant tables stay in ROM, and `-O1` to `-O3` run v32opt on the result.
- **Debugging in C#:** with `-g`, v32sim steps through the `.cs` lines.

## What it does not do

LINQ, `async`, reflection, `dynamic`, nullable value types, tuples, local functions, records and `unsafe` are left out, and v32csharp says so by name when a program uses them. `double` is the same as `float`, because the console has no 64-bit floats. `private`, `protected` and `readonly` are read but not enforced. `docs/SUBSET.md` has the whole list.

## Downloads

Pick the zip for your system: `v32csharp-@VERSION@-<os>-<arch>.zip`.

| System | Architectures |
| --- | --- |
| Windows | x86_64; arm64 when its (optional) build succeeded |
| macOS | x86_64 (Intel), arm64 (Apple silicon), once they are built: GitHub does not always have a Mac free |
| Linux | x86_64, arm64, armv7 and armv8 (Raspberry Pi) |
| OpenBSD 7.9, Haiku R1/beta6 | included when their (optional) builds succeeded |

Each zip unpacks straight into your `v32tools` folder (`/usr/local/Vircon32/v32tools`, or `C:\Program Files\Vircon32\v32tools` on Windows). It holds `v32csharp`, its run time and C# library in `include/v32csharp/` (found beside the program; `v32csharp --print-runtime-dir` shows where), the `LICENSE`, and under `docs/v32csharp/` `CHANGELOG.md` and, in English, Spanish and French, the README, `docs/USAGE.md`, `docs/SUBSET.md` and the manual page. Check a download against `SHA256SUMS.txt`.

v32csharp itself needs nothing but the C library. To build cartridges you also need, on your `PATH`:

- **v32cc `20261224` or later** (`20261229` for `.vmap` maps). The `20261207-release` of v32cc is too old.
- v32as, and v32opt for `-O1` to `-O3`.
- the Vircon32 DevTools (`packrom`, `png2vircon`, `wav2vircon`).

## Quick start

```csharp
#title "hello"
using System;

static class Program
{
    static void Main()
    {
        string name = "Vircon32";
        Console.WriteLine($"Hello, {name}!");
    }
}
```

```sh
mkdir -p obj
v32csharp hello.cs -o obj/hello.vbin --rom-xml=obj/hello.xml   # also writes Make.sh and Make.bat
bash Make.sh                                                   # the cartridge: bin/hello.v32
```

To try it without installing anything, the [v32emu IDE](https://wedge1020.github.io/v32emu/ide.html) builds and runs C# in the browser. The [C# tutorials in v32ref](https://github.com/wedge1020/v32ref/tree/main/v32csharp) go from a first program to three finished games.

**If you used v32cs:** v32csharp is its new name. Remove the old install with v32cs's own `make uninstall`; programs and memory card saves keep working.

To build from source: a C99 compiler and `make` (`gmake` on the BSDs), then `make`, `make check` and `make install` (to your home folder) or `make sysinstall` (to `/usr/local`); or CMake (`cmake -S . -B build-cmake && cmake --build build-cmake`).

Bug reports and feature requests are welcome in the [issues](https://github.com/wedge1020/v32csharp/issues).
