## sisku lo valsi .e lo se zukte ne'i le liste be lo se zukte poi `/` cu kalri ke'a to `#1245` toi
##   .i ro selci'a cu se cenba lo cmalu lerfu .e lo kunti ca lo nu sisku
##   .i le jvinu cu jdice le porsi
##
## ni'o le klesi be le nu mapti cu pamoi jdice le porsi be ro se facki
##   .i le klesi be le selci'a cu remoi jdice
##   .i le klani be lo kunti lerfu cu cimoi jdice
##   .i pa nu mapti cu me `Exact` va'o lo nu le se sisku cu du le selci'a .a pa mulno valsi be ri
##   .i pa nu mapti cu me `Start` va'o lo nu le se sisku cu krasi pa valsi be le selci'a
##   .i pa nu mapti cu me `Letters` va'o lo nu ro lerfu be le se sisku cu zvati le selci'a ta'i le
##       porsi
##   .i le klesi be le nu mapti cu pamoi ki'u lo nu `come` cu facki zo klama sepi'o le glico valsi
##       pu lo valsi poi vasru lo lerfu po'o
##
## ni'o lo cmene be lo se zukte cu pagbu le porsi pu lo glico valsi
##   .i se ki'u bo `explain` cu facki le se zukte po'u `Explain this sentence` pu zo ciksi
##   .i le se jalge cu ckini le cipra pe le liste be lo se zukte
##
## ni'o lo datnypau po'o cu mapti va'o lo nu le se sisku cu krasi pa valsi to `FIELDS_LETTERS` toi
##   .i ki'u bo pa se sisku be ci lerfu cu mapti so'i datnypau ta'i lo lerfu poi porsi
##   .i le se jalge cu du lo nu no datnypau cu mapti lo lerfu poi porsi

{.experimental: "strictFuncs".}

import std/[algorithm, options, strutils]


type  # lo klesi be lo nu mapti
  Kind* = enum  ## le klesi be le nu le se sisku cu mapti pa selci'a ta'i le porsi be lo ni vajni
    Exact, Start, Letters

  Field* = enum  ## le klesi be le selci'a poi le se sisku cu mapti ke'a ta'i lo ni vajni
    Lojban, Command, Gloss, Definition

  Match* = object  ## pa nu le se sisku cu mapti pa selci'a
    kind*: Kind
    field*: Field
    gaps*: int  ## le klani be lo lerfu poi zvati lo jbini be lo lerfu poi mapti
    at*: int  ## le stuzi be le pamoi lerfu poi mapti
    length*: int  ## le klani be lo lerfu pe le selci'a

  Entry* = object  ## pa valsi pe le liste .e le glico valsi .e le smuni be ri ta'i lo cmalu lerfu
    word*: string
    gloss*: string
    definition*: string


const  # lo stodi pe lo nu sisku
  FIELDS_LETTERS = {Field.Lojban, Field.Command, Field.Gloss}
    ## lo selci'a poi ka'e mapti ta'i lo lerfu poi porsi
    ##   .i lo datnypau cu na cmima ki'u le se ciska pe le krasi be le datnyvei
  CHARACTERS_WORD = strutils.Letters + Digits + {'\''}
    ## lo lerfu poi pagbu pa valsi
    ##   .i lo cmene be `strutils` cu sarcu ki'u lo nu `Letters` cu cmene re dacti



#[ ni'o ni'o ni'o lo nu mapti ]#

func normal*(text: string): string =
  ## galfi le selci'a lo cmalu lerfu gi'e vimcu `.` .e `,` .e lo kunti pe le krasi .e le fanmo
  ##   .i re kunti cu binxo pa kunti
  for character in text.strip.toLowerAscii:
    if character in {'.', ','}: continue
    if character in Whitespace and (result.len == 0 or result[^1] == ' '): continue
    result.add(if character in Whitespace: ' ' else: character)
  result.removeSuffix(' ')


func isWordStart(text: string, at: int): bool =
  ## jdice lo du'u pa valsi cu krasi bu'u le stuzi `at`
  at == 0 or text[at - 1] notin CHARACTERS_WORD


func isWordEnd(text: string, last: int): bool =
  ## jdice lo du'u pa valsi cu fanmo bu'u le stuzi `last`
  last + 1 == text.len or text[last + 1] notin CHARACTERS_WORD


