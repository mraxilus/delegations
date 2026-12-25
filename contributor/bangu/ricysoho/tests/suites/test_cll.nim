## cipra le minde poi tcidu le papri pe `CLL 1.1`
##   .i le cipra cu ciska re cmalu papri gi'e tcidu ri sepi'o `readBook`
##   .i se ki'u bo ri nitcu no papri be le cukta
##
## ni'o le sabji cu galfi ro papri ca ro nu cpedu
##   .i ri ciska lo cnino samtci gi'e ciska le samjudri ta'i lo cnino mifra
##   .i se ki'u bo le cipra cu ciska pa papri ta'i re mifra
##   .i jdima fa lo nu le cipra na jarco pa cnino tadji poi le sabji ba galfi le papri sepi'o ke'a

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils, tempfiles, unittest]

import ../../tools/cll


const  # le papri poi se cipra
  ADDRESS = "coi@example.org"  ## pa samjudri poi le sabji cu mifygau ke'a
  PAGE_NOTICE = """<?xml version="1.0"?>
<html><body><div class="section"><p>Copyright by <a href="/cdn-cgi/l/email-protection#$1"
target="_top"><span class="__cf_email__" data-cfemail="$2">[email]</span></a>.</p></div>
<script>window.request = '$3' && 1;</script></body></html>
"""
    ## le papri poi vasru le notci
    ##   .i ri vasru re mifra .e pa samtci
  PAGE_EXAMPLE = """<?xml version="1.0"?>
<html><body><div class="example"><p class="title">Example 1.2.</p><div class="example-contents">
<p class="$2">mi klama</p></div></div><p>$3</p><script>window.request = '$1';</script></body></html>
"""
    ## pa papri poi vasru pa mupli



#[ ni'o ni'o ni'o lo se cipra ]#

func toHidden(address: string, key: int): string =
  ## mifygau pa samjudri ta'i lo nu le sabji cu mifygau ri
  result = key.toHex(2)
  for letter in address: result.add (letter.ord xor key).toHex(2)
  result = result.toLowerAscii


proc bookWritten(
  key: int, class = "jbo", prose = "It reads.", address = ADDRESS, name = "chapter-one.html"
): Book =
  ## ciska le re papri gi'e tcidu ri ta'i lo nu le minde cu tcidu le papri
  let directory = createTempDir("ricysoho_cll_", "")
  defer: removeDir(directory)
  writeFile(directory / "section-copyright.html",
      PAGE_NOTICE % [address.toHidden(key), address.toHidden(key + 1), $key])
  writeFile(directory / name, PAGE_EXAMPLE % [$key, class, prose])
  readBook(directory)



suite "Internal: Pages of CLL":
  test "Two answers for one page give one digest, though site adds script and hides address anew":
    let (first, second) = (bookWritten(key = 6), bookWritten(key = 71))
    check first.digest == second.digest  # ja'i le krapinka pe `cll.nim`
    check first.digest.len == 64  # `SHA-256`
    check second.notice == @["Copyright by " & ADDRESS & "."]  # ja'i le krapinka pe `cll.nim`
    check second.examples.len == 1 and second.examples[0].rows == @["mi klama"]


  test "Page that changes in its words, address, name or class of its line gives another digest":
    let digest = bookWritten(key = 6).digest
    check bookWritten(key = 6, class = "jbophrase").digest != digest  # `readDigest` pe `cll.nim`
    check bookWritten(key = 6, prose = "It reads!").digest != digest  # `readDigest` pe `cll.nim`
    # le samjudri cu zvati le remoi papri po'o
    check bookWritten(key = 6, address = "doi@example.org").digest != digest  # `toShown`
    check bookWritten(key = 6, name = "chapter-two.html").digest != digest  # `readDigest`


  test "Page whose cipher holds nothing gives an empty address, and another digest":
    # le sabji ka'e ciska pa kunti mifra
    let book = bookWritten(key = 6, prose = "/cdn-cgi/l/email-protection#")
    check book.digest.len == 64  # `toAddress`
    check book.digest != bookWritten(key = 6).digest  # `readDigest` pe `cll.nim`
