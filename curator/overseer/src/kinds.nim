## Register file kinds checker reads: comment syntax and prose rule per kind.
##   Kind absent from registry is kind checker does not read.
##     Layout check rejects such file (Article VI.5).
##     So extending registry is curator work done before new kind lands.
##
##   |---------------|-------------------------------|-------------|-------|------|-------|
##   | Kind          | Match                         | Syntax      | Prose | Gate | Guide |
##   |---------------|-------------------------------|-------------|-------|------|-------|
##   | Nim           | .nim                          | Nim         | yes   | no   | yes   |
##   | NimScript     | .nims                         | Nim         | yes   | no   | yes   |
##   | Nimble        | .nimble                       | Nim         | yes   | no   | yes   |
##   | Configuration | .cfg                          | Hash        | yes   | no   | no    |
##   | Markdown      | .md                           | None        | no    | no   | no    |
##   | Yaml          | .yml .yaml                    | HashSpaced  | yes   | no   | no    |
##   | GitIgnore     | .gitignore                    | HashLeading | yes   | no   | no    |
##   | GitAttributes | .gitattributes                | HashLeading | yes   | no   | no    |
##   | TypeScript    | .ts                           | TypeScript  | yes   | yes  | no    |
##   | Cpp           | .cpp .hpp                     | Slash       | yes   | yes  | no    |
##   | C             | .c .h                         | Slash       | yes   | yes  | no    |
##   | Kotlin        | .kt                           | Kotlin      | yes   | yes  | no    |
##   | Html          | .html                         | Xml         | yes   | no   | no    |
##   | Svg           | .svg                          | Xml         | yes   | no   | no    |
##   | Json          | .json atlas.config atlas.lock | None        | no    | no   | no    |
##   | Protobuf      | .proto                        | Slash       | yes   | no   | no    |
##   | ProtobufText  | .txtpb                        | HashSpaced  | yes   | no   | no    |
##   | Shell         | .sh pre-push commit-msg       | Hash        | yes   | yes  | no    |
##   | Print         | .3mf                          | Binary      | no    | no   | no    |
##   |---------------|-------------------------------|-------------|-------|------|-------|
##
##   Gated kind is one owner admits only where Nim cannot serve.
##     `justification.nim` demands each such file argue for itself in its header.
##     So gate is checked rather than trusted.
##   Guide marks kind whose language has style guide; `koch fix` writes that kind alone, since
##       fixer applies guide.
##   STYLE.md is guide of Nim, and Nim, NimScript and nimble are Nim source, registered with Nim
##       syntax.
##   No other language has guide yet.
##   Checks read every kind still, so finding in other kind stays for hand.
##
##   Markdown is prose document, not comment.
##     Telegraphic rule (VI.5) covers comments only, and CONSTITUTION.md itself uses articles.
##     Form rules still apply to it.
##   Nimble files are NimScript; Configuration covers `nim.cfg` Atlas writes and `koch.nim.cfg`.
##   TypeScript and Json registered ahead of use.
##     Owner allows TypeScript where JavaScript is forced, and its tooling needs JSON configuration.
##   Protobuf is schema of data one program writes and another reads (#761).
##     So rule admits it rather than gate, since no Nim serves schema both Nim and browser read.
##   ProtobufText is its text format, which text format file takes, and which build turns into
##       bytes.
##     Its `#` comment opens line or follows whitespace, as YAML's does.
##   Cpp and C carry binding shim for library no Nim import expresses.
##     `.hpp` is C++ header and `.h` is C one, since name alone cannot tell them apart.
##   Kotlin carries classes of Android app that Android itself calls (#2112).
##     Swift does same for iPhone app, and its row lands with first such app.
##     Script of Gradle, `.kts`, stays out, since build is Nim.
##   Retired: Makefile, with make itself; registry admits no second build subcommand.
##   Shell carries hook glue alone: command Claude Code runs, and script git runs as hook.
##     Both exist before any Nim can run, so each argues for itself in its header.
##   Html and Svg carry hand-written pages, which live in project's `pages/` or `mockups/`
##       (layout check).
##     Generated markup is one long line and fails width.
##     So registry admits what hand writes and rejects what build emits.
##   Print is file that 3D printer takes, and one kind of binary, which build emits (#2123).
##     Person prints it with no program of this repository at hand.
##     `prints.nim` holds each one to its terms, since no check reads what it holds.
##
##   Cost: match is by basename or extension only, so `nimble.paths` or `.mk` is unread.

{.experimental: "strictFuncs".}

import std/[options, os]
from ../../knoller/src/knoller import Dialect


