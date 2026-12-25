## sisku lo valsi .e lo se zukte ne'i le liste be lo se zukte poi `/` cu kalri ke'a to `#1245` toi
##   .i ro selci'a cu se cenba lo cmalu lerfu .e lo kunti ca lo nu sisku
##   .i le jvinu cu jdice le porsi
##
## ni'o le klesi be le nu mapti cu pamoi jdice le porsi be ro se facki
##   .i le klesi be le selci'a cu remoi jdice
##   .i le klani be lo kunti lerfu cu cimoi jdice
##   .i le stuzi be le pamoi lerfu poi mapti cu vomoi jdice
##   .i le klani be le selci'a cu mumoi jdice
##   .i le valsi cu xamoi jdice to `ranked` toi
##   .i pa nu mapti cu me `Exact` va'o lo nu le se sisku cu du le selci'a .a pa mulno valsi be ri
##   .i pa nu mapti cu me `Start` va'o lo nu le se sisku cu krasi pa valsi be le selci'a
##   .i pa nu mapti cu me `Letters` va'o lo nu ro lerfu be le se sisku cu zvati le selci'a ta'i le
##       porsi
##   .i le klesi be le nu mapti cu pamoi ki'u lo nu `come` cu facki zo klama sepi'o le glico valsi
##       pu lo valsi poi vasru lo lerfu po'o
##   .i lo kunti cu se jimte no da to `D1 a` pe `#1254` toi
##   .i le se jalge cu du lo nu lo valsi poi lo lerfu be ri cu darno cu culno le liste va'o lo nu
##       so'u valsi cu mapti
##
## ni'o lo cmene be lo se zukte cu pagbu le porsi pu lo glico valsi
##   .i se ki'u bo `explain` cu facki le se zukte po'u `Explain this sentence` pu zo ciksi
##   .i le se jalge cu ckini le cipra pe le liste be lo se zukte
##
## ni'o lo datnypau po'o cu mapti va'o lo nu le se sisku cu krasi pa valsi to `FIELDS_LETTERS` toi
##   .i ki'u bo pa se sisku be ci lerfu cu mapti so'i datnypau ta'i lo lerfu poi porsi
##   .i de'i `2026-12-08` `cme` cu mapti 837 le 5756 smuni pe le liste ta'i lo lerfu poi porsi
##   .i le se jalge cu du lo nu no datnypau cu mapti lo lerfu poi porsi

{.experimental: "strictFuncs".}

import std/[options, strutils]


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
  at == 0 or text[at-1] notin CHARACTERS_WORD


func isWordEnd(text: string, last: int): bool =
  ## jdice lo du'u pa valsi cu fanmo bu'u le stuzi `last`
  last + 1 == text.len or text[last+1] notin CHARACTERS_WORD


func lettered(letters, text: string): Option[(int, int)] =
  ## le traji cmalu nu ro lerfu be `letters` cu zvati `text` ta'i le porsi
  ##   .i `letters` cu vasru no kunti
  ##   .i dunda le stuzi be le pamoi lerfu .e le klani be lo kunti lerfu
  ##   .i ro krasi cu se troci
  ##   .i mi kanpe lo du'u le temci cu na zmadu lo pilji be le klani be `text` bei le klani be
  ##       `text`
  if letters.len == 0: return none((int, int))
  for first in 0..<text.len:
    if text[first] != letters[0]: continue
    var (at, k) = (first, 1)
    while k < letters.len and at + 1 < text.len:
      at += 1
      if text[at] == letters[k]: k += 1
    if k < letters.len: break
    let gaps = at - first + 1 - letters.len
    if result.isNone or gaps < result.get[1]: result = some((first, gaps))
    if gaps == 0: break


func matchedNormal(query, letters, text: string, field: Field): Option[Match] =
  ## le nu le se sisku `query` cu mapti le selci'a `text` poi pu se cenba fi `normal`
  ##   .i `letters` cu du `query` poi se vimcu lo kunti
  ##   .i lo kunti se sisku cu mapti ro selci'a ta'i `Start`
  ##   .i `continuesWith` cu se pilno ki'u lo nu `find` cu cupra pa jbini liste ro roi bu'u
  ##       `JavaScript`
  if query.len == 0: return some(Match(kind: Start, field: field, length: text.len))
  var at_start = none(int)
  for at in 0 .. text.len - query.len:
    if text[at] != query[0] or not text.isWordStart(at) or not text.continuesWith(query, at):
      continue
    if text.isWordEnd(at + query.len - 1):
      return some(Match(kind: Exact, field: field, at: at, length: text.len))
    if at_start.isNone: at_start = some(at)
  if at_start.isSome:
    return some(Match(kind: Start, field: field, at: at_start.get, length: text.len))
  if field notin FIELDS_LETTERS: return
  let found = letters.lettered(text)
  if found.isSome:
    result = some(Match(kind: Letters, field: field, gaps: found.get[1], at: found.get[0],
        length: text.len))


