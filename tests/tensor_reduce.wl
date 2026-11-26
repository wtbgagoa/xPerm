(* TensorReduce regression tests. Independent finite signed double-coset
     enumeration adapted from xpermLibraryLink/tests/backend_methods.wl by the
     xpermLibraryLink contributors (GPL-3.0; Native/upstream/PROVENANCE.md).
     The oracle uses array composition, not a canonicalizer or TensorReduce.
     Run: WolframKernel -noinit -noprompt -script tests/tensor_reduce.wl STAGED_PACLET *)

args =
	If[MemberQ[$CommandLine, "-script"],
		Drop[$CommandLine, First[FirstPosition[$CommandLine, "-script"]]]
		,
		$ScriptCommandLine
	];

If[Length[args] != 2,
	Print["Expected staged paclet directory."];
	Quit[2]
];

Get[FileNameJoin[{Last[args], "Kernel", "init.m"}]];

failures = 0; checks = 0;

assert[value_, label_] :=
	(
		checks++;
		If[!TrueQ[value],
			failures++;
			Print["FAIL: ", label]
		]
	);

xAct`xPerm`UnloadxPermLibrary[];

linksBefore = Links[];

optionsBefore = Options[xAct`xPerm`CanonicalPerm];

(* Encode signs independently of the package's private LibraryLink marshaller. *)

signedImages[p_, n_] :=
	Module[{img = xAct`xPerm`TranslatePerm[p, {xAct`xPerm`Images, n}], sign
		},
		sign =
			If[Head[img] === Times,
				-1
				,
				1
			];
		Join[
			First[sign img]
			,
			n +
				If[sign === 1,
					{1, 2}
					,
					{2, 1}
				]
		]
	];

labelGenerators[n_, sets_] :=
	Module[{gens = {}, pairs, labels, metric},
		Do[
			Switch[Head[set],
				xAct`xPerm`DummySet,
					pairs = set[[2]];
					metric = set[[3]];
					If[metric =!= 0,
						gens = Join[gens, (metric xAct`xPerm`Cycles[#]&) /@ pairs]
					];
					Do[AppendTo[gens, xAct`xPerm`Cycles[{pairs[[j, 1]], pairs[[j + 1,
						 1]]}, {pairs[[j, 2]], pairs[[j + 1, 2]]}]], {j, Length[pairs] - 1}]
				,
				xAct`xPerm`RepeatedSet,
					labels = First[set];
					Do[AppendTo[gens, xAct`xPerm`Cycles[{labels[[j]], labels[[j + 1]]
						}]], {j, Length[labels] - 1}]
			]
			,
			{set, sets}
		];
		signedImages[#, n]& /@ gens
	];

doubleCoset[p_, n_, group_, sets_] :=
	With[{slots = signedImages[#, n]& /@ (List @@ group), labels = labelGenerators[
		n, sets]},
		FixedPoint[
			Function[orbit,
				Union[orbit, Flatten[Table[v[[g]], {v, orbit}, {g, slots}], 1], Flatten[
					Table[g[[v]], {v, orbit}, {g, labels}], 1]]
			]
			,
			{signedImages[p, n]}
		]
	];

canonical[method_, p_, n_, group_, free_, sets_] :=
	xAct`xPerm`CanonicalPerm[p, n, group, free, sets, Method -> method];

matchesCoset[result_, orbit_, n_] :=
	If[Length[DeleteDuplicates[Take[#, n]& /@ orbit]] < Length[orbit],
		result === 0
		,
		result =!= 0 && TrueQ[xAct`xPerm`PermQ[result]] && MemberQ[orbit, signedImages[
			result, n]]
	];

cases = {{2, xAct`xPerm`GenSet[], {1, 2}, {}}, {2, xAct`xPerm`GenSet[
	xAct`xPerm`Cycles[{1, 2}]], {1, 2}, {}}, {2, xAct`xPerm`GenSet[-xAct`xPerm`Cycles[
	{1, 2}]], {1, 2}, {}}, {3, xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2,
	 3}]], {1, 2, 3}, {}}, {4, xAct`xPerm`GenSet[-xAct`xPerm`Cycles[{1, 2
	}], -xAct`xPerm`Cycles[{3, 4}], xAct`xPerm`Cycles[{1, 3}, {2, 4}]], {
	1, 2, 3, 4}, {}}, {4, xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2}, {3,
	 4}]], {1}, {xAct`xPerm`RepeatedSet[{2, 3, 4}]}}, {6, xAct`xPerm`GenSet[
	-xAct`xPerm`Cycles[{1, 2}], -xAct`xPerm`Cycles[{3, 4}], xAct`xPerm`Cycles[
	{1, 3}, {2, 4}]], {1, 4}, {xAct`xPerm`DummySet[spaceA, {{2, 5}}, 1], 
	xAct`xPerm`DummySet[spaceB, {{3, 6}}, -1]}}, {6, xAct`xPerm`GenSet[xAct`xPerm`Cycles[
	{1, 2, 3}], -xAct`xPerm`Cycles[{4, 5}]], {}, {xAct`xPerm`RepeatedSet[
	{1, 3}], xAct`xPerm`DummySet[spaceA, {{2, 6}, {4, 5}}, 0]}}, {4, xAct`xPerm`GenSet[
	-xAct`xPerm`Cycles[{1, 3}, {2, 4}]], {}, {xAct`xPerm`DummySet[spaceA,
	 {{1, 2}}, 1], xAct`xPerm`DummySet[spaceB, {{3, 4}}, 1]}}, {6, xAct`xPerm`GenSet[
	xAct`xPerm`Cycles[{1, 2, 3}]], {}, {xAct`xPerm`DummySet[spaceA, {{6, 
	1}, {4, 2}}, 1], xAct`xPerm`DummySet[spaceB, {{3, 5}}, 1]}}};

Do[cases = Join[cases, {{2, xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2
	}]], {}, {xAct`xPerm`DummySet[a, {{1, 2}}, metric]}}, {2, xAct`xPerm`GenSet[
	-xAct`xPerm`Cycles[{1, 2}]], {}, {xAct`xPerm`DummySet[a, {{1, 2}}, metric
	]}}, {4, xAct`xPerm`GenSet[-xAct`xPerm`Cycles[{1, 2}], -xAct`xPerm`Cycles[
	{3, 4}]], {}, {xAct`xPerm`DummySet[a, {{1, 2}, {3, 4}}, metric]}}, {6,
	 xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2, 3}]], {2, 5}, {xAct`xPerm`DummySet[
	a, {{1, 4}, {3, 6}}, metric]}}}], {metric, {-1, 0, 1}}];

