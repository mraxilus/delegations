## Open ONNX Runtime as WebAssembly on page, and give it each function that it asks for.
##   Library asks its page for 101 functions, by short names that its build made.
##     Script of package `onnxruntime-web` holds them; page may run no script that is not ours.
##     So this module gives each one that hearing needs, and refuses each other by its name.
##   Library asks most often for call through its own table, since C++ guards call so.
##     Guard would return from error of C++; none comes here, so call goes straight through.
##     Cost: where library throws one, page stops with name of function in place of its message.
##   Names hold for one file alone, which store pins by digest.
##     Cost: new release needs new names, which that script maps to names in C.
##     Subcommand `drive` hears recordings through them, so wrong name fails there.
##   Runs on one thread, since more need page that its host isolates, and claude.ai isolates none.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi]


const  #  Map names of ONNX Runtime 1.31.1 to what each one is.
  NAMES_CALL = [
    "A", "aa", "B", "ba", "C", "c", "ca", "D", "d", "E", "ea", "fa", "ga", "ha", "i", "ia", "J",
    "K", "l", "m", "n", "O", "o", "P", "p", "Q", "q", "R", "r", "S", "s", "t", "U", "Ua", "W", "w",
    "x", "y", "z",
  ]
    ## List functions that call table of library at index, each for other shape of arguments.
  LUT_EXPORT_BY_NAME = {
    "start": "Wa", "startStorage": "Eb", "startThread": "Gb", "table": "Fb",
    "_free": "Cb", "_malloc": "Db", "_OrtCreateSession": "fb", "_OrtCreateSessionOptions": "Za",
    "_OrtCreateTensor": "kb", "_OrtFree": "jb", "_OrtGetLastError": "Ya", "_OrtGetTensorData": "lb",
    "_OrtInit": "Xa", "_OrtReleaseTensor": "mb", "_OrtRun": "zb",
  }
    ## Give name of each function that library offers and page calls, by its name in C.


proc openLibrary(
  address: cstring; names_call: seq[cstring]; exports: seq[seq[cstring]]
): Future[JsObject] {.importjs: """(async (address, names_call, exports) => {
  const answer = await fetch(address);
  if (!answer.ok) throw new Error(
    'Library should load from `' + address + '`; got status `' + answer.status + '`.');
  const file = await answer.arrayBuffer(), module = await WebAssembly.compile(file);
  const PAGE = 65536, memory = new WebAssembly.Memory({initial: 256, maximum: PAGE, shared: true});
  const library = {
    bytes: file.byteLength,
    get HEAPU8() { return new Uint8Array(memory.buffer); },
    get HEAPU32() { return new Uint32Array(memory.buffer); },
  };
  const routines = [];
  const call = (index, a, b, c, d, e, f, g, h, i, j, k, l, m, n, o) =>
    (routines[index] ??= library.table.get(index))(a, b, c, d, e, f, g, h, i, j, k, l, m, n, o);
  const given = {
    a: memory,
    Ea: () => {},  // Wait for messages of other threads, which never come.
    Fa: thread => {  // Prepare storage of thread, which may wait.
      library.startThread(thread, 1, 1, 1, 131072, 0);
      library.startStorage();
    },
    Ga: () => 0,  // Give variables of environment: none.
    Ha: (count, bytes) => {
      library.HEAPU32[count >> 2] = library.HEAPU32[bytes >> 2] = 0;
      return 0;
    },
    M: () => 0,  // Answer script that library holds: page has no processor for graphics.
    Qa: (clock, precision, place) => {  // Give time in nanoseconds.
      const milliseconds = clock ? performance.timeOrigin + performance.now() : Date.now();
      new BigInt64Array(memory.buffer)[place >>> 3] = BigInt(Math.round(1e6 * milliseconds));
      return 0;
    },
    la: bytes => {  // Grow memory by fifth where that is more than library asks, so it asks seldom.
      const held = memory.buffer.byteLength, wanted = bytes >>> 0;
      for (const target of [Math.max(wanted, Math.min(1.2 * held, wanted + 1e8)), wanted]) {
        try {
          memory.grow(Math.ceil((Math.min(target, PAGE * (PAGE - 1)) - held) / PAGE));
          return 1;
        } catch {}
      }
      return 0;
    },
  };
  for (const name of names_call) given[name] = call;
  for (const {name} of WebAssembly.Module.imports(module)) given[name] ??= () => {
    throw new Error('ONNX Runtime should need no function `' + name + '`; got call of it.');
  };
  const instance = await WebAssembly.instantiate(module, {a: given});
  for (const [name, short] of exports) library[name] = instance.exports[short];
  library.start();
  return library;
})(#, #, #)""".}
  ## Load library from address, and start it.


proc openLibrary*(address: cstring): Future[JsObject] =
  ## Load library from address, and start it; its functions then stand by their names in C.
  ##   Views of its memory, `HEAPU8` and `HEAPU32`, are made anew each time, since memory grows.
  var
    names: seq[cstring]
    exports: seq[seq[cstring]]
  for name in NAMES_CALL: names.add cstring(name)
  for (name, short) in LUT_EXPORT_BY_NAME: exports.add @[cstring(name), cstring(short)]
  openLibrary(address, names, exports)
