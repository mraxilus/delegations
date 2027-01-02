## Hold list of delegates to groups that one issue tracks.
##   That issue shows each group in one place, and holds its shared issue as sub-issue (row 78 of
##       #1525, and COORDINATOR.md, Work that projects share).
##   `stop` of coordinator reads it where turn gives list with group, and refuses turn whose list
##       names group outside it.
##     Coordinator then attaches shared issue, or withdraws group that Architect did not add.
##     Turn that names no group skips this read.
##     Read that fails refuses nothing, since GitHub failed there, and not coordinator.
##   Cost: list with group waits for GitHub, 0.5 to 0.7 s over 6 reads (container, 2027-01-02).
##     Read of requests (`asksWaiting`) goes before it, each inside limit of its own.
##   Cost: group that ended and group with no row in list pass unread.
##   Cost: group whose line links no issue passes here, and `checkListDelegates` logs it.
##   Cost: link that spells address otherwise reports, as with `/` at its end or with `pull`.
##   Cost: table of that issue takes no check, as its purposes and its projects.

{.experimental: "strictFuncs".}

import std/strutils
import ./[checks, findings, github]


const
  NUMBER_GROUPS* = 2407  ## Hold number of issue that tracks each group, as COORDINATOR.md links it.
  QUERY_GROUPS = ".[].html_url"  ## Keep address of each sub-issue, by query of `jq`.


func checkGroupsTracked*(groups, tracked: openArray[string]): seq[Finding] =
  ## Report shared issue of each group that is no sub-issue of issue that tracks them all.
  ##   Link can lead to comment of that issue, so its part after `#` is set aside.
  for group in groups:
    let address = group.split('#')[0]
    if address in tracked: continue
    result.add finding(
      "",
      0,
      Check.GroupTracked,
      "Issue #" & $NUMBER_GROUPS & " holds shared issue of each group as sub-issue " &
        "(COORDINATOR.md, Work that projects share); got none for `" & address & "`.",
    )


proc groupsUntracked*(directory: string, groups: openArray[string]): seq[Finding] =
  ## Report each group that GitHub gives under no issue that tracks them all.
  if groups.len == 0: return
  let read = readPages(
    directory,
    ["repos/{owner}/{repo}/issues/" & $NUMBER_GROUPS & "/sub_issues?per_page=100"],
    QUERY_GROUPS,
  )
  if read.failure.len == 0: result = groups.checkGroupsTracked(read.pages[0].splitLines)
