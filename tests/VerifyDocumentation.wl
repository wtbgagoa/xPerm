(* Validate the checked-in Wolfram DocumentationTools authoring notebooks.
     Usage: WolframKernel -script tests/VerifyDocumentation.wl [STAGED_PACLET]
     With STAGED_PACLET, also validate PacletBuild's compiled documentation and
     search indexes. No generated manifest or build report is required.
     The tutorial's actual input cells are exercised by tutorial_sections.wl. *)

sourceRoot = DirectoryName[DirectoryName[$InputFileName]];

scriptPos = FirstPosition[$CommandLine, "-script"];

args =
	If[MissingQ[scriptPos],
		Rest[$ScriptCommandLine]
		,
		Drop[$CommandLine, First[scriptPos] + 1]
	];

If[Length[args] > 1,
	Print["Usage: VerifyDocumentation.wl [STAGED_PACLET]"];
	Quit[1]
];

stageRoot =
	If[args === {},
		None
		,
		ExpandFileName[First[args]]
	];

authoring = FileNameJoin[{sourceRoot, "Documentation", "English"}];

sourceFiles = Sort[FileNames["*.nb", authoring, Infinity]];

failures = {};

check[condition_, message_] :=
	If[!TrueQ[condition],
		AppendTo[failures, message]
	];

readNotebook[file_] :=
	Quiet[Check[Get[file], $Failed]];

sourceNotebooks = AssociationMap[readNotebook, sourceFiles];

check[AllTrue[Values[sourceNotebooks], MatchQ[#, _Notebook]&], "An authoring notebook did not parse"
	];

check[Sort[Select[FileNames["*", FileNameJoin[{sourceRoot, "Documentation"
	}], Infinity], FileType[#] === File&]] === sourceFiles, "The source Documentation directory must contain only authoring notebooks"
	];

catValues[page_, label_String] :=
	Cases[page, (Cell[value_String, "Categorization", opts___] /; MemberQ[
		{opts}, CellLabel -> label]) :> value, Infinity];

styleContains[page_, style_String] :=
	StringContainsQ[ToString[Cases[page, Rule[StyleDefinitions, value_] 
		:> value, {1}], InputForm], style];

(* Runtime names are the source of truth for the public API, including symbols
     whose usage was assigned programmatically. System extensions are explicit. *)

Get[FileNameJoin[{sourceRoot, "Kernel", "init.m"}]];

publicNames =
	Block[{$ContextPath = {"System`"}, $Context = "Global`"},
		Names["xAct`xPerm`*"]
	];

systemExtensions = {"System`Antisymmetric", "System`Method", "System`Symmetric"
	};

expectedNames = Sort[Join[publicNames, systemExtensions]];

check[AllTrue[publicNames, StringQ[ToExpression[# <> "::usage"]]&], "A public symbol has no usage message"
	];

referenceNames = {};

pages = {};

Do[
	nameParts = StringSplit[qualifiedName, "`"];
	symbolName = Last[nameParts];
	symbolContext = StringDrop[qualifiedName, -StringLength[symbolName]]
		;
	relative = FileNameJoin[{"ReferencePages", "Symbols", symbolName <> 
		".nb"}];
	AppendTo[pages, <|"Relative" -> relative, "URI" -> "xPerm/ref/" <> symbolName,
		 "Context" -> symbolContext, "Entity" -> "Symbol", "Style" -> "FunctionPageStylesExt.nb"
		|>]
	,
	{qualifiedName, expectedNames}
];

pages = Join[pages, {<|"Relative" -> FileNameJoin[{"Guides", "xPerm.nb"
	}], "URI" -> "xPerm/guide/xPerm", "Context" -> "xAct`xPerm`", "Entity"
	 -> "Guide", "Style" -> "GuidePageStylesExt.nb"|>, <|"Relative" -> FileNameJoin[
	{"Tutorials", "xPermTutorial.nb"}], "URI" -> "xPerm/tutorial/xPermTutorial",
	 "Context" -> "xAct`xPerm`", "Entity" -> "Tutorial", "Style" -> "TechNotePageStylesExt.nb"
	|>}];

checkPageInventory[files_, directory_, kind_] := Module[{expected, actual},
	expected = Lookup[pages, "Relative"];
	actual = FileNameDrop[#, FileNameDepth[directory]] & /@ files;
	Scan[(check[False, kind <> " is missing " <> #]) &, Complement[expected, actual]];
	Scan[(check[False, kind <> " has an unexpected page: " <> #]) &, Complement[actual, expected]]
];

checkPageInventory[sourceFiles, authoring, "Authoring documentation"];

Do[
	file = FileNameJoin[{authoring, entry["Relative"]}];
	page = Lookup[sourceNotebooks, file, $Failed];
	label = entry["Relative"];
	check[page =!= $Failed, "Missing authoring page: " <> label];
	check[styleContains[page, entry["Style"]], "Incorrect official authoring stylesheet: "
		 <> label];
	check[catValues[page, "Entity Type"] === {entry["Entity"]}, "Incorrect entity categorization: "
		 <> label];
	check[catValues[page, "Paclet Name"] === {"xPerm"}, "Incorrect paclet categorization: "
		 <> label];
	check[catValues[page, "Context"] === {entry["Context"]}, "Incorrect context categorization: "
		 <> label];
	check[catValues[page, "URI"] === {entry["URI"]}, "Incorrect URI categorization: "
		 <> label];
	check[!FreeQ[page, "History"], "Missing authoring history: " <> label
		];
	check[FreeQ[page, "AnchorBarGrid"], "Compiled page checked in as authoring source: "
		 <> label];
	check[FreeQ[page, "XXXX"], "Unfilled authoring placeholder: " <> label
		];
	If[entry["Entity"] === "Symbol",
		check[!FreeQ[page, "ExamplesInitializationSection"], "Missing example initialization section: "
			 <> label];
		check[!FreeQ[page, "InlineFormula"] && !FreeQ[page, "Usage"], "Missing formatted usage: "
			 <> label]
	]
	,
	{entry, pages}
];

(* Check real notebook inputs via the same box parser used by notebook
     evaluation, retaining every expression under HoldComplete. Traverse only
     displayed cells: navigation controls can contain temporary Notebook
     expressions for their Copy URL action, which are not page examples. *)

displayedCells[Notebook[cells_List, ___]] :=
	Flatten[displayedCells /@ cells];

displayedCells[Cell[CellGroupData[cells_List, _], ___]] :=
	Flatten[displayedCells /@ cells];

displayedCells[cell_Cell] :=
	{cell};

displayedCells[_] :=
	{};

checkInputs[notebooks_Association, kind_String] :=
	Module[{inputs, held},
		inputs = Cases[Flatten[displayedCells /@ Values[notebooks]], Cell[boxes_BoxData,
			 "Input" | "ExampleInitialization", ___] :> boxes, {1}];
		check[Length[inputs] >= 118, kind <> " has unexpectedly few executable input cells"
			];
		Do[
			check[FreeQ[boxes, "Unevaluated" | "xAct`xTensor`Private`interpretbox"
				], kind <> " contains a literal formatter wrapper in an input cell"];
				
			held = Quiet[Check[ToExpression[boxes, StandardForm, HoldComplete],
				 $Failed]];
			check[MatchQ[held, _HoldComplete], kind <> " contains an input cell that does not parse"
				]
			,
			{boxes, inputs}
		];
		Length[inputs]
	];

sourceInputCount = checkInputs[sourceNotebooks, "Authoring documentation"
	];

checkLinks[notebooks_Association, directory_String, kind_String] :=
	Module[{links, pieces, relative},
		links = DeleteDuplicates[Cases[Values[notebooks], s_String /; StringStartsQ[
			s, "paclet:xPerm/"] :> First[StringSplit[s, "#"]], Infinity]];
		Do[
			pieces = StringSplit[StringDrop[target, StringLength["paclet:xPerm/"
				]], "/"];
			relative =
				Switch[First[pieces],
					"ref",
						{"ReferencePages", "Symbols", Last[pieces] <> ".nb"}
					,
					"guide",
						{"Guides", Last[pieces] <> ".nb"}
					,
					"tutorial",
						{"Tutorials", Last[pieces] <> ".nb"}
					,
					_,
						{}
				];
			check[relative =!= {} && FileExistsQ[FileNameJoin[Prepend[relative,
				 directory]]], kind <> " has an unresolved paclet link: " <> target]
			,
			{target, links}
		];
		Length[links]
	];

sourceLinkCount = checkLinks[sourceNotebooks, authoring, "Authoring documentation"
	];

If[stageRoot =!= None,
	compiled = FileNameJoin[{stageRoot, "Documentation", "English"}];
	compiledFiles = Sort[FileNames["*.nb", compiled, Infinity]];
	compiledNotebooks = AssociationMap[readNotebook, compiledFiles];
	checkPageInventory[compiledFiles, compiled, "Compiled documentation"];
	check[AllTrue[Values[compiledNotebooks], MatchQ[#, _Notebook]&], "A compiled notebook did not parse"
		];
	Do[
		file = FileNameJoin[{compiled, entry["Relative"]}];
		page = Lookup[compiledNotebooks, file, $Failed];
		sourcePage = Lookup[sourceNotebooks, FileNameJoin[{authoring, entry[
			"Relative"]}], $Failed];
		label = entry["Relative"];
		check[page =!= $Failed && page =!= sourcePage, "Authoring source was packaged without compilation: "
			 <> label];
		check[!FreeQ[page, "AnchorBarGrid"], "Missing compiled documentation navigation: "
			 <> label];
		check[MemberQ[Cases[page, Rule["uri", address_String] :> address, Infinity
			], entry["URI"]], "Compiled URI mismatch: " <> label];
		check[MemberQ[Cases[page, Rule["context", context_String] :> context,
			 Infinity], entry["Context"]], "Compiled context mismatch: " <> label
			];
		check[!styleContains[page, entry["Style"]], "Authoring stylesheet remains in compiled page: "
			 <> label]
		,
		{entry, pages}
	];
	compiledInputCount = checkInputs[compiledNotebooks, "Compiled documentation"
		];
	compiledLinkCount = checkLinks[compiledNotebooks, compiled, "Compiled documentation"
		];
	Do[
		indexFiles = Select[FileNames["*", FileNameJoin[{compiled, index}],
			 Infinity], FileType[#] === File&];
		check[indexFiles =!= {} && AnyTrue[indexFiles, FileByteCount[#] > 0&
			], "Missing or empty compiled documentation " <> index]
		,
		{index, {"Index", "SearchIndex", "SpellIndex"}}
	];
	Print["Compiled documentation: ", Length[compiledFiles], " pages; ",
		 compiledInputCount, " input cells; ", compiledLinkCount, " internal links; all three indexes checked."
		]
];

Print["Authoring documentation: ", Length[publicNames], " public symbols + ",
	 Length[systemExtensions], " System extensions; ", Length[sourceFiles
	], " pages; ", sourceInputCount, " input cells; ", sourceLinkCount, " internal links."
	];

If[failures === {},
	Print["Documentation verification passed."]
	,
	Print /@ DeleteDuplicates[failures]
];

Quit[
	If[failures === {},
		0
		,
		1
	]
];
