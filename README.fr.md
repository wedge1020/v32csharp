[English](README.md) | [Español](README.es.md) | **Français** <!-- langlinks -->

# v32csharp

v32csharp, c'est du C# pour la console Vircon32. La commande `v32csharp` transforme des fichiers `.cs` en C,
et v32cc (`--hosted`) puis v32as font le reste du chemin, comme avec V32BASIC. Les classes, interfaces,
structs, enums, propriétés, génériques, délégués et lambdas, événements, expressions et motifs switch,
l'interpolation de chaînes, ainsi que `List`, `Dictionary`, `Queue`, `Stack` et `StringBuilder`
fonctionnent comme en C#. L'espace de noms `Vircon32` donne accès à la console : textures et sprites,
les manettes, les sons, la musique V32SYNTH, le minuteur de trames et la carte mémoire.

Comme v32c++, il garde les parties coûteuses derrière des options : rien n'est géré par le
ramasse-miettes à moins de compiler avec `--alloc=gc` (ou d'utiliser une arène, `--alloc=arena`), et
les exceptions sont désactivées à moins de compiler avec `--exceptions`. Par défaut, les objets vivent
jusqu'à `v32.Delete`, et un `throw` arrête le programme avec son message.

Version : `20270101-release` (voir « État » plus bas).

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

**Zips de publication sur votre propre ordinateur.** `make release-build` crée le zip de publication de ce système, le
teste et le place dans `build/dist/`, comme le workflow de publication ; `make release-upload` l'ajoute à la version
publiée sur GitHub, avec sa somme de contrôle (il demande d'abord, et a besoin de `gh`). C'est pour quand GitHub n'a
pas de Mac libre : les zips macOS du workflow sont facultatifs. Sur un Mac, `MAC_ARCH=x86_64` ou `arm64` crée celui de
l'autre type. `make archive` copie aussi ces zips dans `../`.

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

## Sa place dans la chaîne d'outils

| étape | outil | quoi |
|---|---|---|
| 1 | `v32csharp` | fichiers `.cs` -> un seul `.c` (le programme et la bibliothèque qu'il utilise, puis `#include "csrt.c"`) |
| 2 | `v32cc --hosted -I <runtime dir>` | `.c` -> `.asm` |
| 3 | `v32as` | `.asm` -> `.vbin` |
| 4 | `packrom` | `.vbin` (et textures et sons) -> cartouche `.v32` |

`-o x.asm` ou `-o x.vbin` exécute les étapes 2 et 3 pour vous (v32cc et v32as pris dans
`$V32CC`/`$V32AS`, à côté de `v32csharp`, ou dans `PATH`). Avec `-g`, des marqueurs `#line` reportent les
lignes C# dans les informations de débogage de v32cc, si bien que v32sim et v32prof indiquent
`game.cs:LINE`. Les lignes de cartouche (`#title`, `#version`, `#saveid`, `#texture`, `#sound`,
`#tone`) fonctionnent comme dans v32cc et V32BASIC, et
`#tilemap Name "level.tmx"` donne une carte Tiled sous la forme `Name[y, x]`, en ROM (`#tilemap Name "ground.vmap" 40` : une carte convertie, large de 40 tuiles).

## Les documents

- [docs/SUBSET.fr.md](docs/SUBSET.fr.md) : « C# pour Vircon32 », le langage : ce qui fonctionne, ce
  qui fonctionne autrement (un mot de 32 bits par valeur, `double` est `float`) et ce qui est laissé de
  côté (LINQ, async, réflexion, types valeur nullables, tuples).
- [docs/USAGE.fr.md](docs/USAGE.fr.md) : la commande, la boucle de trames d'un jeu, la mémoire dans un
  jeu, le débogage, la carte mémoire, la musique, les tests.
- `man v32csharp` : les options.

Ce README, [docs/USAGE.fr.md](docs/USAGE.fr.md), [docs/SUBSET.fr.md](docs/SUBSET.fr.md) et la page de
manuel existent aussi en espagnol et en français (`README.es.md`, `README.fr.md`, `docs/*.es.md`,
`docs/*.fr.md`, `man/es/man1`, `man/fr/man1`) ; `make test` vérifie que les traductions conservent les
titres et les blocs de code des pages anglaises. CHANGELOG.md n'existe qu'en anglais.

## Coûts à activer ou à désactiver

- **Mémoire** : `--alloc=malloc` (par défaut) libère lors de `v32.Delete` (qui appelle `Dispose()`, si
  bien qu'une `List` libère aussi son stockage) ; `--alloc=arena` libère d'un coup tout ce qui a été
  alloué depuis une marque ; `--alloc=gc` ajoute un ramasse-miettes à marquage et balayage. v32csharp
  avertit des chaînes construites dans une boucle que rien ne libère.
- **Exceptions** : désactivées ; `--exceptions` ajoute une pile de gestionnaires fondée sur setjmp.
  `finally` et `using` fonctionnent dans les deux cas.
- **Vérifications** : les bornes des tableaux sont vérifiées (`--no-bounds-check` supprime ces
  vérifications) ; la division entière par zéro est toujours vérifiée, car le matériel s'arrêterait ;
  null est vérifié là où le matériel ne le détecterait pas (`--null-checks` vérifie chaque accès).
- **Les génériques** sont développés pour chaque type, comme les templates C++ : c'est rapide, au prix
  d'une certaine taille de code.
- **`long`** fait 64 bits (l'option `--long-long=64` de v32cc, transmise seulement quand le programme
  l'utilise).

## Compilation et installation

Il vous faut un compilateur C99 et `make` (`gmake` sur les BSD) ; v32csharp n'utilise rien d'autre que la
bibliothèque C.

```sh
make                      # bin/v32csharp
make check                # the tests (needs v32cc, v32as, v32sim; V32CC, V32AS, V32SIM name them)
make test                 # the same when they are found, else only the translation to C
make install              # to your home folder: ~/bin/v32csharp, ~/share/v32csharp/lib, ~/man
make sysinstall           # to /usr/local, in the v32tools layout (sudo as needed)
make uninstall            # remove the home-folder install (sysuninstall: the /usr/local one)
make dist                 # v32csharp-VERSION-OS-ARCH.zip, laid out for the v32tools folder
```

Jusqu'au 27 décembre 2026, le programme s'appelait v32cs. Installer v32csharp ne retire pas une ancienne installation de
v32cs : retirez-la avec `make uninstall` ou `make sysuninstall` de v32cs lui-même, ou supprimez à la main `v32cs`, son
environnement d'exécution et sa page de manuel. Les anciens noms fonctionnent encore pour l'instant : `V32CS_LIB` est lu
quand `V32CSHARP_LIB` n'est pas défini, les symboles `V32CS`, `V32CS_GC`, etc. restent définis à côté de `V32CSHARP`,
`V32CSHARP_GC` et des autres, et un programme sans `#saveid` ni `#title` signe toujours sa carte mémoire `V32CS`, si bien
que les sauvegardes faites avant le changement de nom sont gardées.

`make sysinstall` place `v32csharp` dans `/usr/local/bin`, l'environnement d'exécution et la bibliothèque
dans `/usr/local/Vircon32/v32tools/include/v32csharp`, les documents dans
`/usr/local/Vircon32/v32tools/docs/v32csharp` et la page de manuel dans `/usr/local/share/man`
(`SYSPREFIX=` désigne un autre préfixe ; `DESTDIR=` prépare l'installation dans un répertoire
intermédiaire). `DEST_LANG=es` ou `DEST_LANG=fr` (par défaut `en`) installe les documents et la page de
manuel en espagnol ou en français, sous les noms habituels : `sudo make sysinstall DEST_LANG=es`. CMake
installe les pages traduites à côté des pages anglaises (`man/es/man1`, `man/fr/man1`, `README.es.md`
...).

CMake fait la même chose :

```sh
cmake -S . -B build-cmake
cmake --build build-cmake
ctest --test-dir build-cmake    # the full suite only when v32cc, v32as, v32sim and python3 are found
sudo cmake --install build-cmake
cmake --build build-cmake --target uninstall
```

Sous Windows, `cmake --install` copie aussi à côté de v32csharp les DLL qu'il charge depuis MSYS2 (libgcc, libwinpthread, etc.), pour qu'il fonctionne hors du shell MSYS2 (CMake 3.21 ou plus récent).

Le zip produit par `make dist` se décompresse dans le dossier v32tools (`/usr/local/Vircon32/v32tools`,
ou `C:\Program Files\Vircon32\v32tools`) : `v32csharp`, `include/v32csharp/` avec l'environnement d'exécution
et la bibliothèque, `LICENSE` et `docs/v32csharp/`. Le programme trouve son environnement d'exécution à
côté de lui-même ; `v32csharp --print-runtime-dir` indique où (`V32CSHARP_LIB` en désigne un autre).

v32csharp nécessite v32cc 20261224-dev ou plus récent (`#tilemap`, `--long-long=64`, `<v32synth.h>`, malloc et free en
mode hébergé, blocs asm avec étiquettes).

## État

Jeune, mais déjà utilisé pour un jeu complet (Embers of Qasira, un RPG) : le sous-ensemble décrit dans
[docs/SUBSET.fr.md](docs/SUBSET.fr.md) fonctionne de bout en bout et est testé dans v32sim
(`make check` : 42 vérifications). Ensuite, à peu près dans cet ordre : les fonctions locales, les types
valeur nullables, les tuples, puis un environnement d'exécution plus petit pour les programmes qui
n'utilisent pas l'écran texte de la console.

## Organisation

```
src/            lex.c parse.c sema.c expr.c emit.c scripts.c main.c util.c tmx.c (the translator, C99)
inc/            v32csharp.h (shared declarations), emit_int.h (the code generator's)
lib/v32csharp/      csrt.h csrt.c (the run time, compiled by v32cc);
                System.cs Collections.cs Vircon32.cs (the library, in C#, read with each program)
samples/        hello.cs; catch.cs (+ gfx/, sfx/: sprites, sounds, the best score on the memory card)
tests/          run.sh, feature tests, expected screens, gfx/, sfx/, tone/, maps/,
                mkcart.py (vbin + PNGs + WAVs -> cartridge; --blank-card for v32sim -M)
tests/mancheck.sh, tests/package_test.sh   lint the manual page; test an unpacked release zip
docs/           SUBSET.md (the language), USAGE.md (the workflow); *.es.md, *.fr.md: Spanish, French
man/man1/       v32csharp.1 (man/es/man1, man/fr/man1: Spanish, French)
tests/checki18n.py   the translations keep pace with the English pages (make test, make check)
CMakeLists.txt, cmake/   the CMake build
.github/        workflows: ci.yml (each push), release-builds.yml (zips for every system)
```

## Licence

BSD à 3 clauses (voir LICENSE).
