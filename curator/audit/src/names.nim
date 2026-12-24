## Read words names may take from glossaries, and check acronyms against them.
##   Rules from Article V.6, V.9 and GUIDE.md, Names.
##   Check is knoller's (`names.nim` there, `checkNames`), whose rules read one file alone.
##   This module holds what reads glossaries: words they admit, and acronyms they list.
##   V.9: acronym stays only where glossary lists it (`checkAcronyms`).
##     Acronym is run of two or more capitals inside camel or Pascal name.
##   Glossary belongs to this repository, and knoller runs on any, so check is here (D2 of #572).
##   SCREAMING name is all capitals, so its acronyms cannot be told from words and hold by reading.
##   Declarations alone are read.
##     So name library owns, which reaches code only at use site, passes by construction.
##   `JARGON` is closed list of V.6.
##   Caller adds symbols glossaries list under `## Standards` as code spans, and their `**Term**`
##       names.
##     It adds them through `exemptionsGlossary`.
##   `exemptions` reads root glossary and glossary of path's own project.
##     Static pass gives them to knoller's check.
##
##   V.1, V.6 and V.11 have fixers in knoller (`names.nim` and `rewrites.nim` there).
##     `koch fix` gives them words this module reads (`fixes.nim`).
##     Acronyms of name are read there too (`acronyms`), since rename refuses new name reading as
##         new acronym.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils]
import ../../knoller/src/knoller
import ./[findings, glossary, markdown]


func exemptionsGlossary*(glossary: string): seq[string] =
  ## Collect code spans under `## Standards` and names of terms, as words name may take.
  var is_standards = false
  for line in glossary.splitLines:
    if line.isLineHeading: is_standards = line == HEADING_STANDARDS
    if is_standards:
      var i = 0
      while true:
        let open = line.find('`', i)
        if open < 0: break
        let close = line.find('`', open + 1)
        if close < 0: break
        for w in line[open + 1 ..< close].split({' ', ','}):
          if w.len > 0: result.add w
        i = close + 1
    if line.isLineTerm: result.add line[2 ..< line.len - 3]


func exemptions*(glossaries: openArray[(string, string)], path: string): seq[string] =
  ## Read words name in path may take beyond table.
  ##   They are jargon of V.6, and what root glossary and glossary of path's own project list
  ##       (`exemptionsGlossary`).
  result = JARGON.toSeq
  for (glossary, source) in glossaries:
    let directory = glossary[0 ..< glossary.len - GLOSSARY_ROOT.len]
    if glossary == GLOSSARY_ROOT or path.startsWith(directory):
      result.add source.exemptionsGlossary


func checkAcronyms*(path, source: string; exempt: openArray[string]): seq[Finding] =
  ## Report each acronym of declared name that `exempt` does not list (V.9), case aside.
  let exempt_lower = exempt.mapIt(it.toLowerAscii)
  for d in source.declarations:
    for a in d.name.acronyms:
      if a.toLowerAscii in exempt_lower: continue
      result.add finding(
        path,
        d.line,
        Check.Acronym,
        "Acronym stays only where glossary lists it (V.9); got `" & a & "` in `" & d.name & "`.",
        help = "propose it with /propose-term, or spell it out",
      )
