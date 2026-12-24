# rictaigau

The name `rictaigau` is the lujvo of the tanru `tricu tarmi gasnu`, tree, form and one who brings
about. It means a topiarist, a person who gives trees their form. Each project of `bangu` takes the
name of a role that tends trees, as [the README of the domain](../README.md) says.

This project is to be the home of the Lojban editor. There, a person writes lojban text on a page,
and the page colours each word and draws the tree of each sentence. The project `ricyso'o` reads the
text and builds that tree. The editor shows it, so that a person can change a text and see its tree
change.

## What stands here

**The project holds its name alone, and the editor stands in
[`ricyso'o`](../ricysoho/README.md).** [The route of the split
(#1643)](https://github.com/mraxilus/delegations/issues/1643#issuecomment-8032671414) gives the
order in which it arrives.

`src/rictaigau.nim` joins the name from the short forms of its three words. Its suite holds each
short form to the rules of The Complete Lojban Language.

## Authority

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan. This project follows
version 1.1 of 2016-08-26, as `ricyso'o` does. The suites carry the names of its chapters, and each
assertion on CLL cites its section.

## Build and test

```sh
nim r koch check                               # from repository root: every check
nim r koch test contributor/bangu/rictaigau    # this project alone
```

The build needs the compiler that `rictaigau.nimble` pins, and no package.

## Pages

This project builds no page. [The Lojban editor](https://claude.ai/artifact/HVbw8sfw6yGWs99EPxjBrn)
is built by `ricyso'o`, and it keeps that address when it is built here.

## Status

The suite passes. Nothing here has been read line by line by a human.
