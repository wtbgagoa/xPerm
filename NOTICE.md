# Authorship, provenance and licensing

The original Wolfram Language xPerm package and accompanying documentation
are by **Jose M. Martin-Garcia**. The supplied package source carries
“Copyright (C) 2003-2026 Jose M. Martin-Garcia” and is licensed under GNU GPL
version 2 or, at the recipient's option, any later version. Its original notices
remain in `Kernel/xPerm.wl` and the supplied notebooks under `SourceNotebooks`.
The tutorial is adapted from the supplied `xPermDoc.nb`; its original authorship
and historical content are retained.

The private argument-count diagnostic helper is adapted from xCore 0.6.10,
copyright (C) 2007-2026 Jose M. Martin-Garcia, GPL-2.0-or-later. Its attribution
is retained beside the helper in `Kernel/xPerm.wl`; xCore is not a runtime
dependency of this paclet.

The private permutation-display helper is adapted from xTensor's
interpretation-box helper, copyright Jose M. Martin-Garcia, GPL-2.0-or-later.
Its attribution is retained in `Kernel/xPerm.wl`; displaying cycle notation
does not require xTensor.

The native backend is from **xpermLibraryLink**,
<https://github.com/wtbgagoa/xpermLibraryLink>, pinned to commit
`581155bed4a738f7108e55e00ac25c2be431f70e`. This upstream repository supplies the
GNU GPL version 3 license. Its source is retained unchanged under
`Native/upstream`, including the original credits and copyright statements.
`Native/upstream/PROVENANCE.md` and `SHA256SUMS` identify its exact origin.

The Wolfram Language TensorReduce adapter in `Kernel/TensorReduce.wl` is also
from xpermLibraryLink at commit
`581155bed4a738f7108e55e00ac25c2be431f70e`, whose package credits copyright
(C) 2026 Thomas Bäckdahl and Alfonso García-Parrado under the GNU General Public
License. The repository supplies GPL version 3. The exact upstream file is
`Kernel/TensorReduce.wl`, with SHA-256
`072d41a54ccbc89b979946e55e61fa883413f1131a6ba4627b3af0e30eaf0bfc`.
The port changes only its attribution and loading-context comments; its
mathematical encoding and decoding algorithms are retained unchanged.

The native xPerm source credits Jose M. Martin-Garcia for the original code,
Kasper Peeters for corrections, Alfonso for the 2023 LibraryLink/C++ conversion,
and the 2026 C++ changes to ChatGPT 5.6 Sol under prompting by Thomas Bäckdahl.
Repository history also records Alfonso García-Parrado, Thomas Bäckdahl and
Leo C. Stein. These historical attributions are preserved, not reassigned.

The algorithms are associated with Gregory Butler, Rodolfo Portugal and
collaborators, and Benjamin E. Niehoff. Original scholarly references are
preserved in `Native/upstream/docs/references.md` and the xPerm tutorial.

The paclet integration, LibraryLink Wolfram adapter, documentation generation,
CMake packaging and integration tests were prepared as a modernization on
2026-11-04. This does not alter ownership of the underlying works. The combined
distribution is supplied under **GNU GPL version 3**; the full license is in
`LICENSE`. The original Wolfram sources retain their GPL-2.0-or-later notice.
No broader “or later” permission is asserted for the upstream native code.

Wolfram Language, Mathematica and LibraryLink are products of Wolfram Research.
The proprietary Wolfram SDK headers are not redistributed. A suitable Wolfram
installation must provide them to build the LibraryLink shared library.

The distribution includes corresponding source and build scripts. It is
provided without warranty, as described in the GNU General Public License.
