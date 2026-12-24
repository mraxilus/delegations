## Choose how counts are taken, by target, behind one interface.
##   |-----------------|------------------------------------------------------------------|
##   | Routine         | Does                                                             |
##   |-----------------|------------------------------------------------------------------|
##   | `startCounters` | starts to count, and says which counters rose under control      |
##   | `stopCounters`  | stops to count, once each tally that started them stops          |
##   | `readCounts`    | writes running count of each measure but time                    |
##   | `readCallers`   | names routines behind each count, where reader asked for them    |
##   | `numberTrace`   | numbers trace whose stacks are held                              |
##   | `quietly`       | runs work of tallier itself, of which nothing is counted         |
##   | `storing`       | does same for work that keeps memory                             |
##   | `quiet`         | does same for work that gives value                              |
##   | `unseen`        | lists work that no figure shows on target, or in engine of it    |
##   |-----------------|------------------------------------------------------------------|
##   Counts only rise, but for memory held, which falls as program gives it back.
##     Stretch of work is difference of two reads either way.
##   Cost: one thread alone starts and stops tallies, since readers are counted with no lock.

{.experimental: "strictFuncs".}

when defined(js):
  import ./counters_page
  export counters_page
elif defined(linux) and (defined(gcc) or defined(clang)):
  import ./counters_program
  export counters_program
else:
  import ./counters_absent
  export counters_absent
