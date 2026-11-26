# Validation of xPerm 2.0.4

Validation date: 2026-11-05. Host: Linux x86-64, GNU C++ 16.2.1, Wolfram
Language 15.0.1 and PacletTools 14.0.1.0. Native source remains pinned to
`581155bed4a738f7108e55e00ac25c2be431f70e` of xpermLibraryLink.

## PacletBuild and documentation

The CMake `paclet` target calls `` PacletTools`PacletBuild `` once on the staged
input paclet. The official builder compiles the documentation, generates its
indexes and creates the archive. There is no separate documentation compiler,
generator, source manifest or custom build report.

`Documentation/English` contains the **85 editable DocumentationTools
notebooks**: 83 symbol references, a guide and a tutorial. The method documentation distinguishes the new TensorReduce adapter from
the retained interpreted WolframLanguage implementation. Compiled documentation and
indexes are generated only under the build directory and in the installed
paclet. The removed source directories are absent from the source distribution
and the runtime archive.

Verified results:

- All 85 notebooks compile with `PacletBuild`, with navigation and official
  Index, SearchIndex and SpellIndex output. The full build returns Success and
  exits successfully. The 2.0.4 build emits this host's known headless
  front-end autorelease warnings during cleanup; the pages, indexes, archive
  installation and documentation search are verified independently. The
  initial 2.0.3 full build had additionally reported a front-end shutdown
  SIGSEGV after creating its archive; that prior issue is recorded here for
  completeness and was not observed in the 2.0.4 full build.
- The documentation test checks coverage directly against the runtime API:
  **80 public xPerm symbols and three System extensions**. It verifies the
  official authoring styles and metadata, compiled-page metadata, and all
  **85 internal paclet links**. All **180 displayed input/initialization cells**
  parse in both source and compiled notebooks.
- The tutorial follows one sequential session: **one package-loading cell,
  26 setup cells and 35 mathematical result cells**. All 62 actual notebook
  inputs execute once in document order in a fresh kernel. Definitions persist
  across cells, with 55 reads of shared variables; no chapter reloads the
  package or restarts the kernel. Mathematical predicates are unchanged, and
  tests still check preserved package options and no WSTP links. Reverse-order
  and global-isolation assertions were removed because they contradict this
  intended teaching flow. The authoring session passes 421 checks; the
  compiled session passes 423, including shared Input/Output contexts. The
  verifier handles compiled multi-statement cells in their displayed order.
  The test metadata contains only IDs and predicates.
- Installing the new archive in an isolated repository succeeds. Official
  documentation search retrieves the reference for CanonicalPerm, the guide,
  and the tutorial at the correct paclet URIs. The archive contains compiled
  pages and all three indexes.
- The authoring notebooks retain official DocumentationTools styles and
  visible attributions. Tutorial setup and result cells now share session data. The complete historical tutorial is retained in
  `SourceNotebooks` alongside its original outputs and large stress examples.

## Native and Wolfram integration

- Both native canonicalizers build and load through LibraryLink. All five
  native suites pass: total symmetries, acceleration, canonicalizers, notebook
  regression problems and the LibraryLink interface.
- The independent double-coset oracle passes **2,425 checks on 432 signed
  inputs**. It checks coset membership, zero detection, idempotence and symmetry
  invariance for both canonicalizers, including free and repeated labels,
  multiple dummy pools and all three metric modes.
- **66 kernel checks pass**, covering signed notation, group utilities, backend
  selection, invalid inputs, missing libraries, symbolic fallback, transactional
  loading, unloading/reloading, option forwarding and standalone cycle display.
- xTensor 1.3.0 compatibility passes **29 checks** across all four methods,
  including symmetric and antisymmetric identities, odd rings with 3, 15 and
  125 factors, nonzero even/disconnected contractions, list threading and
  default derivative expansion. TensorReduce tests forbid calls to either
  native canonicalizer and create no WSTP links.
- Passive CMake installation succeeds for the complete compiled paclet tree,
  archive, native libraries, headers and CMake package exports. It does not
  register anything in the user's normal paclet repository.
- The archive includes original and native source, licenses, notices, CMake
  files, tests and VS Code configuration through explicit Asset extensions.
  Build directories, compiler databases and editor caches are not packaged.

The native and Wolfram canonicalization algorithms are unchanged from 2.0.3.
This release changes the tutorial workflow and its verification. The
LibraryLink adapter's negative-identity check continues to handle the inherited
Butler–Portugal zero-detection edge case. Vendored C++ files retain their
original checksums.

## TensorReduce correction and measurements

`Method -> "WolframLanguage"` has always selected the original interpreted
xPerm permutation algorithm in this paclet. It does not call `TensorReduce`.
Version 2.0.3 adds a separate `Method -> "TensorReduce"`, using the upstream
symbolic contraction adapter unchanged apart from attribution/context comments.
The dispatch happens before native loading or Schreier-Sims preprocessing.
Existing method meanings and the default backend remain unchanged.

The new standalone suite passes **552 checks on 188 signed inputs**, using
independent finite double-coset enumeration for zero detection, equivalence,
idempotence and symmetry invariance. It covers free and repeated indices,
multiple dummy pools, all three metric modes, signed generators and shorthands,
invalid inputs and conflicting options. Native execution, interpreted
canonicalization and Schreier-Sims are replaced by traps throughout the suite.
It also verifies calls reach System`TensorReduce`, validates failure output,
and checks that aborts propagate without fallback.

For the reported antisymmetric rank-two tensor ring, an isolated cold run of
`WolframLanguage` took **2.36 s at 15 factors**, and a 125-factor run reached the
**15 s time limit**. The following 125-factor wall times are medians of three
runs after one warmup in separate fresh kernels; package loading and tensor
declarations are excluded. Every successful result was zero.

| TensorReduce route | Preconstructed ring | Including `FProduct[125]` |
| --- | ---: | ---: |
| Upstream adapter called directly through xTensor | 1.10 s | 0.90 s |
| New paclet `Method -> "TensorReduce"` | 1.08 s | 0.94 s |

These measurements show comparable performance for the same algorithm, not
an acceleration of the old interpreted algorithm. The optional CTest xTensor
suite includes the 125-factor case with a generous 30-second/512-MiB bound, plus
nonzero even rings checked for equivalence against Niehoff. For incompatible
derivatives, use the CanonicalPerm method default and retain xTensor's own
ToCanonical derivative-method default, as documented in the README.

## Provenance

The **197 initialization cells** in the supplied `xPerm.nb` yield **593 held
expressions**, exactly matching its companion package. The comparison does not
evaluate those cells. Original notebooks remain byte-for-byte copies, with
SHA-256 manifests for the supplied sources and selected upstream native files.
Authorship and license notices remain intact, including the attributed xCore
and xTensor helpers.

## Reproduce

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DXPERM_TEST_XTENSOR=ON
cmake --build build --parallel
ctest --test-dir build --output-on-failure
```

This full configuration runs **13 tests**. Archive installation uses an isolated
repository below the build directory. The optional xTensor test skips if the
external package is absent.

The VS Code `dev` preset builds the Debug library and staged input without
running the documentation compiler. Its **11 tests** validate the source
notebooks and execute the sequential tutorial session. Clangd continues to use
CMake's explicit C++17 compilation database. The previously checked GDB
configuration is unchanged.

```sh
cmake --preset dev
cmake --build --preset dev --parallel
ctest --preset dev
```

## Limits

The binary was tested on this Linux x86-64 host. Windows, macOS, ARM targets,
other compiler runtimes and older Wolfram versions were not tested. The
algebraic checks cover the stated cases, not arbitrary large groups. Timings
are specific to this host and workload; no universal speedup is implied.
TensorReduce can choose a different signed representative from the other
methods, so canonical-form comparisons should use a consistent method.
