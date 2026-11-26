(* Independent finite double-coset checks for the new paclet adapter.
	 Array composition follows the oracle in xpermLibraryLink/tests/backend_methods.wl,
	 by the xpermLibraryLink contributors, GPL-3.0; see Native/upstream/PROVENANCE.md.
	 Run: WolframKernel -noinit -noprompt -script tests/double_coset_oracle.wl STAGED_PACLET *)
args = If[MemberQ[$CommandLine, "-script"],
	Drop[$CommandLine, First[FirstPosition[$CommandLine, "-script"]]], $ScriptCommandLine];
If[Length[args] != 2, Print["Expected staged paclet directory."]; Quit[2]];
Get[FileNameJoin[{Last[args], "Kernel", "init.m"}]];
failures = 0; checks = 0;
assert[value_, label_] := (checks++; If[!TrueQ[value], failures++; Print["FAIL: ", label]]);
assert[xAct`xPerm`LoadxPermLibrary[] === True, "native library loads"];
If[failures > 0, Quit[1]];

(* Encode signs independently of the package's private LibraryLink marshaller. *)
signedImages[p_, n_] := Module[{img = xAct`xPerm`TranslatePerm[p, {xAct`xPerm`Images, n}], sign},
	sign = If[Head[img] === Times, -1, 1];
	Join[First[sign img], n + If[sign === 1, {1, 2}, {2, 1}]]
];
labelGenerators[n_, sets_] := Module[{gens = {}, pairs, labels, metric},
	Do[Switch[Head[set],
		xAct`xPerm`DummySet,
			pairs = set[[2]]; metric = set[[3]];
			If[metric =!= 0, gens = Join[gens, (metric xAct`xPerm`Cycles[#] &) /@ pairs]];
			Do[AppendTo[gens, xAct`xPerm`Cycles[{pairs[[j, 1]], pairs[[j + 1, 1]]},
				{pairs[[j, 2]], pairs[[j + 1, 2]]}]], {j, Length[pairs] - 1}],
		xAct`xPerm`RepeatedSet,
			labels = First[set];
			Do[AppendTo[gens, xAct`xPerm`Cycles[{labels[[j]], labels[[j + 1]]}]],
				{j, Length[labels] - 1}]], {set, sets}];
	signedImages[#, n] & /@ gens
];
doubleCoset[p_, n_, group_, sets_] := With[
	{slots = signedImages[#, n] & /@ (List @@ group), labels = labelGenerators[n, sets]},
	FixedPoint[Function[orbit, Union[orbit,
		Flatten[Table[v[[g]], {v, orbit}, {g, slots}], 1],
		Flatten[Table[g[[v]], {v, orbit}, {g, labels}], 1]]], {signedImages[p, n]}]
];
canonical[method_, p_, n_, group_, free_, sets_] :=
	xAct`xPerm`CanonicalPerm[p, n, group, free, sets, Method -> method];
matchesCoset[result_, orbit_, n_] := If[
	Length[DeleteDuplicates[Take[#, n] & /@ orbit]] < Length[orbit],
	result === 0, result =!= 0 && TrueQ[xAct`xPerm`PermQ[result]] &&
		MemberQ[orbit, signedImages[result, n]]];

cases = {
	{2, xAct`xPerm`GenSet[], {1, 2}, {}},
	{2, xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2}]], {1, 2}, {}},
	{2, xAct`xPerm`GenSet[-xAct`xPerm`Cycles[{1, 2}]], {1, 2}, {}},
	{3, xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2, 3}]], {1, 2, 3}, {}},
	{4, xAct`xPerm`GenSet[-xAct`xPerm`Cycles[{1, 2}], -xAct`xPerm`Cycles[{3, 4}],
		xAct`xPerm`Cycles[{1, 3}, {2, 4}]], {1, 2, 3, 4}, {}},
	{4, xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2}, {3, 4}]], {1},
		{xAct`xPerm`RepeatedSet[{2, 3, 4}]}},
	{6, xAct`xPerm`GenSet[-xAct`xPerm`Cycles[{1, 2}], -xAct`xPerm`Cycles[{3, 4}],
		xAct`xPerm`Cycles[{1, 3}, {2, 4}]], {1, 4},
		{xAct`xPerm`DummySet[spaceA, {{2, 5}}, 1], xAct`xPerm`DummySet[spaceB, {{3, 6}}, -1]}},
	{6, xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2, 3}], -xAct`xPerm`Cycles[{4, 5}]], {},
		{xAct`xPerm`RepeatedSet[{1, 3}], xAct`xPerm`DummySet[spaceA, {{2, 6}, {4, 5}}, 0]}},
	{4, xAct`xPerm`GenSet[-xAct`xPerm`Cycles[{1, 3}, {2, 4}]], {},
		{xAct`xPerm`DummySet[spaceA, {{1, 2}}, 1], xAct`xPerm`DummySet[spaceB, {{3, 4}}, 1]}},
	{6, xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2, 3}]], {},
		{xAct`xPerm`DummySet[spaceA, {{6, 1}, {4, 2}}, 1], xAct`xPerm`DummySet[spaceB, {{3, 5}}, 1]}}
};
Do[cases = Join[cases, {
	{2, xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2}]], {}, {xAct`xPerm`DummySet[a, {{1, 2}}, metric]}},
	{2, xAct`xPerm`GenSet[-xAct`xPerm`Cycles[{1, 2}]], {}, {xAct`xPerm`DummySet[a, {{1, 2}}, metric]}},
	{4, xAct`xPerm`GenSet[-xAct`xPerm`Cycles[{1, 2}], -xAct`xPerm`Cycles[{3, 4}]], {},
		{xAct`xPerm`DummySet[a, {{1, 2}, {3, 4}}, metric]}},
	{6, xAct`xPerm`GenSet[xAct`xPerm`Cycles[{1, 2, 3}]], {2, 5},
		{xAct`xPerm`DummySet[a, {{1, 4}, {3, 6}}, metric]}}
}], {metric, {-1, 0, 1}}];

SeedRandom[20261104]; count = 0;
Do[
	{n, group, free, sets} = problem;
	permutations = If[n <= 4, Permutations[Range[n]],
		DeleteDuplicates[Join[{Range[n], Reverse[Range[n]]}, Table[RandomSample[Range[n]], {6}]]]];
	Do[
		p = sign xAct`xPerm`Images[images]; orbit = doubleCoset[p, n, group, sets]; count++;
		Do[
			result = canonical[method, p, n, group, free, sets];
			label = ToString[{count, method, n, images, sign}, InputForm];
			assert[matchesCoset[result, orbit, n], label <> " belongs to signed double coset / detects zero"];
			If[result =!= 0 && TrueQ[xAct`xPerm`PermQ[result]],
				again = canonical[method, result, n, group, free, sets];
				assert[xAct`xPerm`PermEqual[again, result], label <> " idempotence"];
				v = Last[orbit];
				equivalent = If[v[[-2]] == n + 1, 1, -1] xAct`xPerm`Images[Take[v, n]];
				assert[xAct`xPerm`PermEqual[canonical[method, equivalent, n, group, free, sets], result],
					label <> " invariance under slot and label symmetries"]
			],
			{method, {"ButlerPortugal", "Niehoff"}}],
		{images, permutations}, {sign, {1, -1}}],
	{problem, cases}];
Print["Double-coset oracle: ", count, " signed inputs, ", checks, " checks, ", failures, " failures."];
Quit[If[failures === 0, 0, 1]];
