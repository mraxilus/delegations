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
2. Test the merge order before you give it, as GitHub merges, which reads no merge driver:
   `git --attr-source=$(git hash-object -t tree /dev/null) merge-tree --write-tree <a> <b>`.
   Git joins each common ancestor of two branches, and GitHub can merge from one of them. So test a
   pull request with two ancestors from each one too: `git merge-base --all` lists them, and
   `--merge-base` of `git merge-tree` takes one.
3. List what you still owe: each request that you have not answered, each issue that `/merged`
   would close, and each item of the carried list in `CONTRIBUTOR.md` that is not met. A
   curator also checks its duties in `CURATOR.md`.
4. For an update, start with what changed since the last list.

If this file and the charter disagree, the charter wins.