func matched*(query, text: string, field: Field): Option[Match] =
  ## le nu le se sisku `query` cu mapti le selci'a `text` poi cmima le klesi `field`
  ##   .i ro re selci'a cu se cenba fi `normal` pu lo nu mapti
  let query = query.normal
  matchedNormal(query, query.replace(" ", ""), text.normal, field)


func `<`*(a, b: Match): bool =
  ## jdice lo du'u `a` cu zmadu `b` lo ka vajni
  ##   .i le klesi cu pamoi
  ##   .i le selci'a cu remoi
  ##   .i le klani be lo kunti lerfu cu cimoi
  ##   .i le stuzi be le pamoi lerfu poi mapti cu vomoi
  ##   .i le klani be le selci'a cu mumoi
  (a.kind, a.field, a.gaps, a.at, a.length) < (b.kind, b.field, b.gaps, b.at, b.length)



#[ ni'o ni'o ni'o le nu sisku lo valsi ]#

func toEntry*(word, gloss, definition: string): Entry =
  ## pa valsi pe le liste ta'i lo selci'a poi se cenba fi `normal` pa roi
  Entry(word: word.normal, gloss: gloss.normal, definition: definition.normal)


func best(query, letters: string, entry: Entry): Option[Match] =
  ## le traji vajni nu le se sisku poi pu se cenba fi `normal` cu mapti pa selci'a be le valsi
  ##   .i ro selci'a cu se benji `matchedNormal` ki'u lo nu pa liste be lo selci'a cu fukpi ro
  ##       selci'a bu'u `JavaScript` to le se zbasu be `nim js` noi mi tcidu ke'a toi
  ##   .i pa selci'a cu basti le pu se facki va'o lo nu le klesi be le nu mapti cu zmadu po'o
  ##   .i ki'u bo ro selci'a cu porsi ta'i le ni vajni to `Field` toi
  ##   .i se ki'u bo pa `Exact` cu mulno le nu sisku
  result = matchedNormal(query, letters, entry.word, Lojban)
  if result.isSome and result.get.kind == Exact: return
  template improved(text: string, field: Field) =
    ## basti le se facki va'o lo nu le selci'a `text` cu zmadu lo ka mapti
    let found = matchedNormal(query, letters, text, field)
    if found.isSome and (result.isNone or found.get.kind < result.get.kind): result = found
  improved(entry.gloss, Gloss)
  if result.isSome and result.get.kind == Exact: return
  improved(entry.definition, Definition)


func isBefore(entries: openArray[Entry], at: int, found: Match, other: (int, Match)): bool =
  ## jdice lo du'u le valsi `at` cu lidne `other` ta'i lo ni vajni .e le valsi .e le stuzi
  ##   .i lo valsi cu se karbi ne'i `entries` ki'u lo nu pa liste be re valsi cu fukpi ri bu'u
  ##       `JavaScript`
  if found < other[1]: return true
  if other[1] < found: return false
  if entries[at].word != entries[other[0]].word:
    return entries[at].word < entries[other[0]].word
  at < other[0]


func ranked*(query: string, entries: openArray[Entry], most: int): seq[(int, Match)] =
  ## ro valsi poi le se sisku cu mapti ke'a ta'i le porsi be lo ni vajni
  ##   .i le klani be le se facki cu na zmadu `most`
  ##   .i lo kunti se sisku cu facki no valsi
  ##   .i pa valsi poi mintu le ni vajni cu porsi ja'i le lerfu
  ##   .i ro se facki cu se jmina le liste ta'i le porsi
  ##   .i pa nu jmina cu karbi lo se facki poi zvati le liste
  ##   .i pa valsi poi na lidne le romoi be le mulno liste cu se vimcu pu ro nu fukpi
  ##   .i mi kanpe lo du'u le temci be ro valsi cu sumji le temci be `best` ku le klani be `most`
  ##   .i no valsi cu se fukpi to le se zbasu be `nim js` noi mi tcidu ke'a toi
  let query = query.normal
  if query.len == 0 or most <= 0: return
  let letters = query.replace(" ", "")
  for k in 0..<entries.len:
    let found = best(query, letters, entries[k])
    if found.isNone: continue
    if result.len == most:
      if not entries.isBefore(k, found.get, result[^1]): continue
      result.setLen most - 1
    var at = result.len
    while at > 0 and entries.isBefore(k, found.get, result[at-1]): at -= 1
    result.insert((k, found.get), at)
