# xPerm 2.0.4 — a LibraryLink paclet

This project packages José M. Martín-García's xPerm permutation-group library as
a Wolfram Language paclet. It keeps the `` xAct`xPerm` `` context and replaces the
external WSTP executable with the C++ Butler–Portugal and Niehoff canonicalizers
from [xpermLibraryLink](https://github.com/wtbgagoa/xpermLibraryLink), pinned to
commit `581155bed4a738f7108e55e00ac25c2be431f70e`.

The project includes 83 reference pages generated from symbol usage messages,
a guide, and a tutorial adapted from `xPermDoc.nb`. DocumentationTools authoring
sources in `Documentation/` are compiled by Wolfram's `PacletBuild`, including
Documentation Center navigation and search indexes. Original source notebooks,
copyright notices, and native source provenance are retained. This is a local
modernization, not an official xAct release.

## Build

Requirements: CMake 3.20 or newer, a C++17 compiler, and a licensed Wolfram
Language 13.0 or newer installation with its LibraryLink SDK. Documentation
builds additionally require Wolfram's front end, Java runtime, DocumentationTools
and PacletTools. Wolfram Language
15.0.1 on Linux x86-64 is the tested configuration. No WSTP SDK or external xAct
installation is required to build and use xPerm itself.

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
ctest --test-dir build --output-on-failure
```

CMake builds the C++ library and stages the input paclet at
`build/paclet-source/xPerm`. One call to `` PacletTools`PacletBuild `` then compiles
the documentation and creates both the complete paclet tree at
`build/paclet/xPerm` and the archive at `build/paclet/xPerm-2.0.4.paclet`.
Multi-configuration generators add the build configuration below these paths.

The default build creates the archive when a kernel is available. For everyday
code development, use `-DXPERM_BUILD_PACLET=OFF`: this builds the library and
stages the source without invoking the documentation compiler. The explicit
`paclet` target remains available whenever a complete package is needed:

```sh
cmake --build build --target paclet
```

Native sources are vendored, so C++ builds do not download dependencies.
Wolfram's documentation tools may install helper paclets on first use.

If Wolfram is not found automatically, configure it explicitly:

```sh
cmake -S . -B build \
  -DWOLFRAM_INSTALL_DIR=/path/to/Wolfram/installation \
  -DWOLFRAM_KERNEL_EXECUTABLE=/path/to/WolframKernel
```

The SDK can instead be selected with `WOLFRAM_LIBRARY_INCLUDE_DIR`, pointing at
the directory containing `WolframLibrary.h`. Cross compilation requires the
target `WOLFRAM_SYSTEM_ID` and matching target headers/compiler. Produce a
separate binary paclet for each system; platform-specific artifacts must be
built and tested on their target systems.

For C++ algorithms and native tests without a Wolfram installation:

```sh
cmake -S . -B build-native -DBUILD_LIBRARYLINK=OFF
cmake --build build-native --parallel
ctest --test-dir build-native --output-on-failure
```

### C++ documentation with Doxygen

Install Doxygen 1.9.1 or newer, then configure CMake to make the `doxygen`
target available. Graphviz is optional and enables class diagrams. For a
documentation-only build without a Wolfram installation:

```sh
cmake -S . -B build-docs -DBUILD_LIBRARYLINK=OFF -DBUILD_TESTING=OFF
cmake --build build-docs --target doxygen
```

Open `build-docs/docs/html/index.html`. XML output is in `build-docs/docs/xml`
and warnings are written to `build-docs/docs/warnings.log`. The target also
works in existing build directories after reconfiguring with Doxygen installed.
It runs only when requested and does not compile the C++ libraries or paclet.
Normal builds do not require Doxygen, Graphviz or LaTeX.

This builds the vendored xpermLibraryLink API reference and algorithm guide,
preserving their upstream title and authorship. The guide's Wolfram integration
pages and build instructions describe the upstream project; use this README
for this paclet's build commands and Wolfram interface. Paclet documentation
continues to use `PacletBuild`.

## Develop in VS Code

Open `xPerm.code-workspace` (or open this project directory), accept the
recommended extensions, and choose the **dev** configure preset when CMake
Tools prompts. The workspace uses **clangd** for C++ completion, diagnostics
and formatting. Microsoft C/C++ is recommended for its GDB debugger;
its competing IntelliSense, completion and diagnostic features are disabled
in this workspace. The Wolfram extension handles `.wl`, `.m`, `.wls` and `.wlt`.

| Preset | Purpose |
| --- | --- |
| `dev` | Debug LibraryLink build and source tests; leaves documentation compilation and automatic archive creation off. |
| `release` | Optimized build, official documentation compilation, paclet archive and installation test. |
| `native-debug` | C++ algorithms and tests without the Wolfram SDK or kernel. |

The presets use Unix Makefiles, matching the development host; Ninja is not
required. Builds stay in `build/<preset>`. Prefix installs from these presets
default to `build/<preset>/install`, without registering a paclet.

- **Ctrl+Shift+B** runs **xPerm: Build active preset**. It configures CMake and
  refreshes `compile_commands.json` before building.
- **Tasks: Run Test Task** runs **xPerm: Test active preset**, building first.
- **Tasks: Run Task → xPerm: Build paclet (release)** builds the native library,
  compiles the edited documentation with `PacletBuild`, and creates the archive.
- For C++ debugging, select an executable in CMake Tools (for example,
  `canonicalizer_tests`), keep the `dev` or `native-debug` preset selected,
  and press **F5** with **xPerm: Debug selected CMake executable (GDB)**.
  This launch configuration uses GDB on the Linux development host.

All configure presets enable CMake's compilation database. CMake Tools copies
the selected database to the project root; the supplied configure task also
copies it explicitly. This gives [clangd](https://clangd.llvm.org/installation#project-setup)
the actual compiler flags, C++ include paths and LibraryLink SDK headers, with
no duplicated include-path settings. After switching presets, configure again
to refresh the database. Generated databases, builds and clangd caches are
ignored by Git.

The same development setup works from a terminal:

```sh
cmake --preset dev
cmake -E copy_if_different build/dev/compile_commands.json compile_commands.json
cmake --build --preset dev --parallel
ctest --preset dev
```

For personal compiler or Wolfram paths, add an ignored `CMakeUserPresets.json`
with a configure preset inheriting `dev` (and matching build/test presets).
Override `WOLFRAM_INSTALL_DIR`, `WOLFRAM_KERNEL_EXECUTABLE` or
`CMAKE_CXX_COMPILER` there. Keep paths specific to your machine out of the
shared settings. The existing optional xTensor checks can be enabled with
`XPERM_TEST_XTENSOR=ON` in that preset.

Edit Wolfram code in VS Code. Open the authoring notebooks under
`Documentation/English` in the Wolfram front end and edit them directly with
DocumentationTools; there is no regeneration step.

## Install and use

In a fresh Wolfram session, install the generated `.paclet` archive by absolute
path, then load the established context:

```wl
PacletInstall["/absolute/path/to/xPerm-2.0.4.paclet"]
Needs["xAct`xPerm`"]

CanonicalPerm[
  xAct`xPerm`Cycles[{1, 2}], 2,
  GenSet[-xAct`xPerm`Cycles[{1, 2}]], {1, 2}, {},
  Method -> "Niehoff"
]
(* -Images[{1, 2}] *)
```

Use a fresh kernel when switching from the old xPerm or the separate
`xPermLibraryLink` overlay. They export or alter the same xPerm definitions;
loading both implementations in one session is not a supported migration path.
Existing xTensor users should load this paclet before xTensor. Installing this
paclet does not move or edit an existing xAct installation.

After a full build with `XPERM_BUILD_PACLET=ON`, CMake provides these
installation paths:

```sh
# Copy the complete paclet tree under a chosen prefix; no Wolfram registration.
cmake --install build --prefix /chosen/prefix --component Paclet

# Copy the archive, or install the C++ libraries/headers separately.
cmake --install build --prefix /chosen/prefix --component Archive
cmake --install build --prefix /chosen/prefix --component Native

# Explicitly register the archive in the Wolfram user's paclet repository.
cmake --build build --target paclet-install
```

The passive paclet tree defaults to
`share/Wolfram/Paclets/xPerm-2.0.4` under the prefix. Override the relative path
with `XPERM_PACLET_INSTALL_DIR`. To load a passive installation without
registering it, use `PacletDirectoryLoad["/absolute/path/to/the/paclet/tree"]`
before `Needs`. Set `XPERM_PACLET_BASE_DIRECTORY` to an absolute path at CMake
configuration time to make `paclet-install` use a separate repository. Ordinary
builds, tests and prefix installs do not register the paclet in the user's
repository.

## Backend selection

| Selection on `CanonicalPerm` | Behavior |
| --- | --- |
| `Method -> Automatic` | Uses the C++ Butler–Portugal backend when available; otherwise uses the original xPerm algorithms. |
| `Method -> "ButlerPortugal"` | Requires the C++ Butler–Portugal canonicalizer. `"xPerm"` is an alias. |
| `Method -> "Niehoff"` | Requires the C++ Niehoff canonicalizer. |
| `Method -> "TensorReduce"` | Uses the built-in `` System`TensorReduce `` algorithm without a native library or native fallback. |
| `Method -> "WolframLanguage"` | Uses the original interpreted xPerm permutation-group algorithms, retained for compatibility. |

`"TensorReduce"` and `"WolframLanguage"` select different algorithms. Timing
`"WolframLanguage"` measures the original xPerm implementation; it does not
measure the built-in `TensorReduce` implementation used by the corresponding
xpermLibraryLink backend.

With xTensor loaded, select TensorReduce on an algebraic tensor operation.
The regression in `tests/xtensor_integration.wl` defines `FProduct[n]` as a
cyclic contraction of n identical antisymmetric rank-two tensors:

```wl
ToCanonical[FProduct[125], Method -> "TensorReduce"]
```

`ToCanonical` belongs to xTensor; `FProduct` is defined in that regression.
For direct permutation canonicalization, pass the same option to
`CanonicalPerm`. An explicit TensorReduce request never switches to a C++
canonicalizer.

xTensor independently uses `Method` for incompatible-derivative handling. For
expressions needing that machinery, set
`SetOptions[CanonicalPerm, Method -> "TensorReduce"]` and leave `ToCanonical`
at its derivative-handling default. This paclet does not modify xTensor itself.
`OrderedBase` does not affect TensorReduce's choice of representative.

Set a session default with
`SetOptions[CanonicalPerm, Method -> "Niehoff"]`. This also selects the backend
when xTensor calls `CanonicalPerm` without an explicit method.

The old `MathLink` option is retained for source compatibility and now controls
LibraryLink. With `Method -> Automatic`, `MathLink -> Automatic` permits fallback
to the original xPerm algorithms, `True` requires native execution, and `False`
selects those original algorithms. An explicit native method conflicts with
`MathLink -> False`; explicit `"TensorReduce"` or `"WolframLanguage"` conflicts
with `MathLink -> True`. Conflicting requests fail with a message. TensorReduce
accepts `MathLink -> Automatic` or `False` and has no native fallback. No option
starts a WSTP process. Failures are reported rather than silently changing an
explicitly selected backend.

`LoadxPermLibrary[]` loads the bundled library; a path argument selects a
specific build. `UnloadxPermLibrary[]` releases loaded functions, and
`xPermLibraryLoadedQ[]` reports whether they are loaded. `$xpermLibrary` gives
the loaded path, and `$xpermQ` is the compatibility status flag.
`$xpermExecutable` and `$xpermLink` are deprecated and have value `None`.

Native canonicalizers return signed `Images` expressions, or `0` for a
vanishing configuration. Different canonicalizers, including TensorReduce,
can choose different equivalent signed representatives of the same double
coset. Use the same method throughout a calculation when comparing canonical
forms for equality; translating permutation notation alone does not make
representatives selected by different methods identical. Slot symmetries, free
labels, symmetric/antisymmetric/no-metric dummy sets, repeated indices, and
signs use the original xPerm conventions. Multiterm tensor identities are
outside xPerm's scope.

## Documentation and provenance

After installing the built paclet, open `paclet:xPerm/guide/xPerm` in the
Documentation Center. The tutorial is `paclet:xPerm/tutorial/xPermTutorial`;
reference pages use `paclet:xPerm/ref/SymbolName`. Pages for
`` System`Symmetric ``, `` System`Antisymmetric ``, and `` System`Method `` describe
xPerm's extensions without replacing Wolfram's own reference pages.

`Documentation/English` is the only documentation source tree. It contains
83 reference notebooks, one guide and one tutorial, using Wolfram's official
DocumentationTools authoring styles and metadata. Edit these notebooks directly.
Compiled pages and search indexes exist only in the build output and the
installed paclet.

The CMake `paclet` target delegates documentation compilation and packaging to
[`` PacletTools`PacletBuild ``](https://reference.wolfram.com/language/PacletTools/ref/PacletBuild.html).
Its standard incremental build handles changed notebooks. The same operation
can be run in Wolfram Language after `cmake --build build --target stage-paclet`:

```wl
Needs["PacletTools`"]
PacletBuild[
  "/absolute/path/to/build/paclet-source/xPerm",
  "/absolute/path/to/build/paclet"
]
```

The tutorial follows a single sequential Wolfram session. Evaluate the initial
`` Needs["xAct`xPerm`"] `` cell once, then run the examples from top to bottom with
Shift+Enter. Setup cells introduce variables and group data shared by subsequent
computations, following the pattern of `xPermDoc.nb`. No kernel restart is needed
between chapters. When returning to an earlier section, reevaluate it from its first setup
cell before continuing. The historical large exhaustive searches are explained
alongside bounded runnable comparisons; the complete original notebook remains
in `SourceNotebooks`.

Original xPerm Wolfram code and tutorial: José M. Martín-García. LibraryLink
and C++ modernization: Thomas Bäckdahl and Alfonso García-Parrado, with the
additional contributions and AI-assisted development acknowledged in the
upstream source comments. The improved algorithm derives from Ben Niehoff's
work. Original notices and the applicable GPL license texts remain in this
distribution; see `NOTICE.md` and `Native/upstream/PROVENANCE.md`.

See `VALIDATION.md` for the actual build and test results and their limits.

To enable the optional compatibility test against an installed xTensor, add
`-DXPERM_TEST_XTENSOR=ON` when configuring CMake. The test skips if xTensor is
absent. `tests/installed_paclet.wl` exercises an archive in an explicitly
isolated paclet repository; see its header for invocation.
