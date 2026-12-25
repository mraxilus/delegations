## Enforce telegraphic prose in comments, i.e. no articles (Article VI.5).
##   Enforce it in every kind whose comments `comments.nim` reads.
##   In Nim, enforce too:
##     Verb opening each doc (VI.1).
##     Form of each comment (VI.10).
##     Period closing summary of each doc (VI.1).
##     Lines of each sentence of comment (VI.2).
##   Articles are found, reported and fixed in Nim by knoller (`articles.nim`).
##     Nim source takes its check whole, which reads comments as its fixer does.
##     Comments of every other syntax are read here and passed to same check.
##     So each kind reports in same words, with article `toFinding` cites.
##   Verb of doc is read by knoller (`verbs.nim`) in Nim alone, since it places docs of Nim alone.
##   Form of comment, summary of doc and lines of sentence are read by knoller.
##     Its modules are `claims.nim`, `outlines.nim` and `sentences.nim`.
##     They are read in Nim alone, off fenced lines, as `koch fix` reads them.
##     They join ahead of rest of step 4 of issue #443.
##       Form and summary join as Architect ruled (`D1 a` there).
##       Lines of sentence join as #1272 asks, with bound of two lines (#1490).
##     Outline of doc (VI.2), which `checkOutlines` reports beside summary, waits with that step.
##     Step 4 runs `checkFormatting` of tree, which reads these rules and fence.
##       It drops `checkSentencesUnfenced` then, or each finding of these reports twice.
##   File of project whose prose stays in its own language is read by none of this.
##     Backticks of Nim comment are one exception (`prose_own.nim`).
##     Word reading as English article is word of that language there.
##       E.g. `a` of lojban joins two names as `or`.
##     VI.1 binds no doc there (`D1 a` on issue #1165).
##     Its own language decides capitals and periods (VI.10), while backticks bind it as every
##         comment.
##     Static pass reads no outline there, so no summary of doc either.
##     `koch fix` reads outline by indent alone there (`should_read_sentences` of `fixes.nim`,
##         `D3 a` of #1235).
##
##   Cost: label `A` (as in "Appendix `A`") is flagged unless written in backticks.
##   Cost: only English articles; other languages' articles pass.
##   Cost: doc of other kind, as `/** */` of TypeScript, is read by none; reading holds VI.1 there.
##   File whose fence fix cannot read takes no check of form.
##     It reports fence alone, as `koch fix` and knoller do (`checkFence`).
##     So broken fence hides no comment from check.

{.experimental: "strictFuncs".}

import std/sequtils
import ../../knoller/src/knoller
import ./[comments, findings, kinds, prose_own]



func checkSentencesUnfenced(path, source: string; is_own: bool): seq[Report] =
  ## Report each claim of comment off its form (VI.10), off fenced lines.
  ##   Each summary of doc running on with no period counts too (VI.1).
  ##   So does each sentence of more than two lines, line of code string alone aside (VI.2).
  ##   Report backticks alone where comments keep their own language.
  ##   Fence fix cannot read is reported in their place.
  let fence = source.fence
  if fence.fault >= 0: return checkFence(path, fence)
  let
    view = source.masked(fence)
    found =
      if is_own: checkBackticks(path, view)
      else:
        checkClaims(path, view) &
          checkOutlines(path, view).filterIt(it.rule == Rule.SummaryDoc) &
          checkSentences(path, view)
  found.filterIt(it.line - 1 notin fence.lines)


func checkProse*(path, source: string; syntax: Syntax): seq[Finding] =
  ## Report every comment line holding article, and each doc of Nim opening with no verb.
  ##   Report both outside project keeping its own prose.
  ##   Report each comment of Nim off its form, and each summary of its doc running on with no
  ##       period.
  ##   Report each sentence of comment of Nim past two lines.
  let is_own = path.isProseOwn
  if syntax != Syntax.Nim:
    if is_own: return
    return checkArticles(path, comments(source, syntax).mapIt((it.line, it.text))).toFindings
  if not is_own: result = (checkArticles(path, source) & checkDocsUnverbed(path, source)).toFindings
  result.add checkSentencesUnfenced(path, source, is_own).toFindings
