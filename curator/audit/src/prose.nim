## Enforce telegraphic prose in comments, i.e. no articles (Article VI.5), in every kind whose
##   comments `comments.nim` reads; and in Nim, verb opening each doc (VI.1), form of each comment
##   (VI.10) and period closing summary of each doc (VI.1).
##   Articles are found, reported and fixed in Nim by knoller (`articles.nim`): Nim source takes
##   its check whole, which reads comments as its fixer does; comments of every other syntax are
##   read here and passed to same check, so each kind reports in same words, with article
##   `toFinding` cites.
##   Verb of doc is read by knoller (`verbs.nim`) in Nim alone, since it places docs of Nim alone.
##   Form of comment and summary of doc are read by knoller (`claims.nim`, `outlines.nim`) in Nim
##     alone, off fenced lines, as `koch fix` reads them. Both join ahead of rest of step 4 of
##     issue #443, as Architect ruled (`D1 a` there); outline of doc (VI.2), which
##     `checkOutlines` reports beside summary, waits with that step.
##     Step 4 runs `checkFormatting` of tree, which reads both rules and fence; it drops
##       `checkSentences` then, or each finding of both reports twice.
##   File of project whose prose stays in its own language is read by none of this but backticks
##     of Nim comment (`prose_own.nim`): word reading as English article is word of that language
##     there, as `a` of lojban joins two names as `or`; VI.1 binds no doc there (`D1 a` on
##     issue #1165), and its own language decides capitals and periods (VI.10), while backticks
##     bind it as every comment.
##     Outline reads its comments by indent alone there (`should_read_sentences`, `D3 a` of #1235),
##         so it reads no summary of doc either.
##
##   Cost: label `A` (as in "Appendix `A`") is flagged unless written in backticks.
##   Cost: only English articles; other languages' articles pass.
##   Cost: doc of other kind, as `/** */` of TypeScript, is read by none; reading holds VI.1 there.
##   File whose fence fix cannot read takes neither check of form: it reports fence alone, as
##     `koch fix` and knoller do (`checkFence`), so broken fence hides no comment from check.

{.experimental: "strictFuncs".}

import std/sequtils
import ../../knoller/src/knoller
import ./[comments, findings, kinds, prose_own]



func checkSentences(path, source: string; is_own: bool): seq[Report] =
  ## Report each claim of comment off its form (VI.10), and each summary of doc running on with no
  ##     period (VI.1), off fenced lines; backticks alone where comments keep their own language,
  ##     whose outline reads indent alone and no summary (`should_read_sentences`).
  ##   Fence fix cannot read is reported in their place.
  let fence = source.fence
  if fence.fault >= 0: return checkFence(path, fence)
  let
    view = source.masked(fence)
    claims = if is_own: checkBackticks(path, view) else: checkClaims(path, view)
    summaries = checkOutlines(path, view, should_read_sentences = not is_own).filterIt(
      it.rule == Rule.SummaryDoc
    )
  (claims & summaries).filterIt(it.line - 1 notin fence.lines)


func checkProse*(path, source: string; syntax: Syntax): seq[Finding] =
  ## Report every comment line holding article, and each doc of Nim opening with no verb, outside
  ##   project keeping its own prose; and each comment of Nim off its form, and each summary of its
  ##   doc running on with no period.
  let is_own = path.isProseOwn
  if syntax != Syntax.Nim:
    if is_own: return
    return checkArticles(path, comments(source, syntax).mapIt((it.line, it.text))).toFindings
  if not is_own: result = (checkArticles(path, source) & checkDocsUnverbed(path, source)).toFindings
  result.add checkSentences(path, source, is_own).toFindings
