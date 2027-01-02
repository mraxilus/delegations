## Choose importers whose probes read what branch changed, and build them beside other tree (#2310).
##   Importer pins commit of project that it imports, so its own counts never see branch of it.
##     Here each search path into pinned clone gives way to same project in tree that caller names.
##       Cost: importer can fail to build so, and then gives no count.
##         `check-package` holds modules of most importers so, and never their probes.
##     Every project of this repository gives way at once, since one can import other one.
##     Package of other repository stays as importer pins it.
##   Pin of importer is never side of comparison (ruling on #2310D1).
##     Importer that lags would else answer for each version between its pin and `main`.
##   Importer counts only where its probes read changed file, since others count same work twice.
##     Files are read by text from `tests/probes.nim` on, along imports and literal `staticRead`.
##     Module that branch removes or renames counts where importer names it still.
##       Importer then fails to build beside branch, and run says so.
##     Cost: path that macro or expression builds is unread, so importer can be left out falsely.
##   Project that imports other one by path stands in plan already, so it is none here (`plan.nim`).

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, sugar, tables]
import ../../knoller/src/knoller
import ./[imports, layout, projects, tree]


const  #  Spell files and options that build of probes reads.
  FILE_CONFIG = "nim.cfg"  ## Name configuration that compiler reads in each folder above program.
  PREFIX_PACKAGE = "pkg/"  ## Spell opening by which import asks for package alone.
  OPTION_LEAVE = "--excludePath:"
    ## Spell option that drops search path which configuration gave.
    ##   Compiler takes path of configuration before path of command line, so adding is not enough.
  OPTION_TAKE = "--path:"  ## Spell option that adds search path.

type Swap* = object  ## Define search path into pinned clone, and what stands in for it in tree.
  pinned*: string  ## Locate folder in clone, repository-relative.
  beside*: string  ## Locate same folder of same project in tree, repository-relative.


func configsProbes(importer: string): seq[string] =
  ## List each configuration that compiler reads for probes of project, nearest to root first.
  var folder = importer
  result.add folder & "/" & FILE_CONFIG
  for part in PATH_PROBES.split('/')[0..^2]:
    folder.add "/" & part
    result.add folder & "/" & FILE_CONFIG
  result.add importer & "/" & PATH_PROBES & ".cfg"


func projectReached(path: string): tuple[name, rest: string] =
  ## Read project whose folder path reaches, and what follows that folder; empty where none is.
  ##   Folder is any that can hold project, since clone holds it where it stood at pinned commit.
  let parts = (path & "/").split('/')
  for i in 0..parts.high:
    let directory = parts[i..^1].directoryProject
    if directory.len == 0: continue
    return (directory.nameProject, parts[i+directory.count('/')+1 .. ^2].join("/"))


func swaps*(
  configs: openArray[tuple[path, content: string]], importer: string, directories: openArray[string]
): seq[Swap] =
  ## Read each search path that reaches clone of other project, and same folder of it in tree.
  ##   Path that reaches project which tree holds no more keeps its clone.
  for (path, content) in configs:
    for one in content.searches:
      if one.target.len == 0 or one.target[0] in {'$', '/'}: continue
      let
        pinned = resolve(path.parentDir, one.target)
        (name, rest) = pinned[min(importer.len, pinned.len)..^1].projectReached
      if name.len == 0 or not pinned.startsWith(importer & "/"): continue
      for directory in directories:
        if directory.nameProject != name or directory == importer: continue
        result.add Swap(pinned: pinned, beside: [directory, rest].join("/").strip(chars = {'/'}))


func configs(tree: Table[string, string], importer: string): seq[tuple[path, content: string]] =
  ## Read each configuration of probes that tree holds.
  for path in importer.configsProbes:
    if path in tree: result.add (path, tree[path])


func filesProbes(
  tree: Table[string, string]; importer: string; swapped: openArray[Swap];
  changed: openArray[string]
): seq[string] =
  ## List each file that build of probes of project reads, with swaps in place.
  ##   File stands in tree, or branch changed it, as one that it removed.
  let extension = EXTENSIONS[Dialect.Module]
  var folders = swapped.mapIt(it.beside)
  for (path, content) in tree.configs(importer):
    for one in content.searches: folders.add resolve(path.parentDir, one.target)
  result = @[importer & "/" & PATH_PROBES]
  var k = 0
  while k < result.len:
    let
      path = result[k]
      source = tree.getOrDefault(path)
    inc k
    if not path.endsWith(extension): continue
    for file in source.filesRead:
      let read = resolve(path.parentDir, file)
      if (read in tree or read in changed) and read notin result: result.add read
    for one in source.imports:
      let target = one.target.dup(removePrefix(PREFIX_PACKAGE), removeSuffix(extension))
      for folder in @[path.parentDir] & folders:
        let module = resolve(folder, target) & extension
        if module notin tree and module notin changed: continue
        if module notin result: result.add module
        break


func importersReached*(tree: Tree; changed, projects: openArray[string]): seq[string] =
  ## Name each project whose probes read changed file of project that it pins, in order of tree.
  ##   Projects are those whose change counts, as one that command line names.
  let
    directories = tree.directoriesProject
    files = tree.mapIt((it.path, it.content)).toTable
  for importer in directories:
    if importer & "/" & PATH_PROBES notin files: continue
    let
      swapped = swaps(files.configs(importer), importer, directories)
      pinned = swapped.mapIt((it.beside & "/").split('/').directoryProject)
    if swapped.len == 0: continue
    for path in files.filesProbes(importer, swapped, changed):
      let project = path.split('/').directoryProject
      if path in changed and project in projects and project in pinned:
        result.add importer
        break


func optionsSwap*(pinned, beside: string): seq[string] =
  ## Write options of compiler that take folder beside in place of pinned one, each path absolute.
  @[OPTION_LEAVE & pinned, OPTION_TAKE & beside]


proc swapsBuilt*(root, importer: string; directories: openArray[string]): seq[Swap] =
  ## Read swaps of importer in tree at root from configuration as it stands on disk.
  ##   Atlas writes its own section there as it restores, so commit of importer can lack it.
  let configs = importer.configsProbes.filterIt(fileExists(root / it)).mapIt(
    (path: it, content: readFile(root / it)))
  swaps(configs, importer, directories)


proc flagsBeside*(root, importer, beside: string): string =
  ## Write options of compiler that build probes of project in tree at root beside other tree.
  let directories = beside.listPaths.mapIt(Entry(path: it)).directoriesProject
  swapsBuilt(root, importer, directories).mapIt(
    optionsSwap(root.absolutePath / it.pinned, beside.absolutePath / it.beside))
    .concat.mapIt(it.quoteShell).join(" ")
