---
name: merged
description: Finish the work that a merge leaves, from the push run on main to open branches
when_to_use: The Architect says that a pull request merged, or its closed event arrives
---

# Merged

Use this after a pull request of yours merges, before you take your next item.

1. Read the push run on `main` for the merge. If it is red, fixing it comes first.
2. Close each issue that the pull request answered and its keyword left open, as
   `CONTRIBUTOR.md`, section "Every delegate begins here", describes.
3. Remove the worktree of the merged pull request. Then rest on the rest branch of your role, so
   that the app shows no merged work as changes. A contributor rests on
   `contributor/<domain>/<project>`, and the delegate of a curator project on `curator`.
   - Once each branch of the role has a merged or closed pull request, delete those branches.
     Git cannot hold `a/b` beside `a/b/c`. So while one branch of the role has an open pull
     request, stay on that branch.
   - `curator` waits longer: until the clone holds no branch under `curator/` of any role, the
     branches of other worktrees among them. Until then, stay on the merged branch.
   - Fetch `main`, then make the rest branch: `git switch --no-track -c <rest> origin/main`.
   - The rest branch takes no work. Each hook refuses a write, a commit and a push there. The next
     item renames it to its work branch: `git branch -m <rest> <rest>/<name>`, or
     `git branch -m curator curator/<project>/<name>`.

   The root curator removes the local branch at once, and keeps `main` detached (`CURATOR.md`,
   Branch and commits). It does not rest on `curator`, since a branch of its own under `curator/`
   stands while any of its pull requests is open.
4. A curator also reads each branch on GitHub for one that is merged and not deleted, as
   `CURATOR.md`, duty 12, says.
5. If the merge changed the charter or the code of the stamp, run `/sync` on each of your open
   branches.
6. Take your next item with `/triage`.

If this file and the charter disagree, the charter wins.
