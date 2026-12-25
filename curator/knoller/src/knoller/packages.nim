## Read what names of package tell rules of one file that its text cannot.
##   Names of package tell these:
##     Axis values and words of names package declares (V.2, `cuts.nim`).
##     Alias of each landmark index, those of library it builds on among them (V.8,
##         `landmarks.nim`).
##     Calls of each constructor it declares (STYLE.md §5, `constructors.nim`).
##   Each rule reads one file, as each rule of knoller does.
##     So caller reads package and passes its names in (`NamesPackage`).
##       Caller passes them as it passes constants other modules export (`staging.nim`).
##   Names come from modules of package alone, and aliases from library too.
##     It is so since library's word is no axis value, and its constructor is no call form
##         of package.
##   Command line reads these (`command.nim`):
##     Modules of run, by nimble file of their package.
##     Library each package builds on, by `--path` of its `nim.cfg`.
##   `koch fix` passes names of each project too, from every module of its tree
##       (`fixes.nim` of `curator/overseer`).
##   Static pass of `koch check` reads those names at step 4 of #443.

{.experimental: "strictFuncs".}

import ./[constructors, cuts, landmarks]


type NamesPackage* = object
  ## Define what names of package tell rules of one file.
  ##   Names tell axis values and words, landmarks and constructor calls.
  ##   Object is empty where caller reads none, so those rules report nothing.
  axes*: seq[string]  ## List each axis value of wrapper package declares (V.7), in order read.
  words*: seq[string]  ## Collect each word, in lowercase, of each name package declares.
  landmarks*: seq[Landmark]  ## List each landmark index alias of package or of its library names.
  calls*: seq[Calls]  ## Collect calls of each constructor package declares, by form.


func namesPackage*(sources: openArray[string]; libraries: openArray[string] = []): NamesPackage =
  ## Read names of package from its modules (`sources`).
  ##   Read aliases from those modules and from modules of library package builds on (`libraries`).
  for source in sources:
    for axis in source.axesDeclared:
      if axis notin result.axes: result.axes.add axis
    for word in source.wordsDeclared:
      if word notin result.words: result.words.add word
  result.landmarks = landmarksDeclared(@sources & @libraries)
  result.calls = callsConstructor(sources)
