---
name: triage
description: Report where your work stands and what you still owe, with a tested merge order
when_to_use: The Architect asks for status, next steps, a merge order, your duties, or an update
argument-hint: "[all]"
---

# Triage

Read everything fresh each time, because a request or a merge can land while you work.

1. Follow the paragraph on requests for status in `GUIDE.md`, section "Output contract". With
   `all`, read every open item of the repository, not only your role's. The coordinator always
   reads so (`COORDINATOR.md`, Output contract).
2. Test the merge order before you give it: `nim r koch merges <number> <number>`, with each pull
   request in the order of its merge. The run merges each one into the result of those before it, as
   GitHub does. Your files stay as they are, and `origin/main` alone moves, by a fetch.
   - Give the order that merges, as its last line does. Say of each other one that it conflicts, as
     `#12 conflicts`, and where. It waits until those before it merged and its delegate took
     `main`.
   - Run it in the foreground, in the turn that gives the order, and keep its last three lines. A
     merge moves `main`, so an order from an earlier turn needs a new run. The `stop` hook refuses
     two merges or more with no run.
   - Where a line opens with `Held on`, one pull request holds another. Where both are one group,
     give the one that holds both alone (`GUIDE.md`, Related work as one merge).
   - Read no order from what GitHub shows of each pull request, since that is one merge on `main`
     as it stands.
3. List what you still owe: each request that you have not answered, each issue that `/merged`
   would close, and each item of the carried list in `CONTRIBUTOR.md` that is not met. A
   curator also checks its duties in `CURATOR.md`.
4. For an update, start with what changed since the last list.

If this file and the charter disagree, the charter wins.
