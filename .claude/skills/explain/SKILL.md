---
name: explain
description: Explain the decisions of your last sign-off so that the Architect can rule on them
when_to_use: The Architect types /explain or /explain D2, or asks what a decision means
argument-hint: "[#1138D2, 38D2, D2, ... or all]"
---

# Explain

The Architect asks you to explain decisions, not to decide them. A decision has three levels.
The paragraph of the sign-off is level 1, and this skill gives level 2 and level 3.

1. Follow `GUIDE.md`, section "A decision explained", for level 2. It covers `/explain`,
   `/explain D2` and `/explain all`.
2. Where the Architect asks again about an explanation, follow section "An explanation asked
   again" as well. That is level 3.
3. At both levels, where an option changes what a person sees, show pictures of before and
   after. Section "A decision explained" gives the style, and a worked example where no picture
   fits.
4. Record each ruling with `/rule`.

The coordinator forwards the request to the delegate of the card, and relays its output
unchanged. It explains a card of its own itself (`COORDINATOR.md`, After the brief).

If this file and the charter disagree, the charter wins.
