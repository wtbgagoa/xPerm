(* LibraryLink adapter for the standalone xPerm paclet.
     Original signed-permutation transport: Jose M. Martin-Garcia, 2003-2026.
     C++ LibraryLink backend: Thomas Bäckdahl and Alfonso Garcia-Parrado,
     with the authors and contributors credited in the vendored source.
     Adapter and paclet migration: 2026. GPL-3.0-or-later.
     This file is read in xAct`xPerm`Private`. *)

$xpermQ = False;

$xpermLibrary = None;

$xpermExecutable = None;

$xpermLink = None;

$nativeFunctions = <||>;

$forceWolframLanguage = False;

LoadxPermLibrary::nolib = "No xPerm LibraryLink library was found for `1` in `2`. Build the paclet for this system or supply an explicit shared-library path.";

LoadxPermLibrary::load = "Could not load all required xPerm LibraryLink functions from `1`.";

LoadxPermLibrary::call = "The native function `1` rejected its input or failed. No result was substituted.";

LoadxPermLibrary::format = "The native function returned an invalid `1` result.";

CanonicalPerm::method = "Unknown canonicalization method `1`. Use Automatic, \"ButlerPortugal\", \"Niehoff\", \"TensorReduce\", or \"WolframLanguage\".";

CanonicalPerm::transport = "MathLink must be Automatic, True or False; received `1`.";

CanonicalPerm::conflict = "Method -> `1` conflicts with MathLink -> `2`. Select a compatible method and transport.";

CanonicalPerm::input = "The permutation, degree, slot group, free labels and dummy/repeated sets must describe a signed permutation and a disjoint partition of Range[degree].";

DefaultLibrary[] :=
	Module[{directory, names},
		directory = FileNameJoin[{DirectoryName[$packageDirectory], "LibraryResources",
			 $SystemID}];
		names =
			Switch[$OperatingSystem,
				"Windows",
					{"xpermLL.dll", "libxpermLL.dll"}
				,
				"MacOSX",
					{"libxpermLL.dylib"}
				,
				_,
					{"libxpermLL.so"}
			];
		SelectFirst[FileNameJoin[{directory, #}]& /@ names, FileExistsQ, $Failed
			]
	];

xPermLibraryLoadedQ[] :=
	TrueQ[$xpermQ] && Length[$nativeFunctions] === 8;

UnloadxPermLibrary[] :=
	(
		Scan[Quiet[Check[LibraryFunctionUnload[#], Null]]&, Values[$nativeFunctions
			]];
		$nativeFunctions = <||>;
		$xpermQ = False;
		$xpermLibrary = None;
		True
	);

LoadxPermLibrary[path : (Automatic | _String) : Automatic] :=
	Module[{library, vector = {Integer, 1}, definitions, loaded = <||>, 
		function, ok},
		library =
			If[path === Automatic,
				DefaultLibrary[]
				,
				ExpandFileName[path]
			];
		If[library === $Failed,
			Message[LoadxPermLibrary::nolib, $SystemID, FileNameJoin[{DirectoryName[
				$packageDirectory], "LibraryResources", $SystemID}]];
			Return[$Failed]
		];
		If[xPermLibraryLoadedQ[] && library === $xpermLibrary,
			Return[True]
		];
		definitions = {{"LL_canonical_perm", {vector, Integer, Integer, vector,
			 vector, vector, vector, vector, vector, vector, vector}}, {"LL_niehoff_canonical_perm",
			 {vector, Integer, Integer, vector, vector, vector, vector, vector, vector,
			 vector, vector}}, {"LL_schreier_sims", {vector, vector, Integer}}, {
			"LL_orbit", {Integer, vector, Integer}}, {"LL_set_stabilizer", {vector,
			 Integer, vector, vector}}, {"LL_basechange", {Integer, vector, vector,
			 vector}}, {"LL_basechangestabchain", {Integer, vector, vector, vector
			}}, {"LL_stabsgs", {Integer, vector, vector, vector}}};
		(* Load transactionally: a failed replacement does not discard a working library. 
			*)
		ok =
			Quiet[
				Check[
					Do[
						function = LibraryFunctionLoad[library, entry[[1]], entry[[2]],
							 vector];
						If[Head[function] =!= LibraryFunction,
							Break[]
						];
						AssociateTo[loaded, entry[[1]] -> function]
						,
						{entry, definitions}
					];
					Length[loaded] === Length[definitions]
					,
					False
				]
			];
		If[!TrueQ[ok],
			Scan[Quiet[Check[LibraryFunctionUnload[#], Null]]&, Values[loaded]
				];
			Message[LoadxPermLibrary::load, library];
			Return[$Failed]
		];
		UnloadxPermLibrary[];
		$nativeFunctions = loaded;
		$xpermLibrary = library;
		$xpermQ = True;
		True
	];

NativeMode[choice_] :=
	If[TrueQ[$forceWolframLanguage],
		False
		,
		Switch[choice,
			False,
				False
			,
			True,
				If[xPermLibraryLoadedQ[] || TrueQ[LoadxPermLibrary[]],
					True
					,
					$Failed
				]
			,
			Automatic,
				xPermLibraryLoadedQ[] || TrueQ[Quiet[LoadxPermLibrary[]]]
			,
			_,
				Message[CanonicalPerm::transport, choice];
				$Failed
		]
	];

NativeCall[name_String, args___] :=
	Module[{result},
		If[!xPermLibraryLoadedQ[],
			If[!TrueQ[LoadxPermLibrary[]],
				Return[$Failed]
			]
		];
		result = Quiet[Check[$nativeFunctions[name][args], $Failed]];
		If[!VectorQ[result, IntegerQ],
			Message[LoadxPermLibrary::call, name];
			$Failed
			,
			result
		]
	];

DecodeStrongGenSet[encoded_List, expectedDegree_:Automatic] :=
	Module[{degree, baseLength, count, base, generators},
		If[Length[encoded] < 3,
			Message[LoadxPermLibrary::format, "StrongGenSet"];
			Return[$Failed]
		];
		{degree, baseLength, count} = Take[encoded, 3];
		If[degree <= 0 || (expectedDegree =!= Automatic && degree =!= expectedDegree) ||
			baseLength < 0 || count < 0 || Length[encoded] =!= 3 + baseLength + degree count,
			Message[LoadxPermLibrary::format, "StrongGenSet"];
			Return[$Failed]
		];
		base = Take[Drop[encoded, 3], baseLength];
		generators = Drop[encoded, 3 + baseLength];
		StrongGenSet[base, GenSet @@ (Images /@ Partition[generators, degree
			])]
	];

DecodeStrongGenSet[$Failed, _:Automatic] :=
	$Failed;

DecodeStabilizerChain[encoded_List] :=
	Module[{count, lengths, payload},
		If[encoded === {} || First[encoded] < 0,
			Message[LoadxPermLibrary::format, "stabilizer chain"];
			Return[$Failed]
		];
		count = First[encoded];
		If[Length[encoded] < 1 + count,
			Message[LoadxPermLibrary::format, "stabilizer chain"];
			Return[$Failed]
		];
		lengths = Take[Rest[encoded], count];
		payload = Drop[encoded, 1 + count];
		If[AnyTrue[lengths, # < 3&] || Total[lengths] =!= Length[payload],
			Message[LoadxPermLibrary::format, "stabilizer chain"];
			Return[$Failed]
		];
		DecodeStrongGenSet /@ TakeList[payload, lengths]
	];

DecodeStabilizerChain[$Failed] :=
	$Failed;

(* Existing xAct clients call these private helpers in any xPerm notation.
   The sign is negative exactly when the two extra points are exchanged. *)

FromSign[s_. * Perm[list_], len_] :=
	Perm[Join[list, len + If[s > 0, {1, 2}, {2, 1}]]];

FromSign[s_. * Rules[rules___], len_] :=
	Rules @@ If[s < 0, {rules, len + 1 -> len + 2, len + 2 -> len + 1}, {rules}];

FromSign[s_. * Cycles[cycs___], len_] :=
	Cycles @@ If[s < 0, {cycs, len + {1, 2}}, {cycs}];

FromSign[s_. * Images[list_], len_] :=
	Images[Join[list, len + If[s > 0, {1, 2}, {2, 1}]]];

FromSign[GS_GenSet, len_] :=
	FromSign[#, len]& /@ GS;

FromSign[StrongGenSet[base_, GS_], len_] :=
	StrongGenSet[If[FreeQ[GS, -1], base, Append[base, len + 1]], FromSign[GS, len]];

encodedSign[perm_, len_] :=
	If[OnPoints[len + 1, perm] === len + 1, 1, -1];

(* Avoid scanning the full image list on the LibraryLink path. *)
encodedSign[Images[list_List], len_Integer] /; Length[list] === len + 2 :=
	If[list[[len + 1]] === len + 1, 1, -1];

ToSign[perm : Perm[list_], len_] :=
	encodedSign[perm, len] Perm[Drop[list, -2]];

ToSign[perm_Rules, len_] :=
	encodedSign[perm, len] DeleteCases[perm, _[___, len + 1, ___]];

ToSign[perm_Cycles, len_] :=
	encodedSign[perm, len] DeleteCases[perm, {___, len + 1, ___}];

ToSign[perm : Images[list_], len_] :=
	encodedSign[perm, len] Images[Drop[list, -2]];

ToSign[GS_GenSet, len_] :=
	ToSign[#, len]& /@ GS;

ToSign[StrongGenSet[base_, GS_], len_] :=
	StrongGenSet[DeleteCases[base, (len + 1) | (len + 2)], ToSign[GS, len]];

ToSign[$Failed, _] :=
	$Failed;

toimagelist[len_Integer][GS_GenSet] :=
	Flatten[List @@ (toimagelist[len] /@ GS)];

toimagelist[len_Integer][perm_] :=
	First[FromSign[TranslatePerm[perm, {Images, len}], len]];

TranslateSet[DummySet[_, dums_, sym_]] :=
	{Flatten[dums], sym};

TranslateSet[RepeatedSet[list_]] :=
	Flatten[list];

transpose[{}] :=
	{{}, {}};

transpose[x_] :=
	Transpose[x];

TranslateSet[sets_List] :=
	TranslateSetStructure[{transpose[TranslateSet /@ Cases[sets, DummySet[
		_, {__}, _]]], TranslateSet /@ Cases[sets, _RepeatedSet]}];

TranslateSetStructure[{{dummysets_, metrics_}, repeatedsets_}] :=
	Sequence[Length /@ dummysets, Flatten[dummysets], metrics, Length /@
		 repeatedsets, Flatten[repeatedsets]];

tosgslist[GS_GenSet, len_, ordered_] :=
	Sequence[
		0
		,
		If[ordered,
			Range[len]
			,
			{}
		]
		,
		toimagelist[len][GS]
	];

tosgslist[StrongGenSet[base_List, GS_GenSet], len_, ordered_] :=
	Sequence[
		1
		,
		If[ordered,
			takenext[base, {}, Range[len]]
			,
			DeleteDuplicates[Append[base, len + 1]]
		]
		,
		toimagelist[len][GS]
	];

DispatchOrbit[point_, GS_, choice_] :=
	Switch[NativeMode[choice],
		True,
			With[{len = Max[point, PermDeg[GS]]},
				NativeCall["LL_orbit", point, toimagelist[len][GS], len + 2]
			]
		,
		False,
			MathOrbit[point, GS]
		,
		_,
			$Failed
	];

DispatchSchreierSims[base_, GS_, len_, options_] :=
	Module[{result},
		Switch[NativeMode[OptionValue[SchreierSims, options, MathLink]],
			True,
				result = DecodeStrongGenSet[NativeCall["LL_schreier_sims", base,
					toimagelist[len][GS], len + 2], len + 2];
				If[result === $Failed,
					$Failed
					,
					TranslatePerm[ToSign[result, len], NotationOfPerm[GS]]
				]
			,
			False,
				Block[{$forceWolframLanguage = True},
					MathSchreierSims[base, GS, len, Sequence @@ options]
				]
			,
			_,
				$Failed
		]
	];

DispatchSetStabilizer[points_, sgs : StrongGenSet[base_, GS_], options_
	] :=
	Module[{len, result},
		Switch[NativeMode[OptionValue[SetStabilizer, options, MathLink]],
			True,
				len = Max[0, points, base, PermLength[GS]];
				result =
					DecodeStrongGenSet[
						NativeCall[
							"LL_set_stabilizer"
							,
							points
							,
							len + 2
							,
							If[TrueQ[OptionValue[SetStabilizer, options, OrderedBase]],
								takenext[base, {}, Range[len]]
								,
								DeleteDuplicates[Append[base, len + 1]]
							]
							,
							toimagelist[len][GS]
						], len + 2
					];
				If[result === $Failed,
					$Failed
					,
					TranslatePerm[ToSign[result, len], NotationOfPerm[sgs]]
				]
			,
			False,
				Block[{$forceWolframLanguage = True},
					Search[sgs, SetStabilizerProperty[points, #]&, 1, StrongGenSet[base,
						 GenSet[]], Sequence @@ FilterRules[options, Options[Search]]]
				]
			,
			_,
				$Failed
		]
	];

SignedPermutationQ[perm_, len_] :=
	MatchQ[perm, ID | _Images | _Cycles | _Rules | _Perm | Times[-1, ID 
		| _Images | _Cycles | _Rules | _Perm]] && TrueQ[PermQ[perm]] && TrueQ[
		PermDeg[perm] <= len];

ValidCanonicalLabelsQ[len_, frees_, sets_] :=
	Module[{labels, validSets},
		validSets = AllTrue[sets, MatchQ[#, DummySet[_, {{_Integer, _Integer
			}...}, -1 | 0 | 1] | RepeatedSet[{___Integer}]]&];
		If[!validSets || !VectorQ[frees, IntegerQ],
			Return[False]
		];
		labels = Join[frees, Flatten[sets /. {DummySet[_, pairs_, _] :> pairs,
			 RepeatedSet[points_] :> points}]];
		Sort[labels] === Range[len]
	];

ValidCanonicalInputQ[perm_, len_, group_, frees_, sets_] :=
	Module[{generators},
		If[len < 0 || !SignedPermutationQ[perm, len],
			Return[False]
		];
		generators =
			Switch[group,
				_GenSet,
					List @@ group
				,
				_StrongGenSet,
					List @@ group[[2]]
				,
				_,
					Return[False]
			];
		If[!AllTrue[generators, SignedPermutationQ[#, len]&],
			Return[False]
		];
		ValidCanonicalLabelsQ[len, frees, sets]
	];

DispatchCanonicalPerm[perm_, len_, group_, frees_, sets_, options_] :=
	Module[{method, choice, native, clean, actualGroup, result, args, ordered,
		 time, encodedGroup},
		method = OptionValue[CanonicalPerm, options, Method];
		If[method === Automatic, method = $CanonicalizationMethod];
		method = Replace[method, "xPerm" -> "ButlerPortugal"];
		choice = OptionValue[CanonicalPerm, options, MathLink];
		If[!MemberQ[{Automatic, "ButlerPortugal", "Niehoff", "TensorReduce",
			 "WolframLanguage"}, method],
			Message[CanonicalPerm::method, method];
			Return[$Failed]
		];
		If[!MemberQ[{Automatic, True, False}, choice],
			Message[CanonicalPerm::transport, choice];
			Return[$Failed]
		];
		If[(MemberQ[{"ButlerPortugal", "Niehoff"}, method] && choice === False
			) || (MemberQ[{"TensorReduce", "WolframLanguage"}, method] && choice 
			=== True),
			Message[CanonicalPerm::conflict, method, choice];
			Return[$Failed]
		];
		(* TensorReduce consumes the supplied generators directly. Do not compute an
			
     SGS or pass its result through either permutation canonicalizer: both
	
     would defeat this backend's purpose and can dominate large contractions. 
	*)
		If[method === "TensorReduce",
			If[len < 0 || !ValidCanonicalLabelsQ[len, frees, sets] || !MemberQ[
				{True, False}, OptionValue[CanonicalPerm, options, OrderedBase]],
				Message[CanonicalPerm::input];
				Return[$Failed]
			];
			If[TrueQ[OptionValue[CanonicalPerm, options, xPermVerbose]],
				Print["Canonicalizer: System`TensorReduce"]
			];
			time = AbsoluteTime[];
			result = TensorReduceCanonicalPerm[perm, len, group, frees, sets];
				
			If[TrueQ[OptionValue[CanonicalPerm, options, TimeVerbose]],
				Print["TensorReduce canonicalization: ", AbsoluteTime[] - time, " seconds."
					]
			];
			Return[result]
		];
		actualGroup =
			If[MatchQ[group, _Symmetric | _Antisymmetric],
				SchreierSims[{}, group]
				,
				group
			];
		If[!ValidCanonicalInputQ[perm, len, actualGroup, frees, sets],
			Message[CanonicalPerm::input];
			Return[$Failed]
		];
		native =
			If[method === "WolframLanguage",
				False
				,
				NativeMode[
					If[MemberQ[{"ButlerPortugal", "Niehoff"}, method],
						True
						,
						choice
					]
				]
			];
		If[native === $Failed,
			Return[$Failed]
		];
		clean = DeleteCases[options, HoldPattern[(Method -> _) | (Method :>
			 _) | (MathLink -> _) | (MathLink :> _)]];
		If[!TrueQ[native],
			Return[
				Block[{$forceWolframLanguage = True},
					MathCanonicalPerm[perm, len, actualGroup, frees, sets, MathLink 
						-> False, Sequence @@ clean]
				]
			]
		];
		ordered = OptionValue[CanonicalPerm, options, OrderedBase];
		If[!MemberQ[{True, False}, ordered],
			Message[CanonicalPerm::input];
			Return[$Failed]
		];
		(* A signed slot group containing negative identity annihilates every tensor.
			
     The inherited Butler-Portugal routine does not detect this when there are
	
     only free labels. Prepare the SGS once, test its sign kernel, and pass the
	
     completed SGS onward so the canonicalizer does not repeat Schreier-Sims. 
	*)
		If[Head[actualGroup] === GenSet,
			encodedGroup =
				DecodeStrongGenSet[
					NativeCall[
						"LL_schreier_sims"
						,
						If[ordered,
							Range[len]
							,
							{}
						]
						,
						toimagelist[len][actualGroup]
						,
						len + 2
					], len + 2
				];
			If[encodedGroup === $Failed,
				Return[$Failed]
			];
			actualGroup = ToSign[encodedGroup, len]
		];
		If[AnyTrue[List @@ actualGroup[[2]], toimagelist[len][#] === Join[Range[
			len], {len + 2, len + 1}]&],
			Return[0]
		];
		args = {toimagelist[len][perm], len + 2, tosgslist[actualGroup, len,
			 ordered], frees, TranslateSet[sets]};
		If[TrueQ[OptionValue[CanonicalPerm, options, xPermVerbose]],
			Print[
				"LibraryLink canonicalizer: "
				,
				If[method === "Niehoff",
					"Niehoff"
					,
					"ButlerPortugal"
				]
			]
		];
		time = AbsoluteTime[];
		result =
			NativeCall[
				If[method === "Niehoff",
					"LL_niehoff_canonical_perm"
					,
					"LL_canonical_perm"
				]
				,
				Sequence @@ args
			];
		If[TrueQ[OptionValue[CanonicalPerm, options, TimeVerbose]],
			Print["LibraryLink canonicalization: ", AbsoluteTime[] - time, " seconds."
				]
		];
		Which[
			result === $Failed,
				$Failed
			,
			result === ConstantArray[0, len + 2],
				0
			,
			Length[result] === len + 2 && Sort[result] === Range[len + 2],
				ToSign[Images[result], len]
			,
			True,
				Message[LoadxPermLibrary::format, "canonical permutation"];
				$Failed
		]
	];

