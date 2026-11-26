(* Compare held executable expressions, without evaluating original initialization cells. *)

root = DirectoryName[DirectoryName[$InputFileName]];

sourceRoot = FileNameJoin[{root, "SourceNotebooks"}];

notebook = Get[FileNameJoin[{sourceRoot, "xPerm.nb"}]];

cells = Cases[notebook, c : Cell[_, "Input", opts___] /; MemberQ[{opts
	}, InitializationCell -> True] :> c, Infinity];

flattenBox[s_String] :=
	s;

flattenBox[x_List] :=
	StringJoin[flattenBox /@ x];

flattenBox[RowBox[x_List]] :=
	StringJoin[flattenBox /@ x];

texts = cells /. {Cell[BoxData[b_], "Input", ___] :> flattenBox[b], Cell[
	s_String, "Input", ___] :> s};

If[!AllTrue[texts, StringQ],
	Print["Unsupported source box encountered."];
	Quit[1]
];

source = StringReplace[StringRiffle[texts, "\n\n"], "\[IndentingNewLine]"
	 -> "\n"];

stream = StringToStream[source];

a = DeleteCases[ReadList[stream, HoldComplete[Expression]], HoldComplete[
	Null]];

Close[stream];

b = DeleteCases[ReadList[FileNameJoin[{sourceRoot, "xPerm-original.m"
	}], HoldComplete[Expression]], HoldComplete[Null]];

Print["Initialization cells: ", Length[cells], "; notebook expressions: ",
	 Length[a], "; companion source expressions: ", Length[b], "; identical held expressions: ",
	 SameQ[a, b]];

Quit[
	If[SameQ[a, b],
		0
		,
		1
	]
];
