(* Standalone package regression tests; no installed xAct dependency.
     WolframKernel -noinit -noprompt -script tests/kernel.wl STAGED_PACLET *)

args =
	If[MemberQ[$CommandLine, "-script"],
		Drop[$CommandLine, First[FirstPosition[$CommandLine, "-script"]]]
		,
		$ScriptCommandLine
	];

If[Length[args] =!= 2,
	Print["Expected staged paclet directory."];
	Quit[2]
];

packageRoot = ExpandFileName[Last[args]];

linksBefore = Links[];

Get[FileNameJoin[{packageRoot, "Kernel", "init.m"}]];

checks = 0; failures = 0;

assert[value_, label_] :=
	(
		checks++;
		If[!TrueQ[value],
			failures++;
			Print["FAIL: ", label, " (", value, ")"]
		]
	);

assert[!MemberQ[$Packages, "xAct`xCore`"], "standalone load does not require xCore"
	];

assert[Links[] === linksBefore, "package creates no WSTP link"];

assert[xAct`xPerm`xPermLibraryLoadedQ[], "bundled library loaded"];

assert[xAct`xPerm`$xpermLink === None && xAct`xPerm`$xpermExecutable 
	=== None, "deprecated transport state is None"];

canonical[method_, p_, degree_, group_, frees_, sets_] :=
	xAct`xPerm`CanonicalPerm[p, degree, group, frees, sets, Method -> method
		];

img[p_, n_] :=
	If[p === 0,
		0
		,
		xAct`xPerm`TranslatePerm[p, {xAct`xPerm`Images, n}]
	];

swap = xAct`xPerm`Cycles[{1, 2}];

group = xAct`xPerm`GenSet[swap];

(* External clients call these private conversions directly, before translation to Images. *)

Do[
	With[{signed = pair[[1]], encoded = pair[[2]]},
		assert[xAct`xPerm`Private`FromSign[signed, 3] === encoded,
			"FromSign / " <> ToString[signed, InputForm]];
		assert[xAct`xPerm`Private`ToSign[encoded, 3] === signed,
			"ToSign / " <> ToString[encoded, InputForm]]
	],
	{pair, {
		{xAct`xPerm`Perm[{3, 1, 2}], xAct`xPerm`Perm[{3, 1, 2, 4, 5}]},
		{-xAct`xPerm`Perm[{3, 1, 2}], xAct`xPerm`Perm[{3, 1, 2, 5, 4}]},
		{xAct`xPerm`Images[{2, 3, 1}], xAct`xPerm`Images[{2, 3, 1, 4, 5}]},
		{-xAct`xPerm`Images[{2, 3, 1}], xAct`xPerm`Images[{2, 3, 1, 5, 4}]},
		{xAct`xPerm`Rules[], xAct`xPerm`Rules[]},
		{-xAct`xPerm`Rules[3 -> 1, 1 -> 3], xAct`xPerm`Rules[3 -> 1, 1 -> 3, 4 -> 5, 5 -> 4]},
		{swap, swap},
		{-swap, xAct`xPerm`Cycles[{1, 2}, {4, 5}]},
		{xAct`xPerm`GenSet[swap, -xAct`xPerm`Cycles[]],
			xAct`xPerm`GenSet[swap, xAct`xPerm`Cycles[{4, 5}]]},
		{xAct`xPerm`StrongGenSet[{1}, group], xAct`xPerm`StrongGenSet[{1}, group]},
		{xAct`xPerm`StrongGenSet[{1}, xAct`xPerm`GenSet[-swap]],
			xAct`xPerm`StrongGenSet[{1, 4}, xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2}, {4, 5}]]]}
	}}
];

assert[xAct`xPerm`Private`ToSign[xAct`xPerm`StrongGenSet[{5, 1, 4, 6}, group], 3] ===
	xAct`xPerm`StrongGenSet[{1, 6}, group], "ToSign removes only the two sign points"];

assert[xAct`xPerm`Private`ToSign[xAct`xPerm`Cycles[{5, 4}, {1, 2}], 3] === -swap,
	"ToSign recognizes the sign cycle in either order"];

(* Native results must have the requested degree before the sign is decoded. *)