type  #  Define file kinds, and how checker reads each one.
  Syntax* {.pure.} = enum  ## Define how comments are found in file kind.
    Binary  ## Mark kind that is no text, so no check reads its content.
    None  ## Mark kind holding no comments, as JSON, or prose document (Markdown).
    Nim  ## Mark comments as `#` line, `#[ ]#` nesting block, outside string and char literals.
    Hash  ## Mark comments as `#` anywhere unless escaped as `\#` (cfg).
    HashSpaced  ## Mark comments as `#` at line start or after whitespace, outside quotes (YAML).
    HashLeading  ## Mark comments as `#` as first non-blank character only (.gitignore).
    Slash  ## Mark comments as `//` line and `/* */` block, outside string and char literals.
    TypeScript  ## Mark comments as Slash does, outside template and regex literals too.
    Kotlin  ## Mark comments as Slash does, where blocks nest and each string holds templates.
    Xml  ## Mark comments as `<!-- -->` block, spanning lines (HTML, SVG).

  Kind* {.pure.} = enum  ## Define file kinds checker reads.
    Nim, NimScript, Nimble, Configuration, Markdown, Yaml, GitIgnore, GitAttributes, TypeScript,
    Cpp, C, Kotlin, Html, Svg, Json, Protobuf, ProtobufText, Shell, Print

  RuleKind* = object  ## Define how one kind is read.
    syntax*: Syntax  ## Name comment syntax scanner applies.
    is_prose*: bool  ## Tell whether telegraphic check, and verb of doc in Nim, apply to comments.
    is_gated*: bool
      ## Tell whether language is admitted only where Nim cannot serve, so header must argue.
    has_guide*: bool  ## Tell whether language has style guide, so `koch fix` writes kind.


const LUT_RULE_BY_KIND: array[Kind, RuleKind] = [
  Kind.Nim: RuleKind(syntax: Syntax.Nim, is_prose: true, has_guide: true),
  Kind.NimScript: RuleKind(syntax: Syntax.Nim, is_prose: true, has_guide: true),
  Kind.Nimble: RuleKind(syntax: Syntax.Nim, is_prose: true, has_guide: true),
  Kind.Configuration: RuleKind(syntax: Syntax.Hash, is_prose: true),
  Kind.Markdown: RuleKind(syntax: Syntax.None),
  Kind.Yaml: RuleKind(syntax: Syntax.HashSpaced, is_prose: true),
  Kind.GitIgnore: RuleKind(syntax: Syntax.HashLeading, is_prose: true),
  Kind.GitAttributes: RuleKind(syntax: Syntax.HashLeading, is_prose: true),
  Kind.TypeScript: RuleKind(syntax: Syntax.TypeScript, is_prose: true, is_gated: true),
  Kind.Cpp: RuleKind(syntax: Syntax.Slash, is_prose: true, is_gated: true),
  Kind.C: RuleKind(syntax: Syntax.Slash, is_prose: true, is_gated: true),
  Kind.Kotlin: RuleKind(syntax: Syntax.Kotlin, is_prose: true, is_gated: true),
  Kind.Html: RuleKind(syntax: Syntax.Xml, is_prose: true),
  Kind.Svg: RuleKind(syntax: Syntax.Xml, is_prose: true),
  Kind.Json: RuleKind(syntax: Syntax.None),
  Kind.Protobuf: RuleKind(syntax: Syntax.Slash, is_prose: true),
  Kind.ProtobufText: RuleKind(syntax: Syntax.HashSpaced, is_prose: true),
  Kind.Shell: RuleKind(syntax: Syntax.Hash, is_prose: true, is_gated: true),
  Kind.Print: RuleKind(syntax: Syntax.Binary),
]
  ## Map kind to its rule; header table is derived view of this array.


func classify*(path: string): Option[Kind] =
  ## Classify path by basename, then extension; `none` for unregistered kind.
  let (_, base, ext) = path.splitFile
  case base & ext
  of ".gitignore": return some(Kind.GitIgnore)
  of ".gitattributes": return some(Kind.GitAttributes)
  of "atlas.config", "atlas.lock": return some(Kind.Json)
  of "pre-push", "commit-msg": return some(Kind.Shell)
  else: discard
  case ext
  of ".nim": some(Kind.Nim)
  of ".nims": some(Kind.NimScript)
  of ".nimble": some(Kind.Nimble)
  of ".cfg": some(Kind.Configuration)
  of ".md": some(Kind.Markdown)
  of ".yml", ".yaml": some(Kind.Yaml)
  of ".ts": some(Kind.TypeScript)
  of ".cpp", ".hpp": some(Kind.Cpp)
  of ".c", ".h": some(Kind.C)
  of ".kt": some(Kind.Kotlin)
  of ".html": some(Kind.Html)
  of ".svg": some(Kind.Svg)
  of ".json": some(Kind.Json)
  of ".proto": some(Kind.Protobuf)
  of ".txtpb": some(Kind.ProtobufText)
  of ".sh": some(Kind.Shell)
  of ".3mf": some(Kind.Print)
  else: none(Kind)


func rule*(kind: Kind): lent RuleKind =
  ## Read rule of kind.
  LUT_RULE_BY_KIND[kind]


func dialect*(kind: Kind): Dialect =
  ## Read dialect of knoller kind of Nim source is: module, script or package.
  ##   Every other kind reads as module, and no caller asks of one.
  case kind
  of Kind.NimScript: Dialect.Script
  of Kind.Nimble: Dialect.Package
  else: Dialect.Module
