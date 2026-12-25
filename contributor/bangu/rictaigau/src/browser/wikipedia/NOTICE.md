# Notice

The file `citri_lo_glibau.nim` in this folder holds the text of the article `citri lo glibau` of
the Lojban Wikipedia, at <https://jbo.wikipedia.org>. The Wikipedia releases its text under the
Creative Commons Attribution-ShareAlike licence (CC BY-SA), version 4.0, at
<https://creativecommons.org/licenses/by-sa/4.0/>. So this folder is not under the licence of the
repository, and it is distributed under CC BY-SA 4.0.

The text comes from revision 113344 of the article, in the dump of the Wikipedia of 2026-12-01.
The file of the dump is `jbowiki-20261201-pages-articles.xml.bz2`, at
<https://dumps.wikimedia.org/jbowiki/20261201/>. Its SHA-256 is
`f3e8ba71926d219b1dd64093e3a0b4daced92d6ddd52242f00a18a96090348fe`. Its SHA-1 is the SHA-1 that
the file `jbowiki-20261201-sha1sums.txt` in that folder gives for it. The article names its
authors in its history:

- <https://jbo.wikipedia.org/w/index.php?oldid=113344>
- <https://jbo.wikipedia.org/w/index.php?curid=1697&action=history>

These steps make the text from the file of the dump, in this order:

1. Take the text of revision 113344 of the page `citri lo glibau`, page 1697.
2. Remove each comment (`<!-- -->`), and each reference (`<ref>`) with its contents.
3. Remove each template (`{{ }}`), an inner template before the template that holds it. Then
   remove each table (`{| |}`).
4. Remove each link whose target starts with 2 to 12 letters and a colon, as a link to a file, a
   category or another language does.
5. Replace each other link with the text that it shows. So `[[a|b]]`, `[[b]]` and `[address b]`
   each become `b`.
6. Remove each link to an address that shows no text, and each mark of bold or italic (`''` and
   `'''`). Remove each other tag, but keep the text in it.
7. Remove each heading line (`== ==`), and each mark of a list (`*`, `#`, `:` and `;`) at the
   start of a line.
8. Keep each line that is not empty as one paragraph, in the order of the article.

So the text is the article without its markup and its headings. The steps do not change the
text of a paragraph in other ways.

No program of this project writes this folder. So a new revision needs these steps again.
