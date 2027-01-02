## Keep text in browser from one visit to next, and give it to person as file.
##   Original: `app/files_page.nim` of `rictadni` (II.9), which no package gives.
##
##   |-----------------------------------|----------------------------------------------------|
##   | Page stands                       | Route of file                                      |
##   |-----------------------------------|----------------------------------------------------|
##   | alone in browser                  | link with `download`, which this module clicks     |
##   | in frame of claude.ai             | `downloads` of host, since frame may start no file |
##   | in such frame without `downloads` | none, so page says that it was not saved           |
##   |-----------------------------------|----------------------------------------------------|
##
##   Storage can refuse, as in private window, and page then forgets text at its end.
##   Cost: two pages of one browser share text, and last one that writes it wins.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi]


proc stored*(key: cstring): cstring {.importjs:
  "((key) => { try { return localStorage.getItem(key) || ''; } catch { return ''; } })(#)".}
  ## Read text that browser keeps; empty where it keeps none, or refuses.
proc store*(key, text: cstring): bool {.importjs: """((key, text) => {
  try { localStorage.setItem(key, text); return true; } catch { return false; }
})(#, #)""".}
  ## Keep text in browser; false where browser refuses.
proc giveFile*(name, text: cstring): Future[cstring] {.importjs: """(async (name, text) => {
  const data = new Blob([text], {type: 'text/plain'});
  if (window.claude && window.claude.use) {
    try {
      const host = await window.claude.use('downloads');
      await host.save({filename: name, data});
      return 'given';
    } catch (error) { return error && error.code === 'declined' ? 'declined' : 'failed'; }
  }
  const link = document.createElement('a');
  link.download = name;
  link.href = URL.createObjectURL(data);
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 60000);
  return 'given';
})(#, #)""".}
  ## Give text to person as file, and say what came of it: `given`, `declined` or `failed`.
  ##   Browser reads address of link after click, so address lives one minute longer.
proc readText*(file: JsObject): Future[cstring] {.importjs: "#.text()".}
  ## Read file that person chose.
