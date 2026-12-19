---
name: refresh
description: Read each file of the charter again, whole, so that what you hold of it is exact
when_to_use: The Architect asks you to reread or refresh the charter, or says you forget rules
---

# Refresh

The Architect asks for the whole text of each file, and never for what changed in it.

1. Follow `GUIDE.md`, section "Output contract", on a request to read the charter again.
2. Read each file that it names, whole, with the Read tool: each document of the charter,
   `AGENTS.md`, the root `GLOSSARY.md` and the file of your role.
3. Then name each file that you read, with its count of lines, in one line.

The `stop` hook refuses the turn where one of the files lacks a whole read. Read each file that it
names, and reply with one line that names them.

The coordinator follows this skill too, with `COORDINATOR.md` as the file of its role.

If this file and the charter disagree, the charter wins.
