---
name: poll
description: Arm your next read of a wait that can end with no wake, at the time its estimates give
when_to_use: You wait on the Architect, another delegate or a subagent, and its end may not wake you
---

# Poll

A wait on another can end with no message to you, so you read it again on a schedule.

1. Follow `GUIDE.md`, section "The sign-off", on a wait that can end with no wake. It gives the
   limits of each gap, the steps that the estimates of the waits give, and when the gap doubles.
2. Read each wait. Where one ended or a new one started, act on it, and start the steps again.
3. Arm one wake for the next read. Name `/poll` in it, with the step that you chose, its time,
   and the wait that gives that time.

If this file and the charter disagree, the charter wins.
