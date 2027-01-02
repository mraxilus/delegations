## Read pages of GitHub through program `gh`, side by side, inside one limit of time.
##   Hooks wait for them, so each page takes program of its own, and network is waited for once.
##   Read that fails gives no page and says why, since page that is missing can hold answer.
##   Cost: each address is of repository of directory, whose remote fills `{owner}/{repo}`.

{.experimental: "strictFuncs".}

import std/[monotimes, os, osproc, strutils, tempfiles, times]


type Pages* = object  ## Define pages that one read gave, or why none came.
  pages*: seq[string]  ## List text of each page, in order of its address.
  failure*: string  ## Hold what GitHub said where read failed; empty where it gave pages.


const MILLISECONDS_READ* = 10_000
  ## Bound wait for all pages: slowest of 12 reads took 1.1 s, and lost network never answers.


proc readPages*(
  directory: string; addresses: openArray[string]; query: string; milliseconds = MILLISECONDS_READ
): Pages =
  ## Read what `gh api` prints for each address, by query of `jq`.
  ##   Each prints to file, since pipe that nobody reads yet would hold its program.
  let opened = getMonoTime()
  var runs: seq[tuple[process: Process, path: string]]
  try:
    for address in addresses:
      let (written, path) = createTempFile("koch_", "_page")
      written.close
      runs.add (startProcess(
        "cd " & directory.quoteShell & " && exec gh api " & address.quoteShell & " --jq " &
          query.quoteShell & " > " & path.quoteShell & " 2>&1",
        options = {poEvalCommand, poParentStreams},
      ), path)
  except OSError, IOError: result.failure = "no program: " & getCurrentExceptionMsg()

  # Take each page whole, and keep first failure.
  for (process, path) in runs:
    let
      left = milliseconds - int((getMonoTime() - opened).inMilliseconds)
      code = process.waitForExit(max(1, left))
    process.close
    try:
      let page = readFile(path)
      removeFile(path)
      if code == 0: result.pages.add page
      elif result.failure.len == 0:
        result.failure = "exit " & $code & " of `gh`: " & page.strip.splitLines[0]
    except OSError, IOError:
      if result.failure.len == 0: result.failure = "no page: " & getCurrentExceptionMsg()
  if result.failure.len > 0: result.pages = @[]
