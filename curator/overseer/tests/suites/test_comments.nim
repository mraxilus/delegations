## Replicate comment extraction claims of `comments.nim` header, per syntax.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]
import ../../../knower/src/knower
import ../../src/[comments, kinds]


const  #  Set seed, count and characters of random texts.
  SEED_TEXTS = 7  ## Hold seed of random texts that rows of log quote.
  COUNT_TEXTS = 2_000  ## Count rows of log written, one for each random text.
  CHARS_TEXT = ['"', '\\', '\'', '#', ' ', 'a', '\t', '\n']
    ## List characters each text draws from: those that open, close or escape string, and others.


func texts(source: string, syntax: Syntax): seq[string] =
  ## Read comment texts only.
  comments(source, syntax).mapIt(it.text)


func lines(source: string, syntax: Syntax): seq[int] =
  ## Read comment lines only.
  comments(source, syntax).mapIt(it.line)



suite "Article VI":
  test "VI.5 Nim line and doc comments":
    check texts("x = 1 # note\n## doc\n### deep\n", Syntax.Nim) ==
      @["note", "doc", "deep"]  # marker runs stripped
    check lines("x = 1 # note\n\n## doc\n", Syntax.Nim) == @[1, 3]  # one-based lines


  test "VI.5 Nim string and char literals hide hashes":
    check texts("""a = "# not" # yes
""", Syntax.Nim) == @["yes"]  # plain string
    check texts("a = r\"C:\\#\"\"\" # yes\n", Syntax.Nim) == @["yes"]  # raw string with ""
    check texts("a = \"\"\"\n# inside\n\"\"\" # yes\n", Syntax.Nim) == @["yes"]  # triple string
    check texts("a = '#' # yes\n", Syntax.Nim) == @["yes"]  # char literal
    check texts("a = '\\n' # yes\n", Syntax.Nim) == @["yes"]  # escaped char literal
    check texts("a = 1'i32 # yes\n", Syntax.Nim) == @["yes"]  # numeric suffix quote
    check texts("discard \"\"\"\naction: run\n\"\"\"\n# after\n", Syntax.Nim) ==
      @["after"]  # testament header is string


  test "VI.5 Nim block comments nest and span lines":
    check texts("#[ Basis Conversion ]#\n", Syntax.Nim) == @["Basis Conversion"]  # banner
    check texts("#[ one\n two #[ inner ]# tail\n three ]# x = 1 # four\n", Syntax.Nim) ==
      @["one", "two inner tail", "three four"]  # nesting, per line, whitespace collapsed
    check texts("##[ doc block ]##\n", Syntax.Nim) == @["doc block"]  # doc block


  test "VI.5 cfg hash":
    check texts("hints:off # quiet\npath:\"a#b\" # yes\n", Syntax.Hash) ==
      @["quiet", "b\" # yes"]  # no string literals in cfg
    check texts("x = \\# literal\n", Syntax.Hash).len == 0  # escaped hash only


  test "VI.5 YAML hash after whitespace outside quotes":
    check texts("key: value # note\nurl: 'a#b' # yes\nq: \"x # y\"\n", Syntax.HashSpaced) ==
      @["note", "yes"]  # quotes hide hash
    check texts("key: a#b\n", Syntax.HashSpaced).len == 0  # unspaced hash is data
    check texts("# top\n  # indented\n", Syntax.HashSpaced) == @["top", "indented"]  # line start


  test "VI.5 hash after quote escaped in double quotes stays data, as in row of log (#1011)":
    check texts("text: \"wait \\\"once #980 merges\\\"\"\n", Syntax.HashSpaced).len ==
      0  # escaped quote keeps string open
    check texts("q: \"a\\\\\" # yes\n", Syntax.HashSpaced) == @["yes"]  # escaped backslash
    check texts("p: 'C:\\' # yes\n", Syntax.HashSpaced) == @["yes"]  # single quotes escape none


  test "VI.5 each row that writer of log writes holds no comment, whatever text it quotes":
    var
      rng = initRand(SEED_TEXTS)
      commented: seq[string]  # Rows whose scan finds comment.
    for _ in 1 .. COUNT_TEXTS:
      var text = ""
      for _ in 1 .. rng.rand(12): text.add rng.sample(CHARS_TEXT)
      let row = lineClaim(Claim(kind: "reviewer", text: text, result: text))
      if comments(row, Syntax.HashSpaced).len > 0: commented.add row
    check commented.len == 0  # writer quotes each string, so no `#` stands outside quotes


  test "VI.5 gitignore leading hash only":
    check texts("# note\nbin/ # not comment\n  # spaced\n", Syntax.HashLeading) ==
      @["note", "spaced"]  # first non-blank only


  test "VI.5 slash forms, which C, C++, TypeScript, Kotlin and schemas share":
    for syntax in [Syntax.Slash, Syntax.TypeScript, Syntax.Kotlin]:
      checkpoint $syntax
      check texts("let a = 1; // one\n/* two */ let b = \"//\"; // three\n", syntax) ==
        @["one", "two three"]  # line, block, string
      check texts("/**\n * Doc line\n * more\n */\n", syntax) == @["Doc line", "more"]  # stars
      check texts("let c = '\\''; // yes\n", syntax) == @["yes"]  # escaped quote
      check texts("let c = '\"'; // yes\nlet d = \"'\"; // too\n", syntax) == @["yes", "too"]
      check texts("if (a) { b(); } // yes\n}\n// last\n", syntax) ==
        @["yes", "last"]  # brace that closes none
      for quote in ['"', '\'']:
        check texts("let a = " & quote & "x\n// yes\n", syntax) == @["yes"]  # line ends string


  test "VI.5 escaped line end inside literal continues it, and still counts its line":
    for (syntax, quote) in {Syntax.Slash: '"', Syntax.TypeScript: '"', Syntax.TypeScript: '`'}:
      check comments("let s = " & quote & "a\\\n// no" & quote & "; // yes\n", syntax) ==
        @[Comment(line: 2, text: "yes")]


  test "VI.5 C and C++ part digits of number by quote, and hold no regex literal":
    for (source, expected) in {
      "int a = 1'000; // yes\n": @["yes"],
      "int a = 0xFF'FF + 1; // yes\n": @["yes"],
      "auto a = u8'\"'; // yes\n": @["yes"],  # prefix of character, and no number
      "double a = 1. / 3.; // yes\n": @["yes"],
      "float t = in / 2, u = 1 / 3; // yes\n": @["yes"],  # `in` is name here
      "#include <../foo.h> // yes\n": @["yes"],
      "/* a /* b */ int c; // yes\n": @["a /* b yes"],  # blocks nest in Kotlin alone
    }:
      checkpoint source
      check texts(source, Syntax.Slash) == expected


  test "VI.5 template of TypeScript literal holds code again, to its own closing brace":
    for (source, expected) in {
      "let s = `//${x}`; // yes\n": @["yes"],
      "let s = `${f(`//`)}`; // yes\n": @["yes"],  # literal inside template of literal
      "let s = `${f(\"}`\")} // no`; // yes\n": @["yes"],  # brace inside string of template
      "let s = `${{a: {b: 1}}.a[`//`]} // no`; // yes\n": @["yes"],  # braces nest
      "let s = `${a /* in */}`; // yes\n": @["in yes"],  # comment inside template
      "let s = `\\${` /* yes */;\n": @["yes"],  # escape opens no template
      "let s = `a\n${\n  b // in\n} // no\n`; // yes\n": @["in", "yes"],  # template spans lines
      "let s = '${'; // yes\n": @["yes"],  # no other string holds template
      "let s = `${w! / 2}px`; // yes\n// next\n": @["yes", "next"],  # division in template
      "let s = `${i++ / 2}`; // yes\n// next\n": @["yes", "next"],
      "let s = `${/`/.test(a)}`; // yes\n// next\n": @["yes", "next"],  # regex in template
      "let s = `${a}${/'/.test(b)}`; // yes\n// next\n": @["yes", "next"],  # and in later one
    }:
      checkpoint source
      check texts(source, Syntax.TypeScript) == expected


  test "VI.5 slash of TypeScript divides value before it, and opens regex literal elsewhere":
    # Literal holds one quote, so scan that divides there loses comment behind it.
    #   Words are those of ECMAScript 2025 that take expression after them.
    const words = [
      "await", "case", "delete", "do", "else", "in", "instanceof", "new", "of", "return", "throw",
      "typeof", "void", "yield",
    ]
    let openers = words.mapIt(it & " ") & @[
      "", "(", "[", "{", "}", ",", ";", ":", "?", "=", "==", "&&", "||", "=>", "!", "a = !", "a + ",
      "a - ", "a * ", "a < ", "a > ", "a % ", "a & ", "a | ", "a ^ ", "~", "if (a) ", "while (a) ",
      "for (;;) ", "with (a) ", "if (f(a)) ", "if /* 1 */ (a) ", "a /* 1 */ = /* 2 */ ", "return!",
      "`${a}`, ", "b/* 1 */in ", "b\nin ", "a + + ", "a ! ",
    ]
    for opener in openers:
      for pattern in ["/'/", "/[/']/", "/\\/'/"]:  # plain, inside class, and past escaped slash
        let source = opener & pattern & ".test(a); // yes\n// next\n"
        checkpoint source
        check texts(source, Syntax.TypeScript).join(" ").endsWith("yes next")
    let values = [
      "a", "a1", "$", "θ", "1", "1.", "a.b", "a.in", "f()", "(a)", "a[0]", "'s'", "\"s\"", "`s`",
      "`${a}`", "a!", "f()!", "a[0]!", "a++", "a--", "a ", "a /* 1 */ ", "a // 1\n  ", "f(if_a) ",
      "= /`/g", "= /x/", "iff(a)",
    ]
    for value in values:
      let source = value & " / b, `/`; // yes\n// next\n"
      checkpoint source
      check texts(source, Syntax.TypeScript).join(" ").endsWith("yes next")


  test "VI.5 slash that closes no regex literal on its line divides, so misread ends there":
    # Object that slash divides reads as block, whose brace literal can follow (header).
    for (source, expected) in {
      "let a = {} / 2; // yes\n// next\n": @["next"],  # its line alone misreads
      "let a = {} / 2;\nlet b = `//`; // yes\n": @["yes"],
    }:
      checkpoint source
      check texts(source, Syntax.TypeScript) == expected


  test "VI.5 Kotlin nests blocks, and holds code in template of each string":
    let syntax = classify("app/Main.kt").get.rule.syntax
    for (source, expected) in {
      "/* a /* b */ c */ val x = 1 // d\n": @["a b c d"],  # inner block ends no outer one
      "/* a /* b */\nval x = 1\n*/ // d\n": @["a b", "val x = 1", "d"],
      "val s = \"${f(\"// x\")}\" // yes\n": @["yes"],  # string inside template of string
      "val s = \"${if (a) { \"}\" } else { b }} // no\" // yes\n": @["yes"],  # braces nest
      "val s = \"${a /* in */}\" // yes\n": @["in yes"],  # comment inside template
      "val s = \"\\${\" // yes\n": @["yes"],  # escape opens no template
      "val s = \"$a // no\" // yes\n": @["yes"],  # template of name alone
      "val s = \"$${a // in\n} // no\" // yes\n": @["in", "yes"],  # first `$` is text here
      "val s = \"\"\"\n// no\n\"q\" \\\"\"\" // yes\n": @["yes"],  # raw string escapes nothing
      "val s = \"\"\"a\"\"\"\" // yes\n": @["yes"],  # raw string that ends in quote
      "val s = \"\"\"\"\"\" + \"\" // yes\n": @["yes"],  # empty raw string, and empty one
      "val s = \"\"\"${f(\"\"\"// x\"\"\")}\"\"\" // yes\n": @["yes"],  # raw inside raw
      "val s = $$\"${a // b}\" // yes\n": @["yes"],  # string asks for two `$`, so this is text
      "val s = $$\"${ a\" // yes\n": @["yes"],
      "val s = $$\"\"\"${ a $${f(\"// x\")}\"\"\" // yes\n": @["yes"],  # and here two stand
      "val s = $$\"$${f(\"a\")}${ b\" // yes\n": @["yes"],  # inner string asks for one `$`
      "val s = $$\"\"\"$${f(\"a\n)}${ b\"\"\" // yes\n": @["yes"],  # and line can end inner
      "fun `it's \"fine`() = a / b / c // yes\n": @["yes"],  # quoted name, and division
      "val `a = 1\n// yes\n": @["yes"],  # line ends name
      "fun `a \\`() = 1 // yes\n": @["yes"],  # quoted name escapes nothing
      "fun `a ${`() = 1 // yes\n": @["yes"],  # and holds no template
      "val r = b!! / 2 // yes\nval q = (1 /`a`) // too\n": @["yes", "too"],  # no regex literal
    }:
      checkpoint source
      check texts(source, syntax) == expected


  test "VI.5 protobuf schema and its text format comment forms":
    # Schema documents declaration with `//` line above it; record comments with `#`.
    const schema = "// Scene file.\nmessage Object {\n  string label = 3 [json_name = \"a//b\"];" &
      "  // shown\n  double radius = 4;  /* world units */\n}\n"
    check texts(schema, classify("scene.proto").get.rule.syntax) ==
      @["Scene file.", "shown", "world units"]  # line, line after string, block
    const record = "# Tour scene.\nobjects { label: \"a # b\"  # shown\n}\n"
    check texts(record, classify("tour.txtpb").get.rule.syntax) ==
      @["Tour scene.", "shown"]  # line, line after string holding `#`


  test "VI.5 markup comments span lines and repeat":
    check texts("<p>x</p><!-- note -->\n", Syntax.Xml) == @["note"]  # one comment
    check texts("<!-- one --><p>x</p><!-- two -->\n", Syntax.Xml) ==
      @["one two"]  # several on line, joined
    check texts("<!-- one\n  two -->\n<p>x</p>\n", Syntax.Xml) ==
      @["one", "two"]  # spanning lines, per line
    check texts("<p>plain</p>\n", Syntax.Xml).len == 0  # markup is not comment
    check texts("<svg><!--<circle/>--></svg>\n", Syntax.Xml) == @["<circle/>"]  # markup inside


  test "VI.5 none yields nothing":
    check texts("# looks like comment\n", Syntax.None).len == 0  # Markdown, JSON
