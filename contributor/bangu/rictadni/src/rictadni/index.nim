## Hold tagged entities and their tags, and change them; `nif.nim` spells them as file.
##
##   Entity keeps each tag with confidence of suggestion it came from.
##     Tag person typed has none, and so has suggestion whose model gave none.
##     Tag held already stays as it is where it is added again, its confidence too.
##       So suggestion never makes tag person typed look doubtful.
##       Cost: newer confidence of tag held is dropped; `untag`, then `tag`, takes it.
##   Entities sort by name, and tags keep order they were added.
##   Tag is stored as tanru, never as lujvo spelling.
##   Tanru is what tag is (`tags.nim`).
##   It stays readable if scoring of 4.12 ever prefers other spelling.
##   Name holds no tab, carriage return or line feed, and is otherwise any text: path, URL,
##       title.
##     So line `tagger` prints for entity still splits at tab.
##   Lookup by name is binary search.
##   Cost: shell tool reads and writes whole file per command.
##   `seq` and `string` serve it, which STYLE.md §4 admits for tool shell runs once.
##
##   `readIndexTab` reads file written before index took NIF (#1673), and nothing writes one.
##     Such file holds one header line, then one line per entity.
##     Each such line is name, tab, then each tag as tanru (`datni+vreji`), space apart.
##
##       `rictadni index 1`,
##       `notes/plan.md<TAB>notci datni+vreji`.
##
##     Header names project, under its name before `rictadni` too (`HEADERS_INDEX_TAB`, #946).
##     Reader refuses whole file at first bad line, naming line and text, rather than keep part:
##       writer that kept part would drop rest of index on next write.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils]

import ./tags


type  #  Define tag kept, entity, index, and outcome of reading index.
  TagKept* = object  ## Define tag entity keeps, and how sure suggestion it came from was.
    tag*: Tag  ## Hold tag.
    confidence*: Option[int]
      ## Hold confidence of suggestion, as whole percent (`suggestions.nim`); `none` where person
      ##   typed tag, or model gave none.

  Entity* = object  ## Define one tagged thing: name, and tags it keeps.
    name*: string  ## Hold name of thing, i.e. path, URL or title.
    kept*: seq[TagKept]  ## Hold tags in order added, none twice.

  Index* = object  ## Define every tagged entity, sorted by name.
    entities*: seq[Entity]  ## Hold entities, names distinct and sorted.

  Loaded* = object  ## Define outcome of reading index file.
    case is_loaded*: bool
    of true:
      index*: Index  ## Hold index file holds.
    of false:
      line*: Option[int]
        ## Hold line, counted from one, reader refused; `none` where text is NIF, whose reader
        ##   names no line.
      problem*: string  ## Tell what is wrong, ending in offending text.

const  #  Fix first lines of index file before NIF, and characters that no name holds.
  HEADERS_INDEX_TAB* = ["rictadni index 1", "lojban_tagger index 1"]
    ## Hold first lines `readIndexTab` takes: one of `rictadni`, and one before rename (#946).
  CHARACTERS_FORBIDDEN* = {'\t', '\r', '\n'}  ## Hold characters name may not hold.


func isNameValid*(name: string): bool =
  ## Test name is nonempty and holds no tab, carriage return or line feed.
  name.len > 0 and not name.anyIt(it in CHARACTERS_FORBIDDEN)


func tags*(entity: Entity): seq[Tag] = entity.kept.mapIt(it.tag)
  ## List tags entity keeps, in order.


func position(index: Index, name: string): int =
  ## Find where entity named `name` is, or would be inserted.
  index.entities.lowerBound(name, proc (entity: Entity, key: string): int = cmp(entity.name, key))


func entity*(index: Index, name: string): Option[Entity] =
  ## Find entity named `name`; `none` where index holds none.
  let at = index.position(name)
  if at < index.entities.len and index.entities[at].name == name: some(index.entities[at])
  else: none(Entity)


func countTags*(index: Index, name: string): int =
  ## Count tags entity named `name` keeps; 0 where index holds none, and with no copy of it.
  let at = index.position(name)
  if at < index.entities.len and index.entities[at].name == name: index.entities[at].kept.len
  else: 0



#[ Changing ]#

func addTagsKept*(index: var Index, name: string, kept: openArray[TagKept]) =
  ## Tag entity named `name` with each tag it lacks; entity is made where index holds none.
  ##   Tag it holds stays as it is, its confidence too.
  ##   No tag changes nothing, so no entity without tag is ever made, which reader would refuse.
  assert name.isNameValid, "Name should hold no tab or line break; got `" & name & "`."
  if kept.len == 0: return
  let at = index.position(name)
  if at == index.entities.len or index.entities[at].name != name:
    index.entities.insert(Entity(name: name), at)
  for one in kept:
    if index.entities[at].kept.allIt(it.tag != one.tag): index.entities[at].kept.add one


func addTags*(index: var Index, name: string, tags: openArray[Tag]) =
  ## Tag entity named `name` with each tag it lacks, as person who types it: with no confidence.
  index.addTagsKept(name, tags.mapIt(TagKept(tag: it)))


func removeTags*(index: var Index, name: string, tags: openArray[Tag]) =
  ## Remove each tag from entity named `name`; entity left with no tag is removed.
  let at = index.position(name)
  if at == index.entities.len or index.entities[at].name != name: return
  index.entities[at].kept.keepItIf(it.tag notin tags)
  if index.entities[at].kept.len == 0: index.entities.delete(at)



#[ Text Before NIF ]#

func refuse(line: int, problem: string): Loaded =
  ## Build outcome of text refused at line, counted from one.
  Loaded(is_loaded: false, line: some(line), problem: problem)


func readIndexTab*(text: string): Loaded =
  ## Read file text of form before NIF as index; refuse at first bad line.
  ##   `readIndex` of `nif.nim` calls it for text of such header alone, and refuses each other.
  let lines = text.splitLines
  assert lines[0] in HEADERS_INDEX_TAB, "Header should be of form before NIF; got `" & lines[0] &
      "`."
  var index: Index
  for n in 1..<lines.len:
    let line = lines[n]
    if line.len == 0 and n == lines.high: break
    let fields = line.split('\t')
    if fields.len != 2 or not fields[0].isNameValid:
      return refuse(n + 1, "Line should hold name, tab, then tags; got `" & line & "`.")
    if index.entities.len > 0 and index.entities[^1].name >= fields[0]:
      return refuse(n + 1, "Names should be distinct and sorted; got `" & fields[0] & "`.")
    var tags: seq[Tag]
    for text_tag in fields[1].splitWhitespace:
      let tag = text_tag.readTanru
      if tag.isNone:
        return refuse(n + 1, "Tag should be gismu of list joined by `+`; got `" & text_tag & "`.")
      tags.add tag.get
    if tags.len == 0:
      return refuse(n + 1, "Entity should hold at least one tag; got `" & fields[0] & "`.")
    index.addTags(fields[0], tags)
  Loaded(is_loaded: true, index: index)
