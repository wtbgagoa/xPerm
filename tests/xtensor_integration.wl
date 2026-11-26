(* Optional compatibility check against an existing xAct xTensor installation.
     No user packages are installed or modified. A missing xTensor returns 77. *)

args =
	If[MemberQ[$CommandLine, "-script"],
		Drop[$CommandLine, First[FirstPosition[$CommandLine, "-script"]]]
		,
		$ScriptCommandLine
	];

If[Length[args] != 2,
	Quit[2]
];

stage = ExpandFileName[Last[args]];

If[!StringQ[Quiet[FindFile["xAct`xTensor`"]]],
	Print["SKIP: xTensor is not installed."];
	Quit[77]
];

PacletDirectoryLoad[stage];

Needs["xAct`xPerm`"];

checks = 0;

assert[value_, label_] :=
	(
		checks++;
		If[!TrueQ[value],
			Print["FAIL: ", label];
			Quit[1]
		]
	);

assert[ExpandFileName[FindFile["xAct`xPerm`"]] === FileNameJoin[{stage,
	 "Kernel", "init.m"}], "paclet context resolves to the staged replacement"
	];

assert[xAct`xPerm`LoadxPermLibrary[] === True, "LibraryLink backend loads"
	];

linksBefore = Links[];

Needs["xAct`xTensor`"];

assert[xAct`xPerm`$Version[[1]] === "2.0.4", "xTensor keeps the replacement loaded"
	];

xAct`xTensor`DefManifold[M, 4, {a, b, c, d, e, f}];

xAct`xTensor`DefTensor[S[-a, -b], M, Symmetric[{-a, -b}]];

xAct`xTensor`DefTensor[A[a, b], M, Antisymmetric[{a, b}]];

canonicalOptionsBefore = Options[xAct`xPerm`CanonicalPerm];

canonicalGlobalBefore = xAct`xPerm`$CanonicalizationMethod;

Do[
	xAct`xPerm`$CanonicalizationMethod = method;
	assert[xAct`xTensor`ToCanonical[S[-b, -a] - S[-a, -b]] === 0, method
		 <> " symmetric identity"];
	assert[xAct`xTensor`ToCanonical[A[b, a] + A[a, b]] === 0, method <> 
		" antisymmetric identity"];
	assert[xAct`xTensor`ToCanonical[S[-a, -b] A[a, b]] === 0, method <> 
		" vanishing contraction"]
	,
	{method, {"ButlerPortugal", "Niehoff", "WolframLanguage", "TensorReduce"
		}}
];

SetOptions[xAct`xPerm`CanonicalPerm, canonicalOptionsBefore];

xAct`xPerm`$CanonicalizationMethod = canonicalGlobalBefore;

(* xTensor forwards a per-call Method for algebraic expressions. Its existing
     Method also selects how incompatible derivatives are expanded; use the
     CanonicalPerm default for those expressions, preserving that interface. *)

xAct`xTensor`$DefInfoQ = False;

xAct`xTensor`DefMetric[1, ringMetric[-a, -b], ringCD];

xAct`xTensor`DefTensor[ringF[-a, -b], M, Antisymmetric[{-a, -b}]];

xAct`xTensor`DefTensor[ringV[-a], M];

FProduct[n_Integer] :=
	Module[{indices, counter},
		indices = xAct`xTensor`GetIndicesOfVBundle[TangentM, n];
		counter = Flatten[Transpose[{indices, -indices}]];
		Times @@ Apply[ringF, Partition[RotateLeft[counter], 2], {1}]
	];

SetAttributes[bounded, HoldAll];

bounded[expression_] :=
	MemoryConstrained[TimeConstrained[expression, 30, "time-limit"], 512
		 * 1024^2, "memory-limit"];

nativeCanonicalCalls = 0;

