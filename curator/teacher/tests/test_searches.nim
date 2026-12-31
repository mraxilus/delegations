discard """
action: run
targets: "c js"
cmd: "nim $target --hints:off -d:testing $options $file"
matrix: "-d:teacher.modulus=5"
"""
## Verify that line reaches each setting by words that page shows, in each language.
##   Reader of lines is that of tailor; table of page and search by word of name are held here.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils, unittest]

import pkg/tailor/[dialogues, lines, parameters]
from pkg/tailor/words as spoken import nil

import ../app/[
  searches,
  settings,
  shown,
]

type Said = object  ## Define what came of one line.
  form: string  ## Hold setting that ran, as file writes it; empty where none did.
  asked: Option[Setting]  ## Hold setting that waits for its value.
  between: seq[Setting]  ## Hold settings that line fits alike.
  is_refused: bool


proc said(lines: varargs[string]): Said =
  ## Say lines one after another to page of new person, and give what came of last one.
  var talk = initDialogue[Kept, Setting](initSettings[Setting]())
  for line in lines:
    talk.last = none(Ran[Setting])
    talk.say(line, Modality.Text)
  if talk.last.isSome:
    let setting = talk.last.get.action
    result.form = toText($setting, [talk.state.parameter(setting)])
  elif talk.told == some(spoken.words(spoken.Message.SayWhich)): result.between = talk.between
  elif talk.told.isSome: result.is_refused = true
  else: result.asked = talk.action


suite "Lines":
  test "each setting takes each of its values by words that page shows, in each language":
    for setting in Setting:
      let about = setting.described
      for language in spoken.Language:
        let name = about.shown[language]
        for value in about.values:
          for word in @[value.name, value.shown[language]] & value.said:
            for line in [name & " " & word, word & " " & name, $setting & " " & word]:
              checkpoint "Line `" & line & "`."
              check said(line).form == "(" & $setting & " " & value.name & ")"


  test "name alone asks for its value, and next line gives it":
    for setting in Setting:
      for name in setting.described.shown:
        checkpoint "Line `" & name & "`."
        check said(name).asked == some(setting)
    check said("picture", "lace").form == "(picture lace)"
    check said("pixra", "julne").form == "(picture lace)"
    check said("plant", "blur").form == "(blurred on)"
    check said("lojban").form == "(language jbo)"


  test "turn takes amount and step, in each language":
    for (line, form) in {
      "colours 0.3": "(turn 0.3)", "turn the colours to 0.3": "(turn 0.3)",
      "color 0.3": "(turn 0.3)", "colour 0.3": "(turn 0.3)", "colors 0.3": "(turn 0.3)",
      "skari 0.3": "(turn 0.3)", "turn += 0.25": "(turn 0.25)", "(turn 0.005)": "(turn 0.005)",
    }:
      checkpoint "Line `" & line & "`."
      check said(line).form == form
    check said("turn 2").is_refused
    check said("turn 0.001").is_refused


  test "example that empty field shows does something":
    for language in Language:
      let example = Message.ExampleLine.words(language, is_false = false)
      checkpoint "Line `" & example & "`."
      check said(example).form == "(blurred on)"


  test "word of name finds its setting, and word of several names asks which":
    for (line, setting) in {
      "blur": Setting.Blurred, "tolkli": Setting.Blurred, "storage": Setting.Built,
      "index": Setting.Searched, "junla": Setting.Clocked,
    }: check said(line).asked == some(setting)
    check said("blur nobody").asked == some(Setting.Blurred)  # Both words lead there alone.
    check said("nobody").between == @[Setting.Unread, Setting.Blurred]
    check said("plant again").between.len == 3
    check said("julia", "plant blur").form == "(blurred on)"  # Setting before waits no more.


  test "word that nobody knows is refused, and changes nothing":
    for line in ["purple", "plant purple", "julia purple", "blur purple", "(picture purple)"]:
      checkpoint "Line `" & line & "`."
      check said(line).is_refused


  test "list of phrases is one that tailor derives from table":
    check initSettings[Setting]().phrases == settings.phrases(initSettings[Setting]())
