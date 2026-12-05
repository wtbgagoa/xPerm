(* Install and exercise an archive only in an explicitly isolated repository.
     WolframKernel -noinit -noprompt -pacletbase TEST_BASE -script
         tests/installed_paclet.wl ARCHIVE TEST_BASE *)

args =
	If[MemberQ[$CommandLine, "-script"],
		Drop[$CommandLine, First[FirstPosition[$CommandLine, "-script"]]]
		,
		$ScriptCommandLine
	];

If[Length[args] != 3,
	Quit[2]
];

{archive, expectedBase} = ExpandFileName /@ Rest[args];

assert[value_, label_] :=
	If[!TrueQ[value],
		Print["FAIL: ", label];
		Quit[1]
	];

assert[MemberQ[$CommandLine, "-pacletbase"], "explicit isolated repository"
	];

assert[ExpandFileName[$UserBasePacletsDirectory] === expectedBase, "isolated repository selected"
	];

assert[!StringStartsQ[expectedBase, ExpandFileName[$UserBaseDirectory
	] <> $PathnameSeparator], "test does not install under the user's Wolfram directory"
	];

paclet = PacletInstall[archive, ForceVersionInstall -> True];

assert[Head[paclet] === PacletObject, "archive installs"];

location = paclet["Location"];

assert[paclet["Version"] === "2.0.4", "version metadata"];

Needs["xAct`xPerm`"];

assert[ExpandFileName[FindFile["xAct`xPerm`"]] === FileNameJoin[{location,
	 "Kernel", "init.m"}], "installed paclet context mapping"];

assert[xAct`xPerm`xPermLibraryLoadedQ[], "bundled native library loads"
	];

assert[StringStartsQ[xAct`xPerm`$xpermLibrary, location], "loaded library belongs to installed paclet"
	];

Do[assert[xAct`xPerm`CanonicalPerm[xAct`xPerm`Cycles[{1, 2}], 2, xAct`xPerm`GenSet[
	-xAct`xPerm`Cycles[{1, 2}]], {1, 2}, {}, Method -> method] === -xAct`xPerm`Images[
	{1, 2}], method <> " installed canonicalization"], {method, {"ButlerPortugal",
	 "Niehoff"}}];

pages = FileNames["*.nb", FileNameJoin[{location, "Documentation", "English"
	}], Infinity];

assert[Length[pages] >= 85, "symbol references, guide and tutorial packaged"
	];

assert[
	AllTrue[
		pages
		,
		Function[path,
			Head[Quiet[Check[Get[path], $Failed]]] === Notebook
		]
	]
	,
	"all documentation notebooks parse"
];

reference = Get[FileNameJoin[{location, "Documentation", "English", "ReferencePages",
	 "Symbols", "CanonicalPerm.nb"}]];

assert[!FreeQ[reference, "AnchorBarGrid"], "installed reference has compiled documentation navigation"
	];

Do[assert[Select[FileNames["*", FileNameJoin[{location, "Documentation",
	 "English", index}], Infinity], FileType[#] === File&] =!= {}, "installed documentation includes "
	 <> index], {index, {"Index", "SearchIndex", "SpellIndex"}}];

indexMetadata = FileNames["indexMetadata.wl", FileNameJoin[{location,
	 "Documentation", "English", "SearchIndex"}], Infinity];

assert[indexMetadata =!= {}, "installed search index has versioned metadata"
	];

searchIndex = DirectoryName[Last[Sort[indexMetadata]]];

Needs["DocumentationSearch`"];

tutorial = Get[FileNameJoin[{location, "Documentation", "English", "Tutorials", "xPermTutorial.nb"}]];
tutorialTitles = Cases[tutorial, Cell[title_String, "Title", ___] :> title, Infinity];
assert[MatchQ[tutorialTitles, {_String}], "installed tutorial has one searchable title"];

Do[
	searchResult = DocumentationSearch`SearchDocumentation[{searchIndex},
		 {}, query[[1]], "MetaData" -> {"Title", "URI", "Context"}, "Limit" ->
		 20];
	searchMatches = "Matches" /. searchResult;
	assert[ListQ[searchMatches] && !FreeQ[searchMatches, query[[2]]], "official documentation search retrieves "
		 <> query[[2]]]
	,
	{query, {{"CanonicalPerm", "xPerm/ref/CanonicalPerm"}, {"ExactTitle:\"xPerm\"",
		 "xPerm/guide/xPerm"}, {"ExactTitle:" <> ToString[First[tutorialTitles], InputForm],
		 "xPerm/tutorial/xPermTutorial"}}}
];

assert[!DirectoryQ[FileNameJoin[{location, "DocumentationSource"}]] &&
	 !DirectoryQ[FileNameJoin[{location, "tools"}]], "runtime archive contains one compiled Documentation tree, without generator or duplicate authoring tree"
	];

assert[FreeQ[reference, "CategorizationSection"] && FreeQ[reference, 
	"ExtendedExamplesSection"], "runtime reference is compiled output rather than the editable authoring template"
	];

assert[FileExistsQ[FileNameJoin[{location, "LICENSE"}]] && FileExistsQ[
	FileNameJoin[{location, "NOTICE.md"}]], "license and attribution included"
	];

assert[FileExistsQ[FileNameJoin[{location, "Native", "upstream", "src",
	 "NiehoffCanonicalizer.cpp"}]] && FileExistsQ[FileNameJoin[{location,
	 "CMakeLists.txt"}]], "corresponding native source and build files included"
	];

assert[FileExistsQ[FileNameJoin[{location, "Native", "upstream", "LICENSE"
	}]], "native upstream license is retained"];

Print["Installed paclet passed: ", Length[pages], " documentation notebooks; location ",
	 location];

Quit[0];
