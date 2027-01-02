## Hold tagged resources and their tags, and change them; `nif.nim` spells them as file.
##
##   Resource keeps each tag with gloss and confidence of suggestion it came from.
##     Tag person typed has neither, and confidence is missing too where model gave none.
##     Gloss is English that search reads (`search.nim`), as `wind` for `brife`.
##     Tag held already stays as it is where it is added again, its gloss and confidence too.
##       So suggestion never makes tag person typed look doubtful.
##       Cost: newer gloss and confidence of tag held are dropped; `untag`, then `tag`, takes them.
##   Resources sort by name, and tags keep order they were added.
##   Tag is stored as tanru, never as lujvo spelling.
##   Tanru is what tag is (`tags.nim`).
##   It stays readable if scoring of 4.12 ever prefers other spelling.
##   Name holds no tab, carriage return or line feed, and is otherwise any text: path, URL,
##       title.
##     So line `tagger` prints for resource still splits at tab.
##   Lookup by name is binary search.
##   Cost: shell tool reads and writes whole file per command.
##   `seq` and `string` serve it, which STYLE.md §4 admits for tool shell runs once.
##
##   `readIndexTab` reads file written before index took NIF (#1673), and nothing writes one.
##     Such file holds one header line, then one line per resource.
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


type  #  Define tag kept, resource, index, and outcome of reading index.
  TagKept* = object  ## Define tag resource keeps, and what suggestion it came from said of it.
    tag*: Tag  ## Hold tag.
    gloss*: string
      ## Hold English of suggestion for sense in which it tags; empty where person typed tag, or
      ##   where index file was written before it kept glosses.
    confidence*: Option[int]
      ## Hold confidence of suggestion, as whole percent (`suggestions.nim`); `none` where person
      ##   typed tag, or model gave none.

  Resource* = object  ## Define one tagged thing: name, and tags it keeps.
    name*: string  ## Hold name of resource, i.e. path, URL or title.
    kept*: seq[TagKept]  ## Hold tags in order added, none twice.

  Index* = object  ## Define every tagged resource, sorted by name.
    resources*: seq[Resource]  ## Hold resources, names distinct and sorted.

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


func tags*(resource: Resource): seq[Tag] = resource.kept.mapIt(it.tag)
  ## List tags resource keeps, in order.


func position(index: Index, name: string): int =
  ## Find where resource named `name` is, or would be inserted.
  index.resources.lowerBound(name, proc (one: Resource, key: string): int = cmp(one.name, key))


func resource*(index: Index, name: string): Option[Resource] =
  ## Find resource named `name`; `none` where index holds none.
  let at = index.position(name)
  if at < index.resources.len and index.resources[at].name == name: some(index.resources[at])
  else: none(Resource)


func countTags*(index: Index, name: string): int =
  ## Count tags resource named `name` keeps; 0 where index holds none, and with no copy of it.
  let at = index.position(name)
  if at < index.resources.len and index.resources[at].name == name: index.resources[at].kept.len
  else: 0



#[ Changing ]#

func addTagsKept*(index: var Index, name: string, kept: openArray[TagKept]) =
  ## Tag resource named `name` with each tag it lacks; resource is made where index holds none.
  ##   Tag it holds stays as it is, its gloss and confidence too.
  ##   No tag changes nothing, so no resource without tag is ever made, which reader would refuse.
  assert name.isNameValid, "Name should hold no tab or line break; got `" & name & "`."
  if kept.len == 0: return
  let at = index.position(name)
  if at == index.resources.len or index.resources[at].name != name:
    index.resources.insert(Resource(name: name), at)
  for one in kept:
    if index.resources[at].kept.allIt(it.tag != one.tag): index.resources[at].kept.add one


func addTags*(index: var Index, name: string, tags: openArray[Tag]) =
  ## Tag resource named `name` with each tag it lacks, as person who types it: with tag alone.
  index.addTagsKept(name, tags.mapIt(TagKept(tag: it)))


func removeTags*(index: var Index, name: string, tags: openArray[Tag]) =
  ## Remove each tag from resource named `name`; resource left with no tag is removed.
  let at = index.position(name)
  if at == index.resources.len or index.resources[at].name != name: return
  index.resources[at].kept.keepItIf(it.tag notin tags)
  if index.resources[at].kept.len == 0: index.resources.delete(at)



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
    if index.resources.len > 0 and index.resources[^1].name >= fields[0]:
      return refuse(n + 1, "Names should be distinct and sorted; got `" & fields[0] & "`.")
    var tags: seq[Tag]
    for text_tag in fields[1].splitWhitespace:
      let tag = text_tag.readTanru
      if tag.isNone:
        return refuse(n + 1, "Tag should be gismu of list joined by `+`; got `" & text_tag & "`.")
      tags.add tag.get
    if tags.len == 0:
      return refuse(n + 1, "Resource should hold at least one tag; got `" & fields[0] & "`.")
    index.addTags(fields[0], tags)
  Loaded(is_loaded: true, index: index)