Internal`InheritedBlock[{xAct`xPerm`Private`NativeCall},
	xAct`xPerm`Private`NativeCall["LL_canonical_perm", ___] := {1, 2, 3};
	xAct`xPerm`Private`NativeCall["LL_schreier_sims", ___] := {3, 0, 1, 1, 2, 3};
	assert[xAct`xPerm`Private`MLCanonicalPerm[Range[4], 4, 0] === $Failed,
		"MLCanonicalPerm rejects a short image list"];
	assert[Quiet[xAct`xPerm`SchreierSims[{}, group, 2, xAct`xPerm`MathLink -> True],
		xAct`xPerm`LoadxPermLibrary::format] === $Failed,
		"SchreierSims rejects a generator set with the wrong degree"]
];

Do[
	assert[img[canonical[method, swap, 2, group, {1, 2}, {}], 2] === xAct`xPerm`Images[
		{1, 2}], "symmetric free / " <> method];
	assert[img[canonical[method, swap, 2, xAct`xPerm`GenSet[-swap], {1, 
		2}, {}], 2] === -xAct`xPerm`Images[{1, 2}], "antisymmetric free / " <>
		 method];
	assert[canonical[method, xAct`xPerm`Cycles[], 2, xAct`xPerm`GenSet[-
		swap], {}, {xAct`xPerm`DummySet[M, {{1, 2}}, 1]}] === 0, "symmetric contraction vanishes / "
		 <> method];
	assert[canonical[method, xAct`xPerm`Cycles[], 2, group, {}, {xAct`xPerm`DummySet[
		M, {{1, 2}}, -1]}] === 0, "antisymmetric metric vanishes / " <> method
		];
	assert[img[canonical[method, xAct`xPerm`ID, 0, xAct`xPerm`GenSet[], 
		{}, {}], 0] === xAct`xPerm`Images[{}], "degree-zero identity / " <> method
		]
	,
	{method, {"ButlerPortugal", "Niehoff", "WolframLanguage"}}
];

Do[
	assert[canonical[method, xAct`xPerm`ID, 2, xAct`xPerm`GenSet[-xAct`xPerm`ID
		], {1, 2}, {}] === 0, "negative identity generator / " <> method];
	assert[canonical[method, xAct`xPerm`ID, 3, xAct`xPerm`GenSet[-xAct`xPerm`Cycles[
		{1, 2, 3}]], {1, 2, 3}, {}] === 0, "negative identity inferred from odd cycle / "
		 <> method];
	assert[canonical[method, xAct`xPerm`ID, 2, xAct`xPerm`StrongGenSet[{
		}, xAct`xPerm`GenSet[-xAct`xPerm`ID]], {1, 2}, {}] === 0, "negative identity in supplied SGS / "
		 <> method];
	assert[canonical[method, xAct`xPerm`ID, 2, xAct`xPerm`GenSet[swap, -
		swap], {1, 2}, {}] === 0, "contradictory signed generators / " <> method
		];
	Do[assert[img[canonical[method, xAct`xPerm`TranslatePerm[-swap, notation
		], 2, group, {1, 2}, {}], 2] === -xAct`xPerm`Images[{1, 2}], "signed notation / "
		 <> method <> " / " <> ToString[notation]], {notation, {xAct`xPerm`Cycles,
		 xAct`xPerm`Rules, {xAct`xPerm`Perm, 2}, {xAct`xPerm`Images, 2}}}]
	,
	{method, {"ButlerPortugal", "Niehoff"}}
];

assert[canonical["xPerm", swap, 2, group, {1, 2}, {}] === canonical["ButlerPortugal",
	 swap, 2, group, {1, 2}, {}], "legacy xPerm method alias"];

assert[img[xAct`xPerm`CanonicalPerm[swap, 2, group, {1, 2}, {}, xAct`xPerm`MathLink
	 -> True], 2] === xAct`xPerm`Images[{1, 2}], "legacy MathLink True uses LL"
	];

(* The global default is resolved at call time, without changing option defaults. *)

assert[xAct`xPerm`$CanonicalizationMethod === Automatic, "initial global method is Automatic"
	];

assert[!MemberQ[Attributes[xAct`xPerm`$CanonicalizationMethod], Protected
	], "global method is assignable"];

assert[!MemberQ[Names["xAct`xPerm`Private`*"], "xAct`xPerm`Private`$CanonicalizationMethod"
	], "global is public only"];

defaultOptionsBefore = Options[xAct`xPerm`CanonicalPerm];

defaultProbe[opts___] :=
	xAct`xPerm`CanonicalPerm[xAct`xPerm`Images[{2, 1}], 2, xAct`xPerm`StrongGenSet[
		{1}, xAct`xPerm`GenSet[xAct`xPerm`Images[{2, 1}]]], {1, 2}, {}, opts];

(* Observe dispatch independently of the answer: the engines may return the same permutation. *)

Internal`InheritedBlock[
	{xAct`xPerm`Private`NativeCall, xAct`xPerm`Private`MathCanonicalPerm,
		 xAct`xPerm`Private`TensorReduceCanonicalPerm}
	,
	Clear[xAct`xPerm`Private`NativeCall, xAct`xPerm`Private`MathCanonicalPerm,
		 xAct`xPerm`Private`TensorReduceCanonicalPerm];
	xAct`xPerm`Private`NativeCall[name_String, ___] :=
		(
			AppendTo[defaultRoutes, name];
			{1, 2, 3, 4}
		);
	xAct`xPerm`Private`MathCanonicalPerm[___] :=
		(
			AppendTo[defaultRoutes, "WolframLanguage"];
			xAct`xPerm`Images[{1, 2}]
		);
	xAct`xPerm`Private`TensorReduceCanonicalPerm[___] :=
		(
			AppendTo[defaultRoutes, "TensorReduce"];
			xAct`xPerm`Images[{1, 2}]
		);
	Do[
		Block[{xAct`xPerm`$CanonicalizationMethod = pair[[1]]},
			defaultRoutes = {};
			defaultProbe[];
			assert[defaultRoutes === {pair[[2]]}, "global dispatch / " <> ToString[
				pair[[1]]]];
			defaultRoutes = {};
			defaultProbe[Method -> Automatic];
			assert[defaultRoutes === {pair[[2]]}, "explicit Automatic consults global / "
				 <> ToString[pair[[1]]]]
		]
		,
		{pair, {{Automatic, "LL_canonical_perm"}, {"ButlerPortugal", "LL_canonical_perm"
			}, {"xPerm", "LL_canonical_perm"}, {"Niehoff", "LL_niehoff_canonical_perm"
			}, {"TensorReduce", "TensorReduce"}, {"WolframLanguage", "WolframLanguage"
			}}}
	];
	Block[{xAct`xPerm`$CanonicalizationMethod = "invalid"},
		defaultRoutes = {};
		assert[Quiet[defaultProbe[], xAct`xPerm`CanonicalPerm::method] === 
			$Failed && defaultRoutes === {}, "invalid global fails before dispatch"
			];
		defaultProbe[Method -> "Niehoff"];
		assert[defaultRoutes === {"LL_niehoff_canonical_perm"}, "explicit method ignores invalid global"
			]
	];
	Block[{xAct`xPerm`$CanonicalizationMethod = "Niehoff"},
		SetOptions[xAct`xPerm`CanonicalPerm, Method -> "TensorReduce"];
		defaultRoutes = {};
		defaultProbe[];
		assert[defaultRoutes === {"TensorReduce"}, "named SetOptions default overrides global"
			];
		defaultRoutes = {};
		defaultProbe[Method -> Automatic];
		assert[defaultRoutes === {"LL_niehoff_canonical_perm"}, "explicit Automatic overrides named option default"
			];
		SetOptions[xAct`xPerm`CanonicalPerm, defaultOptionsBefore];
		defaultRoutes = {};
		assert[Quiet[defaultProbe[xAct`xPerm`MathLink -> False], xAct`xPerm`CanonicalPerm
			::conflict] === $Failed && defaultRoutes === {}, "global native method honors transport conflict"
			]
	];
	Block[{xAct`xPerm`$CanonicalizationMethod = "TensorReduce"},
		defaultRoutes = {};
		defaultProbe[xAct`xPerm`MathLink -> False];
		assert[defaultRoutes === {"TensorReduce"}, "global TensorReduce accepts MathLink False"
			];
		defaultRoutes = {};
		assert[Quiet[defaultProbe[xAct`xPerm`MathLink -> True], xAct`xPerm`CanonicalPerm
			::conflict] === $Failed && defaultRoutes === {}, "global TensorReduce rejects forced native"
			]
	];
	Block[{xAct`xPerm`$CanonicalizationMethod = Automatic},
		defaultRoutes = {};
		defaultProbe[xAct`xPerm`MathLink -> False];
		assert[defaultRoutes === {"WolframLanguage"}, "Automatic global preserves MathLink False"
			]
	]
];

assert[xAct`xPerm`$CanonicalizationMethod === Automatic, "Block restores global method"
	];

assert[Options[xAct`xPerm`CanonicalPerm] === defaultOptionsBefore, "global method does not rewrite options"
	];

Do[
	Block[{xAct`xPerm`$CanonicalizationMethod = backend},
		assert[defaultProbe[] === defaultProbe[Method -> backend], "real backend matches global / "
			 <> backend]
	]
	,
	{backend, {"ButlerPortugal", "Niehoff", "WolframLanguage", "TensorReduce"
		}}
];

(* Compare native group routines against the original Wolfram algorithms. *)

gs = xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2, 3, 4}], xAct`xPerm`Cycles[
	{1, 2}]];

sgs = xAct`xPerm`SchreierSims[{}, gs, 4, xAct`xPerm`MathLink -> True];

wlsgs = xAct`xPerm`SchreierSims[{}, gs, 4, xAct`xPerm`MathLink -> False
	];

assert[xAct`xPerm`OrderOfGroup[sgs] === 24 && xAct`xPerm`OrderOfGroup[
	wlsgs] === 24, "Schreier-Sims group order"];

assert[AllTrue[List @@ gs, xAct`xPerm`PermMemberQ[#, sgs]&], "Schreier-Sims contains input generators"
	];

assert[Sort[xAct`xPerm`Orbit[2, gs, xAct`xPerm`MathLink -> True]] ===
	 Sort[xAct`xPerm`Orbit[2, gs, xAct`xPerm`MathLink -> False]], "orbit parity"
	];

setsgs = xAct`xPerm`SetStabilizer[{1, 2}, sgs, xAct`xPerm`MathLink ->
	 True];

wlsetsgs = xAct`xPerm`SetStabilizer[{1, 2}, wlsgs, xAct`xPerm`MathLink
	 -> False];

assert[xAct`xPerm`OrderOfGroup[setsgs] === 4 && xAct`xPerm`OrderOfGroup[
	wlsetsgs] === 4, "setwise stabilizer order"];

assert[AllTrue[List @@ setsgs[[2]], Sort[xAct`xPerm`OnPoints[{1, 2}, 
	#]] === {1, 2}&], "setwise stabilizer preserves set"];

assert[xAct`xPerm`SchreierSims[{}, xAct`xPerm`GenSet[], 0, xAct`xPerm`MathLink
	 -> True] === xAct`xPerm`StrongGenSet[{}, xAct`xPerm`GenSet[]], "trivial Schreier-Sims"
	];

(* CanonicalPerm-specific options must not leak into SchreierSims. *)

assert[Check[xAct`xPerm`CanonicalPerm[swap, 2, group, {1, 2}, {}, Method
	 -> "WolframLanguage", xAct`xPerm`OrderedBase -> True], $Failed] === 
	xAct`xPerm`Cycles[], "explicit OrderedBase does not emit messages in WolframLanguage backend"
	];

(* Rendering must work without xTensor and preserve the interpreted value. *)

Do[
	With[{expected = permutation},
		boxes = Check[ToBoxes[permutation, StandardForm], $Failed];
		assert[MatchQ[boxes, _InterpretationBox] && ToExpression[boxes, StandardForm,
			 HoldComplete] === HoldComplete[expected], "standalone signed Cycles display round-trip"
			]
	]
	,
	{permutation, {xAct`xPerm`Cycles[], xAct`xPerm`Cycles[{1, 2, 3}, {4,
		 5}], -xAct`xPerm`Cycles[{1, 2}], 3 xAct`xPerm`Cycles[{1, 2}]}}
];

(* Invalid explicit requests fail without silently invoking another algorithm. *)

assert[Quiet[canonical["wrong", swap, 2, group, {1, 2}, {}]] === $Failed,
	 "unknown method fails"];

assert[Quiet[xAct`xPerm`CanonicalPerm[swap, 2, group, {1, 2}, {}, Method
	 -> "Niehoff", xAct`xPerm`MathLink -> False]] === $Failed, "conflicting method/transport fails"
	];

assert[Quiet[canonical["Niehoff", swap, 2, group, {1}, {}]] === $Failed,
	 "incomplete label partition fails"];

assert[Quiet[canonical["ButlerPortugal", swap, 2, group, {}, {xAct`xPerm`RepeatedSet[
	{1, 1}]}]] === $Failed, "duplicate labels fail"];

assert[Quiet[canonical["ButlerPortugal", swap, 1, group, {1}, {}]] ===
	 $Failed, "truncated permutation fails"];

assert[Quiet[xAct`xPerm`Private`NativeCall["LL_canonical_perm", {2, 1,
	 3, 4}, 4, 0, {}, {}, {}, {2}, {1, 2}, {}, {}, {}]] === $Failed, "native validation failure propagates"
	];

