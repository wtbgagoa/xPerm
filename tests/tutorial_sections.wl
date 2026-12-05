(* Evaluate the published tutorial as one ordinary notebook session: initialize
   once, then execute every displayed input in document order. Shared variables
   deliberately persist between cells. The runner has its own context so those
   variables cannot overwrite its bookkeeping.
   WolframKernel -noinit -noprompt -script tests/tutorial_sections.wl \
     PROJECT_ROOT STAGED_PACLET [AUTHORING_NOTEBOOK] *)

Begin["xPermTutorialTest`"];

args =
	If[MemberQ[$CommandLine, "-script"],
		Drop[$CommandLine, First[FirstPosition[$CommandLine, "-script"]]]
		,
		$ScriptCommandLine
	];

If[!MemberQ[{3, 4}, Length[args]],
	Print["Expected project root and staged paclet root."];
	Quit[2]
];

projectRoot = ExpandFileName[args[[2]]]; pacletRoot = ExpandFileName[
	args[[3]]];

tutorialPath =
	If[Length[args] === 4,
		ExpandFileName[args[[4]]]
		,
		FileNameJoin[{pacletRoot, "Documentation", "English", "Tutorials", 
			"xPermTutorial.nb"}]
	];

tutorialNotebook = Get[tutorialPath];

(* Navigation UI may contain a hidden temporary Notebook for Copy Web URL.
   Traverse displayed cells only, treating ordinary Cell expressions as leaves. *)

displayedCells[Notebook[cells_List, ___]] :=
	Flatten[displayedCells /@ cells];

displayedCells[Cell[CellGroupData[cells_List, _], ___]] :=
	Flatten[displayedCells /@ cells];

displayedCells[cell_Cell] :=
	{cell};

pageCells = displayedCells[tutorialNotebook];

inputQ[cell_] := MatchQ[cell, Cell[_BoxData, "Input" | "ExampleInitialization", ___]];
outputQ[cell_] := MatchQ[cell, Cell[_BoxData, "Output", ___]];
allInputCells = Select[pageCells, inputQ];

cellTags[cell_] :=
	Flatten[Cases[Drop[List @@ cell, 2], HoldPattern[CellTags -> tags_] 
		:> {tags}]];

exampleID[cell_] := Replace[cellTags[cell], {
    {"xPermTutorialInitialization"} -> "initialization",
    {"xPermTutorialExample", id_String} :> id,
    _ -> Missing["InvalidTags"]
}];

