(* Paths are environment data, never interpolated Wolfram code. *)
operation = Environment["XPERM_PACLET_OPERATION"];
archive = Environment["XPERM_PACLET_ARCHIVE"];
If[!StringQ[archive] || archive === "", Print["Missing paclet archive path."]; Exit[1]];
If[operation === "build",
  Needs["PacletTools`"];
  result = PacletTools`PacletBuild[
    Environment["XPERM_PACLET_SOURCE"], Environment["XPERM_PACLET_OUTPUT"]];
  If[!MatchQ[result, _Success] || !FileExistsQ[archive],
    Print["PacletBuild failed: ", result]; Exit[1]];
  Print["Built paclet directory: ", result["BuildPacletDirectory"]];
  Print["Created paclet: ", result["PacletArchive"]]; Exit[0]
];
If[operation === "install",
  If[Environment["XPERM_SYSTEM_ID"] =!= $SystemID,
    Print["This paclet was built for a different SystemID."]; Exit[1]];
  result = Check[PacletInstall[archive, ForceVersionInstall -> True], $Failed];
  If[!MatchQ[result, _PacletObject], Print["PacletInstall failed: ", result]; Exit[1]];
  Print["Installed xPerm: ", result["Location"]]; Exit[0]
];
Print["Unknown operation: ", operation]; Exit[1];