(* Every native/group fallback is made observable and forbidden in this suite.
     The TensorReduce adapter must consume the supplied generators directly. *)

unexpectedCalls = 0;

Internal`InheritedBlock[
	{xAct`xPerm`Private`NativeCall, xAct`xPerm`Private`NativeMode, xAct`xPerm`Private`MathCanonicalPerm,
		 xAct`xPerm`Private`DispatchSchreierSims}
	,
	Clear[xAct`xPerm`Private`NativeCall, xAct`xPerm`Private`NativeMode, 
		xAct`xPerm`Private`MathCanonicalPerm, xAct`xPerm`Private`DispatchSchreierSims
		];
	xAct`xPerm`Private`NativeCall[___] :=
		(
			unexpectedCalls++;
			$Failed
		);
	xAct`xPerm`Private`NativeMode[___] :=
		(
			unexpectedCalls++;
			$Failed
		);
	xAct`xPerm`Private`MathCanonicalPerm[___] :=
		(
			unexpectedCalls++;
			$Failed
		);
	xAct`xPerm`Private`DispatchSchreierSims[___] :=
		(
			unexpectedCalls++;
			$Failed
		);
	SeedRandom[20261105];
	count = 0;
	Do[
		{n, group, free, sets} = problem;
		permutations =
			If[n <= 3,
				Permutations[Range[n]]
				,
				DeleteDuplicates[Join[{Range[n], Reverse[Range[n]]}, Table[RandomSample[
					Range[n]], {4}]]]
			];
		Do[
			p = sign xAct`xPerm`Images[images];
			orbit = doubleCoset[p, n, group, sets];
			count++;
			result = TimeConstrained[canonical["TensorReduce", p, n, group, free,
				 sets], 15, $Aborted];
			label = ToString[{count, n, images, sign}, InputForm];
			assert[matchesCoset[result, orbit, n], label <> " belongs to signed double coset / detects zero"
				];
			If[result =!= 0 && TrueQ[xAct`xPerm`PermQ[result]],
				again = canonical["TensorReduce", result, n, group, free, sets];
				assert[xAct`xPerm`PermEqual[again, result], label <> " idempotence"
					];
				v = Last[orbit];
				equivalent =
					If[v[[-2]] == n + 1,
							1
							,
							-1
						] xAct`xPerm`Images[Take[v, n]];
				assert[xAct`xPerm`PermEqual[canonical["TensorReduce", equivalent,
					 n, group, free, sets], result], label <> " invariance under slot and label symmetries"
					]
			]
			,
			{images, permutations}
			,
			{sign, {1, -1}}
		]
		,
		{problem, cases}
	];
	probe[opts___] := xAct`xPerm`CanonicalPerm[xAct`xPerm`Cycles[{1, 2}],
		 2, xAct`xPerm`GenSet[-xAct`xPerm`Cycles[{1, 2}]], {1, 2}, {}, opts];
		
	expected = -xAct`xPerm`Images[{1, 2}];
	assert[probe[Method -> "TensorReduce"] === expected, "signed free-index representative"
		];
	assert[probe[Method -> "TensorReduce", xAct`xPerm`MathLink -> False]
		 === expected, "TensorReduce works with MathLink False"];
	assert[probe[Method -> "TensorReduce", xAct`xPerm`MathLink -> Automatic
		] === expected, "TensorReduce works with MathLink Automatic"];
	assert[Quiet[probe[Method -> "TensorReduce", xAct`xPerm`MathLink -> 
		True]] === $Failed, "forced native transport conflicts with TensorReduce"
		];
	assert[
		Quiet[
				Block[{$Assumptions = False},
					probe[Method -> "TensorReduce"]
				]
				,
				$Assumptions::fas
			] === expected
		,
		"ambient assumptions do not change formal tensor canonicalization"
	];
	assert[probe[Method -> "TensorReduce", xAct`xPerm`OrderedBase -> True
		] === probe[Method -> "TensorReduce", xAct`xPerm`OrderedBase -> False
		], "native base preference does not affect TensorReduce"];
	SetOptions[xAct`xPerm`CanonicalPerm, Method -> "TensorReduce"];
	assert[probe[] === expected, "CanonicalPerm default method selects TensorReduce"
		];
	SetOptions[xAct`xPerm`CanonicalPerm, optionsBefore];
	assert[canonical["TensorReduce", xAct`xPerm`Cycles[{1, 2}], 2, xAct`xPerm`StrongGenSet[
		{1}, xAct`xPerm`GenSet[-xAct`xPerm`Cycles[{1, 2}]]], {1, 2}, {}] === 
		expected, "strong generating set accepted"];
	assert[canonical["TensorReduce", xAct`xPerm`Cycles[{1, 2}], 2, Antisymmetric[
		{1, 2}], {1, 2}, {}] === expected, "antisymmetric shorthand accepted without SGS"
		];
	assert[canonical["TensorReduce", xAct`xPerm`Cycles[{1, 2}], 2, Symmetric[
		{1, 2}], {1, 2}, {}] === -expected, "symmetric shorthand accepted without SGS"
		];
	assert[canonical["TensorReduce", -xAct`xPerm`Cycles[], 0, xAct`xPerm`GenSet[
		], {}, {}] === -xAct`xPerm`Images[{}], "rank-zero scalar sign"];
	Do[assert[canonical["TensorReduce", xAct`xPerm`Cycles[], degree, xAct`xPerm`GenSet[
		-xAct`xPerm`Cycles[]], Range[degree], {}] === 0, "negative identity at rank "
		 <> ToString[degree]], {degree, {0, 1, 3}}];
	assert[canonical["TensorReduce", xAct`xPerm`Cycles[], 3, xAct`xPerm`GenSet[
		-xAct`xPerm`Cycles[{1, 2, 3}]], {1, 2, 3}, {}] === 0, "negative identity implied by an odd-order signed generator"
		];
	omitted = xAct`xPerm`Images[{2, 1, 4, 3}];
	omittedGroup = xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2}]];
	assert[Quiet[canonical["TensorReduce", omitted, 4, omittedGroup, {1},
		 {}]] === $Failed, "incomplete free/dummy/repeated label partition is rejected consistently"
		];
	Do[assert[Quiet[canonical["TensorReduce", xAct`xPerm`Cycles[], 4, xAct`xPerm`GenSet[
		], {}, invalid]] === $Failed, "invalid dummy metric, range or overlap rejected"
		], {invalid, {{xAct`xPerm`DummySet[a, {{1, 2}, {3, 4}}, 2]}, {xAct`xPerm`DummySet[
		a, {{1, 2}, {3, 5}}, 1]}, {xAct`xPerm`DummySet[a, {{1, 2}, {2, 3}}, 1
		]}}}];
	(* Deliberately break the built-in boundary. Neither failure nor unexpected
		
     output may trigger another canonicalizer; abort must remain observable. 
	*)
	systemCalls = 0;
	Internal`InheritedBlock[
		{System`TensorReduce}
		,
		Unprotect[System`TensorReduce];
		System`TensorReduce =
			Function[
				Null
				,
				(
					systemCalls++;
					$Failed
				)
				,
				HoldAll
			];
		assert[Quiet[probe[Method -> "TensorReduce"]] === $Failed, "System TensorReduce failure returns Failed without fallback"
			]
	];
	assert[systemCalls > 0, "adapter actually invokes System TensorReduce"
		];
	Internal`InheritedBlock[
		{System`TensorReduce}
		,
		Unprotect[System`TensorReduce];
		System`TensorReduce = Function[Null, "unexpected-result", HoldAll];
			
		assert[Quiet[probe[Method -> "TensorReduce"]] === $Failed, "unexpected System TensorReduce output is rejected"
			]
	];
	Internal`InheritedBlock[
		{System`TensorReduce}
		,
		Unprotect[System`TensorReduce];
		System`TensorReduce = Function[Null, Abort[], HoldAll];
		assert[CheckAbort[probe[Method -> "TensorReduce"], "caught-abort"] 
			=== "caught-abort", "System TensorReduce abort propagates"]
	];
	assert[probe[Method -> "TensorReduce"] === expected, "successful call after failure and abort"
		];
];

assert[unexpectedCalls === 0, "no native, Schreier-Sims, or interpreted canonicalizer fallback"
	];

assert[!xAct`xPerm`xPermLibraryLoadedQ[], "TensorReduce does not load LibraryLink"
	];

assert[Links[] === linksBefore, "TensorReduce opens no WSTP connection"
	];

assert[Options[xAct`xPerm`CanonicalPerm] === optionsBefore, "default options restored"
	];

Print["TensorReduce: ", count, " signed inputs, ", checks, " checks, ",
	 failures, " failures."];

Quit[
	If[failures === 0,
		0
		,
		1
	]
];