(* Private compatibility entry points used by existing xAct clients. These are
     ordinary Wolfram functions calling LibraryLink, never WSTP-installed stubs. *)

MLCanonicalPerm[p_List, n_Integer, rest__] :=
	With[{result = NativeCall["LL_canonical_perm", p, n, rest]},
		Which[
			result === $Failed || Length[result] =!= n,
				$Failed
			,
			result === ConstantArray[0, n],
				0
			,
			True,
				ToSign[Images[result], n - 2]
		]
	];

MLOrbit[point_, generators_, degree_] :=
	NativeCall["LL_orbit", point, generators, degree];

MLSchreierSims[base_, generators_, degree_] :=
	DecodeStrongGenSet[NativeCall["LL_schreier_sims", base, generators, 
		degree]];

MLSetStabilizer[points_, degree_, base_, generators_] :=
	DecodeStrongGenSet[NativeCall["LL_set_stabilizer", points, degree, base,
		 generators]];

MLBaseChange[degree_, base_, generators_, newBase_] :=
	DecodeStrongGenSet[NativeCall["LL_basechange", degree, base, generators,
		 newBase]];

MLBaseChangeStabilizerChain[degree_, base_, generators_, newBase_] :=
	DecodeStabilizerChain[NativeCall["LL_basechangestabchain", degree, base,
		 generators, newBase]];

MLStabilizerSGS[degree_, base_, generators_, points_] :=
	DecodeStrongGenSet[NativeCall["LL_stabsgs", degree, base, generators,
		 points]];

(* Existing xAct clients inspect $xpermQ before choosing a native operation. *)

Quiet[LoadxPermLibrary[]];