Internal`InheritedBlock[
	{xAct`xPerm`Private`NativeCall}
	,
	xAct`xPerm`Private`NativeCall["LL_canonical_perm", ___] :=
		(
			nativeCanonicalCalls++;
			$Failed
		);
	xAct`xPerm`Private`NativeCall["LL_niehoff_canonical_perm", ___] :=
		(
			nativeCanonicalCalls++;
			$Failed
		);
	Do[
		ring = FProduct[factorCount];
		timing = AbsoluteTiming[bounded[xAct`xTensor`ToCanonical[ring, Method
			 -> "TensorReduce"]]];
		assert[Last[timing] === 0, ToString[factorCount] <> "-factor antisymmetric ring vanishes within 30s/512MiB"
			];
		Print[<|"Factors" -> factorCount, "Method" -> "TensorReduce", "Seconds"
			 -> First[timing], "Zero" -> True|>]
		,
		{factorCount, {3, 15, 125}}
	];
	oddRing = FProduct[3];
	assert[xAct`xTensor`ToCanonical[{oddRing, 2 oddRing}, Method -> "TensorReduce"
		] === {0, 0}, "list threading preserves explicit TensorReduce selection"
		];
	evenInputs = {FProduct[4], FProduct[10], FProduct[4] * xAct`xTensor`ReplaceDummies[
		FProduct[6]]};
	evenResults = bounded[xAct`xTensor`ToCanonical[#, Method -> "TensorReduce"
		]]& /@ evenInputs;
	assert[AllTrue[evenResults, # =!= 0 && FreeQ[#, $Failed | $Aborted |
		 "time-limit" | "memory-limit"]&], "even and disconnected contractions remain nonzero within resource limits"
		];
	xAct`xPerm`$CanonicalizationMethod = "TensorReduce";
	assert[xAct`xTensor`ToCanonical[oddRing] === 0, "global TensorReduce default is honored by xTensor"
		];
	derivative = ringV[-a] xAct`xTensor`PD[b][ringV[a]];
	derivativeReduced = Quiet[bounded[Catch[xAct`xTensor`ToCanonical[derivative
		]]], xAct`xTensor`ToCanonical::cmods];
	assert[derivativeReduced =!= 0 && FreeQ[derivativeReduced, $Failed |
		 $Aborted | Null | "time-limit" | "memory-limit"], "default derivative expansion works with global TensorReduce"
		];
	SetOptions[xAct`xPerm`CanonicalPerm, canonicalOptionsBefore];
	xAct`xPerm`$CanonicalizationMethod = canonicalGlobalBefore;
];

assert[nativeCanonicalCalls === 0, "TensorReduce xTensor calls never use native canonicalizers"
	];

Do[assert[xAct`xTensor`ToCanonical[evenResults[[i]] - evenInputs[[i]],
	 Method -> "Niehoff"] === 0, "nonzero even/disconnected result preserves signed tensor equivalence"
	], {i, Length[evenInputs]}];

SetOptions[xAct`xPerm`CanonicalPerm, Method -> "ButlerPortugal"];

derivativeReference = Quiet[bounded[Catch[xAct`xTensor`ToCanonical[derivative
	]]], xAct`xTensor`ToCanonical::cmods];

assert[Quiet[xAct`xTensor`ToCanonical[derivativeReduced - derivativeReference,
	 xAct`xTensor`UseMetricOnVBundle -> None], xAct`xTensor`ToCanonical::cmods
	] === 0, "TensorReduce and native methods agree after default derivative expansion"
	];

SetOptions[xAct`xPerm`CanonicalPerm, canonicalOptionsBefore];

xAct`xPerm`$CanonicalizationMethod = canonicalGlobalBefore;

assert[Options[xAct`xPerm`CanonicalPerm] === canonicalOptionsBefore, 
	"canonicalizer options restored"];

assert[Links[] === linksBefore, "canonicalization does not open a WSTP connection"
	];

Print["xTensor integration: ", checks, " checks passed for ButlerPortugal, Niehoff, WolframLanguage, and TensorReduce."
	];

Quit[0];