(* Explicit WL selection stays in WL even when recursive operations have native defaults. *)

xAct`xPerm`UnloadxPermLibrary[];

canonical["WolframLanguage", xAct`xPerm`Cycles[{1, 2, 3, 4}], 4, gs, 
	Range[4], {}];

assert[!xAct`xPerm`xPermLibraryLoadedQ[], "WolframLanguage canonicalizer never reloads native library"
	];

xAct`xPerm`SchreierSims[{}, gs, 4, xAct`xPerm`MathLink -> False];

assert[!xAct`xPerm`xPermLibraryLoadedQ[], "Wolfram Schreier-Sims never reloads native library"
	];

Block[{xAct`xPerm`Private`$packageDirectory = FileNameJoin[{packageRoot,
	 "absent", "Kernel"}]},
	assert[Quiet[canonical["ButlerPortugal", swap, 2, group, {1, 2}, {}]
		] === $Failed, "forced native method fails without library"];
	assert[Quiet[xAct`xPerm`CanonicalPerm[swap, 2, group, {1, 2}, {}, xAct`xPerm`MathLink
		 -> True]] === $Failed, "legacy forced native fails without library"]
		;
	assert[img[xAct`xPerm`CanonicalPerm[swap, 2, group, {1, 2}, {}], 2] 
		=== xAct`xPerm`Images[{1, 2}], "Automatic falls back when library absent"
		];
	assert[!xAct`xPerm`xPermLibraryLoadedQ[], "fallback does not claim library loaded"
		];
	Block[{xAct`xPerm`$CanonicalizationMethod = "Niehoff"},
		assert[Quiet[defaultProbe[]] === $Failed, "global native selection requires library"
			]
	]
];

assert[xAct`xPerm`LoadxPermLibrary[] === True, "library reloads after unload"
	];

oldPath = xAct`xPerm`$xpermLibrary;

assert[Quiet[xAct`xPerm`LoadxPermLibrary[FileNameJoin[{packageRoot, "missing-library.so"
	}]]] === $Failed && xAct`xPerm`xPermLibraryLoadedQ[] && xAct`xPerm`$xpermLibrary
	 === oldPath, "failed library replacement is transactional"];

assert[canonical["Niehoff", swap, 2, group, {1, 2}, {}] === xAct`xPerm`Images[
	{1, 2}], "working library survives failed replacement"];

xAct`xPerm`$CanonicalizationMethod = "Niehoff";

Get[FileNameJoin[{packageRoot, "Kernel", "init.m"}]];

assert[xAct`xPerm`xPermLibraryLoadedQ[], "source reload restores library"
	];

assert[xAct`xPerm`$CanonicalizationMethod === Automatic, "source reload resets global default"
	];

assert[canonical["Niehoff", swap, 2, group, {1, 2}, {}] === xAct`xPerm`Images[
	{1, 2}], "source reload remains callable"];

assert[Links[] === linksBefore, "tests created no WSTP links"];

Print["Kernel regression: ", checks, " checks, ", failures, " failures."
	];

Quit[
	If[failures === 0,
		0
		,
		1
	]
];
