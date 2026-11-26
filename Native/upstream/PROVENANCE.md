# Native source provenance

The `src`, `include`, `tests` and `docs` directories, `README.md` and `LICENSE`
were copied without content changes from
<https://github.com/wtbgagoa/xpermLibraryLink>, commit
`581155bed4a738f7108e55e00ac25c2be431f70e` (2026-10-29).
`SHA256SUMS` records these files. `UPSTREAM_FILES.txt` records the selected
upstream paths. Precompiled binaries and Wolfram SDK headers are not included.

The upstream repository supplies the GNU General Public License version 3 in
`LICENSE`; all existing source notices are retained. Original xPerm code is
credited to Jose M. Martin-Garcia. The source header also credits Kasper Peeters
for fixes, Alfonso for the 2023 LibraryLink/C++ conversion, and the 2026 C++
changes to ChatGPT 5.6 Sol under prompting by Thomas Bäckdahl. The repository
history additionally records Alfonso García-Parrado, Thomas Bäckdahl and
Leo C. Stein. The Niehoff algorithm is attributed in the upstream documentation
and references. This provenance note makes no additional claim of authorship.

This paclet's surrounding CMake integration is separate from the unchanged
native algorithm sources. A licensed Wolfram installation must supply the
LibraryLink headers at build time. No WSTP library, generated WSTP wrapper,
external xperm executable, or runtime process connection is used.