ids = exampleID /@ allInputCells;
(* Keep the sequence explicit so missing cells in either notebook are detected. *)
numberedIDs[numbers_] := ("example-" <> ToString[#] &) /@ numbers;
expectedIDs = Join[{"initialization", "environment"}, numberedIDs[Range[3, 77]],
    {"right-order", "right-count", "right-enumerate", "right-answer", "right-membership",
     "right-partial", "right-partial-check", "right-other-base", "slots-labels", "dummy-orders",
     "antisymmetric-metric-order", "dummy-orbit", "dummy-orbit-check", "twelve-label-only",
     "twelve-config", "twelve-slot-group", "twelve-free", "twelve-mixed", "twelve-idempotence",
     "contraction-rename", "contraction-zero", "metric-signs", "repeated-zero",
     "label-partition", "multiple-pools"}, numberedIDs[Range[103, 123]]];

(* A result belongs to the immediately preceding input in document order.
   Inputs with suppressed results have no following Output cell. *)
outputs = Association[Cases[Partition[pageCells, 2, 1],
    {input_?inputQ, output_?outputQ} :> (exampleID[input] -> output[[1]])]];
setupIDs = numberedIDs[{3, 14, 27, 48, 54, 59, 64, 71, 74, 76, 103, 105, 108, 115, 120, 122}];

failures = {}; checks = 0; evaluations = 0; setupEvaluations = 0; exampleEvaluations = 0;

initializationEvaluations = 0; needsCount = 0; persistedReads = 0;

assert[value_, label_] :=
	(
		checks++;
		If[!TrueQ[value],
			AppendTo[failures, label];
			Print["FAIL: ", label]
		]
	);

assert[ids === expectedIDs, "all tutorial inputs and their tags appear in order"];
assert[Keys[outputs] === Select[ids, # =!= "initialization" && !MemberQ[setupIDs, #] &],
    "every result example has a displayed output"];

assert[!MemberQ[$Packages, "xAct`xPerm`"], "fresh kernel has not preloaded xPerm"
	];

notebookContexts = Cases[Rest[List @@ tutorialNotebook], HoldPattern[
	CellContext -> context_] :> context, {1}];

assert[notebookContexts =!= {} && Last[notebookContexts] === "Global`",
	 "notebook uses one shared Global context"];

inputOutputCells = Cases[displayedCells[tutorialNotebook], Cell[_, "Input"
	 | "Output" | "ExampleInitialization", ___], {1}];

cellContexts = Flatten[Cases[Drop[List @@ #, 2], HoldPattern[CellContext
	 -> context_] :> context, {1}]& /@ inputOutputCells];

assert[AllTrue[cellContexts, # === "Global`" || # === Inherited&], "visible Input and Output cells do not isolate their contexts"
	];

inlineStyles = Cases[Rest[List @@ tutorialNotebook], HoldPattern[StyleDefinitions
	 -> sheet_Notebook] :> sheet, {1}];

If[inlineStyles =!= {},
	Do[
		styleContexts = Flatten[Cases[Last[inlineStyles], Cell[StyleData[name_
			], opts___] /; name === style :> Cases[{opts}, HoldPattern[CellContext
			 -> context_] :> context, {1}], Infinity]];
		assert[styleContexts =!= {} && Last[styleContexts] === "Global`", "compiled "
			 <> style <> " style preserves the shared Global context"]
		,
		{style, {"Input", "Output"}}
	]
];

If[failures =!= {},
	Quit[1]
];

PacletDirectoryLoad[pacletRoot];

linksBefore = Links[];

notebookContextPath = {"System`", "Global`"};

optionSymbols = {xAct`xPerm`CanonicalPerm, xAct`xPerm`SchreierSims, xAct`xPerm`Orbit,
	 xAct`xPerm`SetStabilizer, xAct`xPerm`RightCosetRepresentative, xAct`xPerm`DoubleCosetRepresentative
	};

(* Hold symbol names while checking their definitions, so an assigned value
   cannot turn OwnValues or DownValues into a query on the value itself. *)

sharedSymbols = {};

sharedSymbolsIn[expression_] :=
	DeleteDuplicates[Cases[expression, symbol_Symbol /; Context[Unevaluated[
		symbol]] === "Global`" :> HoldComplete[symbol], Infinity, Heads -> True
		]];

hasDefinition[HoldComplete[symbol_Symbol]] :=
	OwnValues[symbol] =!= {} || DownValues[symbol] =!= {} || SubValues[symbol
		] =!= {};

(* In a notebook a newline between two complete rows starts a new input
   expression. The kernel alone can read it as implicit multiplication.
   Separate rows after complete statements ending in semicolons. *)
sessionBoxes[BoxData[RowBox[parts_List]]] :=
    BoxData[RowBox[SequenceReplace[parts,
        {statement : RowBox[{___, ";"}], "\n"} :> Sequence[statement, ";"]]]];
sessionBoxes[boxes_] := boxes;

Do[
	currentID = exampleID[cell];
	cellKind = Which[currentID === "initialization", "initialization",
		MemberQ[setupIDs, currentID], "setup", True, "example"];
	(* Parse each cell only when reached, as the front end does: Needs in the
		
   first cell establishes package contexts for all later input. HoldComplete
	
   prevents evaluation during structural checks. *)
	held =
		Block[{$Context = "Global`", $ContextPath = notebookContextPath},
			ToExpression[sessionBoxes[cell[[1]]], StandardForm, HoldComplete]
		];
	assert[Head[held] === HoldComplete, "input boxes parse as a held expression"
		];
	needsCount += Count[held, _Needs, Infinity];
	assert[FreeQ[held, HoldPattern[Quit[___] | Get[___] | ClearAll["Global`*"
		]]], "cell contains no kernel restart or package reload"];
	assert[!MatchQ[held, HoldComplete[_Module] | HoldComplete[CompoundExpression[
		_Module, Null]]], "cell uses the shared session instead of an outer Module"
		];
	If[cellKind === "initialization",
		assert[MatchQ[held, HoldComplete[Needs["xAct`xPerm`"]] | HoldComplete[
			CompoundExpression[Needs["xAct`xPerm`"], Null]]], "initialization only loads xPerm once"
			]
		,
		assert[FreeQ[held, _Needs], "later cells reuse the loaded package"]
			
	];
	If[cellKind === "example",
		exampleEvaluations++;
		Print["Evaluating ", currentID];
		survivingSharedSymbols = Select[sharedSymbols, hasDefinition];
		persistedReads += Length[Intersection[sharedSymbolsIn[held], survivingSharedSymbols
			]];
	];
	(* DocumentationBuild can normalize line breaks into several top-level
		
   expressions: HoldComplete[first, Null, second]. ReleaseHold alone returns
	
   Sequence, which can splice into the runner's Set/Check calls. Evaluate
	
   those expressions in order as one CompoundExpression, matching a single
	
   notebook input. Check still catches messages from every statement. 
	*)
	evaluationHeld = Replace[held, HoldComplete[expressions___] :> HoldComplete[
		CompoundExpression[expressions]]];
	value =
		Block[{$Context = "Global`", $ContextPath = notebookContextPath},
			result = TimeConstrained[Catch[Catch[Check[ReleaseHold[evaluationHeld
				], $Failed], _, ($Failed&)]], 60, $Aborted];
			notebookContextPath = $ContextPath;
			result
		];
	evaluations++;
	assert[value =!= $Failed && value =!= $Aborted, "input evaluates successfully / "
		 <> ToString[evaluations]];
	Switch[cellKind,
		"initialization",
			initializationEvaluations++;
			assert[value === Null && MemberQ[$Packages, "xAct`xPerm`"], "actual initialization cell loads xPerm"
				];
			assert[ExpandFileName[FindFile["xAct`xPerm`"]] === FileNameJoin[{pacletRoot,
				 "Kernel", "init.m"}], "initialization loads the staged paclet"];
			optionsBefore = Options /@ optionSymbols;
			predicates = Get[FileNameJoin[{projectRoot, "tests", "tutorial_expectations.wl"}]];
			assert[SubsetQ[Keys[outputs], Keys[predicates]], "all special result predicates name a displayed output"]
		,
		"setup",
			setupEvaluations++;
			assert[value === Null, "suppressed setup result / " <> currentID];
			sharedSymbols = Union[sharedSymbols, Select[sharedSymbolsIn[held],
				 hasDefinition]]
		,
		"example",
			If[value =!= $Failed && value =!= $Aborted,
				matches = If[KeyExistsQ[predicates, currentID],
					predicates[currentID][value],
					Block[{$Context = "Global`", $ContextPath = notebookContextPath},
						expected = ToExpression[outputs[currentID], StandardForm];
						SameQ[value, expected]]];
				assert[matches, "mathematics " <> currentID];
				If[!TrueQ[matches], Print["ACTUAL ", currentID, ": ", InputForm[value]]]
			]
	];
	assert[Options /@ optionSymbols === optionsBefore, "package options unchanged / "
		 <> ToString[evaluations]]
	,
	{cell, allInputCells}
];

assert[needsCount === 1 && initializationEvaluations === 1, "exactly one package-loading instruction was executed"
	];

assert[evaluations === Length[allInputCells] && exampleEvaluations ===
	 Length[outputs], "all displayed inputs and mathematical examples were evaluated once"
	];

assert[persistedReads > 0 && AnyTrue[sharedSymbols, hasDefinition], "setup definitions persist and are used by later example cells"
	];

assert[Links[] === linksBefore, "tutorial creates no WSTP links"];

Print["Sequential tutorial: ", initializationEvaluations, " initialization + ",
	 setupEvaluations, " setup + ", exampleEvaluations, " mathematical result cells; ",
	 evaluations, " evaluations in one kernel, ", persistedReads, " shared-symbol reads, ",
	 checks, " checks, ", Length[failures], " failures."];

If[failures =!= {},
	Print[InputForm[failures]]
];

Quit[
	If[failures === {},
		0
		,
		1
	]
];
