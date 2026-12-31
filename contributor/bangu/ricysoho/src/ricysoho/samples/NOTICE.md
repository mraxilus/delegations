# Notice

`citri_lo_glibau.nim` holds the prose of one article of the Lojban Wikipedia, `citri lo glibau`.
A project that imports the examples of this parser takes that prose with them.

**This folder keeps the licence of the article, CC BY-SA 4.0, and not the licence of the
repository.** So a page that shows the prose names the article, its authors and its licence.

| Part | Value |
| --- | --- |
| Article | `citri lo glibau`, page 1697 |
| Revision | 113344, at <https://jbo.wikipedia.org/w/index.php?oldid=113344> |
| Authors | <https://jbo.wikipedia.org/w/index.php?curid=1697&action=history> |
| Licence | CC BY-SA 4.0, at <https://creativecommons.org/licenses/by-sa/4.0/> |
| Date of the dump | 2026-12-01 |
| File of the dump | `jbowiki-20261201-pages-articles.xml.bz2` |
| Folder of the dump | <https://dumps.wikimedia.org/jbowiki/20261201/> |
| SHA-256 of the file | `f3e8ba71926d219b1dd64093e3a0b4daced92d6ddd52242f00a18a96090348fe` |

The file `jbowiki-20261201-sha1sums.txt` in that folder gives the SHA-1 of the dump, and the file
has that SHA-1.

## What changed

**The prose is the article without its markup and its headings, with its paragraphs in the order of
the article.** The rows give each change, in the order in which it is made. They change no word of
a paragraph.

| Markup | What stays |
| --- | --- |
| Comment (`<!-- -->`), and reference (`<ref>`) with its contents | Nothing |
| Template (`{{ }}`), an inner one before the one that holds it | Nothing |
| Table (`{\| \|}`) | Nothing |
| Link whose target opens with 2 to 12 letters and a colon, as to a file or a category | Nothing |
| Other link: `[[a\|b]]`, `[[b]]` or `[address b]` | `b`, the text that it shows |
| Link to an address with no text, and mark of bold or italic (`''`, `'''`) | Nothing |
| Other tag | The text in it |
| Heading line (`== ==`) | Nothing |
| Mark of a list (`*`, `#`, `:` or `;`) that opens a line | The rest of the line |
| Line with no text | Nothing, and each other line is one paragraph |
| Paragraph that opens with `ni'o` | The same words, after an empty line |
| Other paragraph | The same words, joined to the paragraph before it |
| Sentence that opens with `.i` or `ni'o` | The same words, from the start of a line |

No program of this project writes this folder, so a new revision needs these steps again. The
routine `toLines` of `tools/lines.nim` does the last three.