func lettered(query, text: string): Option[(int, int)] =
  ## le traji cmalu nu ro lerfu be `query` cu zvati `text` ta'i le porsi
  ##   .i dunda le stuzi be le pamoi lerfu .e le klani be lo kunti lerfu
  ##   .i ro krasi cu se troci
  ##   .i le temci cu na zmadu lo pilji be le klani be `text` bei le klani be `text`
  let letters = query.replace(" ", "")
  if letters.len == 0: return none((int, int))
  for first in 0 ..< text.len:
    if text[first] != letters[0]: continue
    var (at, k) = (first, 1)
    while k < letters.len and at + 1 < text.len:
      at += 1
      if text[at] == letters[k]: k += 1
    if k < letters.len: break
    let gaps = at - first + 1 - letters.len
    if result.isNone or gaps < result.get[1]: result = some((first, gaps))


func matchedNormal(query, text: string, field: Field): Option[Match] =
  ## le nu le se sisku `query` cu mapti le selci'a `text` poi pu se cenba fi `normal`
  ##   .i lo kunti se sisku cu mapti ro selci'a ta'i `Start`
  if query.len == 0: return some(Match(kind: Start, field: field, length: text.len))
  var at = text.find(query)
  while at >= 0:
    let last = at + query.len - 1
    if text.isWordStart(at):
      let kind = if text.isWordEnd(last): Exact else: Start
      if result.isNone or kind < result.get.kind:
        result = some(Match(kind: kind, field: field, at: at, length: text.len))
    at = text.find(query, at + 1)
  if result.isSome or field notin FIELDS_LETTERS: return
  let found = query.lettered(text)
  if found.isSome:
    result = some(Match(kind: Letters, field: field, gaps: found.get[1], at: found.get[0],
        length: text.len))


func matched*(query, text: string, field: Field): Option[Match] =
  ## le nu le se sisku `query` cu mapti le selci'a `text` poi cmima le klesi `field`
  ##   .i ro re selci'a cu se cenba fi `normal` pu lo nu mapti
  matchedNormal(query.normal, text.normal, field)


func `<`*(a, b: Match): bool =
  ## jdice lo du'u `a` cu zmadu `b` lo ka vajni
  ##   .i le klesi cu pamoi
  ##   .i le selci'a cu remoi
  ##   .i le klani be lo kunti lerfu cu cimoi
  (a.kind, a.field, a.gaps, a.at, a.length) < (b.kind, b.field, b.gaps, b.at, b.length)



#[ ni'o ni'o ni'o le nu sisku lo valsi ]#

func toEntry*(word, gloss, definition: string): Entry =
  ## pa valsi pe le liste ta'i lo selci'a poi se cenba fi `normal` pa roi
  Entry(word: word.normal, gloss: gloss.normal, definition: definition.normal)


func best(query: string, entry: Entry): Option[Match] =
  ## le traji vajni nu le se sisku poi pu se cenba fi `normal` cu mapti pa selci'a be le valsi
  for (text, field) in [(entry.word, Lojban), (entry.gloss, Gloss),
      (entry.definition, Definition)]:
    if text.len == 0: continue
    let found = matchedNormal(query, text, field)
    if found.isSome and (result.isNone or found.get < result.get): result = found


func ranked*(query: string, entries: openArray[Entry], most: int): seq[(int, Match)] =
  ## ro valsi poi le se sisku cu mapti ke'a ta'i le porsi be lo ni vajni
  ##   .i le klani be le se facki cu na zmadu `most`
  ##   .i lo kunti se sisku cu facki no valsi
  ##   .i pa valsi poi mintu le ni vajni cu porsi ja'i le lerfu

  # facki ro valsi poi mapti .e le ni vajni be ri
  let query = query.normal
  if query.len == 0: return
  var keyed: seq[(Kind, Field, int, int, int, string, int)]
  for k, entry in entries:
    let found = query.best(entry)
    if found.isNone: continue
    let m = found.get
    keyed.add (m.kind, m.field, m.gaps, m.at, m.length, entry.word, k)

  # porsi le se facki ta'i lo ni vajni
  keyed.sort
  for key in keyed[0 ..< min(keyed.len, most)]:
    result.add (key[6], Match(kind: key[0], field: key[1], gaps: key[2], at: key[3],
        length: key[4]))
