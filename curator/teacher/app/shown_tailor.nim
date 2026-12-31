## Give words of page in form of tailor, which reads text and lines in each language at once.
##   Table of page stays one place that holds them (Article XIII.1), so tailor takes copy.
##   Page imports modules of tailor one by one, since its umbrella exports `Message` and `Language`,
##       and page has own ones.

{.experimental: "strictFuncs".}

import std/strutils

from pkg/tailor/words as spoken import nil

import ./shown


func toSpoken*(language: Language): spoken.Language = parseEnum[spoken.Language]($language)
  ## Give language as tailor names it; both take tag that browser knows.


func toWords*(message: Message): spoken.Words =
  ## Give words of message in each language, so that line can use each of them.
  ##   Language that page lacks gives empty cell, which tailor passes over.
  for language in Language:
    result[language.toSpoken] = message.words(language, is_false = false)
