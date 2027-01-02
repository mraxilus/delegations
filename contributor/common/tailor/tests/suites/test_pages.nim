## Hold text that browser keeps, over storage that stands in for that of browser.
##   Drive of editor holds rest of module, as file, second tab and host, by real events.

{.experimental: "strictFuncs".}

import std/unittest

when defined(js):
  import std/[jsffi, strutils]

  import ../../src/tailor, ../../src/tailor/pages
  import ./lamps


  const  #  Hold key of storage, and keys of new person, of which one came later.
    KEY_TEXT = cstring("lamp")
    KEYS_FIRST = [
      initKey("Alt+G", Setting.Glow, [initThing(FLIP)]),
      initKey("Alt+H", Setting.Glow, [initThing(FLIP)], since = 1),
    ]
    TEXT_FIRST = "(.nif27)\n(lamp 1\n  (glow on)\n)\n"  #  Hold text of new person.


  proc standStorage(is_refusing: bool): JsObject {.importjs: """((is_refusing) => {
    const held = new Map();
    const refuse = () => { if (is_refusing) throw new Error('refused'); };
    const storage = {
      getItem: (key) => { refuse(); return held.has(key) ? held.get(key) : null; },
      setItem: (key, text) => { refuse(); held.set(key, String(text)); },
    };
    Object.defineProperty(globalThis, 'localStorage', { configurable: true, value: storage });
    return held;
  })(#)""".}
    ## Put empty storage in place of that of browser, and give what it holds.


  suite "Internal: Text that browser keeps":
    test "text comes back by its key, and storage without it gives none":
      discard standStorage(is_refusing = false)
      check $kept(KEY_TEXT) == ""
      check keep(KEY_TEXT, "a\n\"b\" é") and $kept(KEY_TEXT) == "a\n\"b\" é"
      check $kept("other") == ""


    test "storage that refuses gives no text, and page hears so":
      discard standStorage(is_refusing = true)
      check not keep(KEY_TEXT, "a") and $kept(KEY_TEXT) == ""
      check KEY_TEXT.openText("lamp", TEXT_FIRST, KEYS_FIRST) == TEXT_FIRST


    test "later key comes into kept text once, and text is kept with it at once":
      let held = standStorage(is_refusing = false)
      check KEY_TEXT.openText("lamp", TEXT_FIRST, KEYS_FIRST) == TEXT_FIRST
      check held.size.to(int) == 0  # New person has changed nothing yet.
      check keep(KEY_TEXT, "(.nif27)\n(lamp 1\n  (glow off)\n)\n")
      let opened = KEY_TEXT.openText("lamp", TEXT_FIRST, KEYS_FIRST)
      check "(key \"Alt+H\" (glow flip))" in opened and "Alt+G" notin opened
      check $kept(KEY_TEXT) == opened
      check keep(KEY_TEXT, cstring(opened.replace("  (key \"Alt+H\" (glow flip))\n", "")))
      check "Alt+H" notin KEY_TEXT.openText("lamp", TEXT_FIRST, KEYS_FIRST)


else:
  suite "Internal: Text that browser keeps":
    test "compiled program has no browser, so text is tried in build for page alone": skip()
