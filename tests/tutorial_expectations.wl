(* Most results are specified by the Output cell printed in the tutorial.
   These exceptions have host-dependent values or admit several valid bases
   or generators, or contain display wrappers. The runner evaluates these predicates after loading xPerm. *)
<|
  "environment" -> Function[result, result === {System`$Version, $SystemID, True}],
  "example-49" -> Function[result,
    VectorQ[First[result], IntegerQ] && DuplicateFreeQ[First[result]] &&
    AllTrue[First[result], 1 <= # <= 21 &] && Last[result] > 0],
  "example-53" -> Function[result,
    VectorQ[First[result], IntegerQ] && Last[result] === True],
  "example-66" -> Function[result,
    MatchQ[result, {_Real, _Real, _Integer?Positive, _Integer?Positive}] &&
    Take[result, 2] == N[{43252003274489856000, 48!}]],
  "example-67" -> Function[result,
    VectorQ[First[result], IntegerQ] && Times @@ First[result] === 43252003274489856000 &&
    Last[result] === True],
  "right-other-base" -> Function[result,
    AllTrue[Take[result, 2], VectorQ[#, IntegerQ] &] &&
    MemberQ[List @@ xAct`xPerm`TranslatePerm[Global`rightCoset, {xAct`xPerm`Images, 6}],
      xAct`xPerm`TranslatePerm[First[Last[result]], {xAct`xPerm`Images, 6}]]],
  "slots-labels" -> Function[result,
    MatchQ[result, Grid[{{1, 2, 3, 4}, {"c", "d", "b", "a"}}, ___]]],
  "example-119" -> Function[result,
    result === {$SystemID, True, Options[xAct`xPerm`CanonicalPerm]}],
  "example-123" -> Function[result,
    MatchQ[result, {_Real?NonNegative, _List}] &&
    Last[result] === ConstantArray[xAct`xPerm`Images[{1, 2, 3}], 3]]
|>
