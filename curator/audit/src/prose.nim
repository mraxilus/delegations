## Enforce telegraphic prose in comments, i.e. no articles (Article VI.5), in every kind whose
##   comments `comments.nim` reads, and verb opening each doc of Nim (VI.1).
##   Articles are found, reported and fixed in Nim by knoller (`articles.nim`): Nim source takes
##   its check whole, which reads comments as its fixer does; comments of every other syntax are
##   read here and passed to same check, so each kind reports in same words, with article
##   `toFinding` cites.
##   Verb of doc is read by knoller (`verbs.nim`) in Nim alone, since it places docs of Nim alone.
##   File of project whose prose stays in its own language is read by none of this
##     (`prose_own.nim`): word reading as English article is word of that language there, as `a`
##     of lojban joins two names as `or`, and VI.1 binds no doc there (`D1 a` on #1165).
##
##   Cost: label `A` (as in "Appendix `A`") is flagged unless written in backticks.
##   Cost: only English articles; other languages' articles pass.
##   Cost: doc of other kind, as `/** */` of TypeScript, is read by none; reading holds VI.1 there.

{.experimental: "strictFuncs".}

import std/sequtils
import ../../knoller/src/knoller
import ./[comments, findings, kinds, prose_own]



func checkProse*(path, source: string; syntax: Syntax): seq[Finding] =
  ## Report every comment line holding article, and each doc of Nim opening with no verb, outside
  ##   project keeping its own prose.
  if path.isProseOwn: return
  if syntax == Syntax.Nim:
    return (checkArticles(path, source) & checkDocsUnverbed(path, source)).toFindings
  checkArticles(path, comments(source, syntax).mapIt((it.line, it.text))).toFindings
