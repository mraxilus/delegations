## Render home: head with picture of project, one card per view of library at pin, then one per
##   proposal.
##   Three views answer three questions. Progress: how complete library is. Performance: how far
##     each operation stands from what it could spend. Proposals: what to change next.
##   Card is link that holds picture, title and text, as card of each other home page does (#2008).
##     Title, text, state and picture come from table of pages (`rows.nim`).
##     Card of view adds its headline figure. Table holds none, so koch builds no home here.
##     Page not yet published shows its card unlinked.
##   Picture goes in as `img` with its file as data, never as markup of page.
##     So its names meet those of no other picture. It holds no text and brings its own ground, so
##       it reads alike in light and in dark.

{.experimental: "strictFuncs".}

import std/base64

import ../markdown
import ./[rows, shell, words]


type Card* = object  ## Define one page as home shows it.
  row*: Row  ## Hold title, address, state and text; empty address where page is unpublished.
  drawing*: string  ## Hold picture as its file does; empty where none stands.
  figure*, measure*: string  ## Hold headline figure and what it counts; empty but for view.



func htmlPlate(drawing: string): string =
  ## Render picture of page, or bare ground where none stands.
  ##   Text for screen reader is empty, since title and text stand beside picture.
  if drawing.len == 0: "<div class=\"plate\"></div>"
  else:
    "<img class=\"plate\" alt=\"\" width=\"320\" height=\"200\" src=\"data:image/svg+xml;base64," &
        encode(drawing) & "\">"


func htmlCard(card: Card, tag: string): string =
  ## Render card as one link: picture, title, headline figure where it has one, text and state.
  ##   `tag` is heading that title takes, by its depth on page.
  let
    heading = "<" & tag & ">" & toData(escapeHtml(card.row.title)) & "</" & tag & ">"
    text = "<p class=\"shows\">" & toData(renderInline(card.row.shows)) & "</p>"
    inner = htmlPlate(card.drawing) & heading & (
      if card.figure.len > 0:
        "<p class=\"headline\"><b>" & escapeHtml(card.figure) & "</b> " &
            escapeHtml(card.measure) & "</p>" & text
      else: text & "<p class=\"state\">" & toData(escapeHtml(card.row.state)) & "</p>"
    )
  if card.row.url.len > 0:
    "<li><a class=\"tile\" href=\"" & escapeHtml(card.row.url) & "\">" & inner & "</a></li>"
  else:
    "<li><div class=\"tile\">" & inner & "</div></li>"


func bodyHome*(home: Card; views, proposals: openArray[Card]; pin: string): string =
  ## Render home body: head of project, one card per view, then one per proposal.
  result = "<div class=\"page\"><header class=\"project\"><div><h1>" & words(Message.ViewHome) &
      "</h1><p class=\"shows\">" & toData(renderInline(home.row.shows)) & "</p><p>" &
      textLibrary(toData("<i>Projective Geometric Algebra Illuminated</i>")) &
      "</p><p class=\"meta\">" & htmlPin(pin) & " · " & words(Message.HomeViews) & "</p></div>" &
      htmlPlate(home.drawing) & "</header><ul class=\"tiles\">"
  for card in views: result.add htmlCard(card, "h2")
  result.add "</ul><h2 class=\"every\">" & words(Message.HomeProposals) &
      "</h2><ul class=\"tiles\">"
  for card in proposals: result.add htmlCard(card, "h3")
  result.add "</ul></div>"
