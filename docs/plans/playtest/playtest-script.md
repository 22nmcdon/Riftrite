# The playtest script

For playtest build 28 (`../phases/playtest-ready.md`), the first human play of everything built since September. It closes the two open gates (gate 2: paths change where you place a hero; gate 3: a whole run is playable and worth playing) and asks the questions the bots can't answer. Write what you find in `findings-template.md` (copy it to `findings-build-28.md`), then I fold it into the plans the way gate 1's were.

**Which build:** sessions A, B, and C can be played on build 27 now if you'd rather not wait (build 28 changes no fight or run). Session D, a new player's first look, waits for build 28 (the readability and the menu are what it tests), and so does Session E (build 27 has no pixel art toggle).

**How to note things:** one finding per thing, as it happens, even small. For each: the screen, the fight's name and its seed (Escape menu in build 28; the top bar in build 27), what you expected, what happened, and how much it hurt (**blocks**: you couldn't go on; **confuses**: you didn't know what was happening or why; **annoys**: you knew, but it was a chore; **wish**: an idea). Screenshots help (and say whether testing tools were on).

**Testing tools:** leave them **off** unless a session says otherwise, so you see what a player sees.

## Session A: do paths change how you place? (gate 2, about 45 minutes)

Practice (Title > Practice), Act 1's fights. Pick **four heroes**: Maren, Brannoc, Vell, and one of the newer ten (Tamsin, Kestra, or Ilse are good contrasts).

For each of the four:
1. Fight **Hollow Line** and **The Pack** with the hero on **base**, placing the team the way that seems best. Note where you put the hero.
2. Then, for **each of its three paths**: vow it, then transform it (the hero panel, Path tab), and fight the same two fights again, placing from scratch.

Write down:
- Did you **place the hero somewhere different** for each path? Where, and why?
- Did the **fight play differently** in a way you could see (not just bigger numbers)?
- Could you tell **what the path's deed wants** you to do from the panel?
- Any path that felt **the same as base**, or **not worth taking**?

**Gate 2 closes** if most paths change where you place the hero and how the fight plays. Answer it yes or no at the end of the session.

## Session B: a whole run with a tank (gate 3, 2 to 3 hours, can be split)

Title > New run. Draft **Brannoc or Garrow** and any two others. Play as far as you get; the aim is the end of Act 1 at least, all three acts if it holds you.

After **each day**, a line or two:
- Was the **fight choice** a real decision? What decided it?
- Did you understand **what you bought** at the Pedlar, and was it worth the shards?
- The **node** (Camp, Rift Tear, the Magpie, an Event): what did you pick and why?
- Did the **pick after the fight** have a card you wanted?

At the moments they happen:
- **Each transformation:** which day, did it feel earned, did the new form change how you played?
- **Each loss:** why did you lose? Could you tell from the fight what went wrong?
- **Act 1's boss** (Old Mother Ash), and any elite: did you see what it was asking and what answers it?
- **The apex vow** (after Act 1's boss), if you get there: was the choice clear?

At the end:
- **Gate 3:** could you play the act start to finish? Did each day feel like a real decision?
- Would you **start another run** right now? Why or why not?
- What was the **most confusing screen**?

## Session C: a run without a tank (1 to 2 hours)

New run, three heroes with **no Brannoc and no Garrow**. Play until it ends or Act 1 does.

- Did the team feel **doomed from the start**, or did it have a plan that worked (burst, healing, control)?
- What did you **place differently** without a tank?
- Did the draft **warn you** (build 28), and was the warning right?

## Session D: someone new (about 45 minutes, build 28)

Ask someone who has **never seen the game** to play from the title screen. Give them **no instructions** beyond "it's a game where you place heroes and watch them fight." Sit beside them and **say nothing** unless they're completely stuck for two minutes; note each time you had to help.

Write down:
- Where did they **stop or hesitate**, and for how long?
- What did they **say out loud** ("what does this do?", "why did he die?")?
- What did they **misread** (a number, an icon, a tag, who was attacking whom)?
- Did they understand **vows and deeds** by the end?
- At the end, ask: **what was the game about?** and **would you play again?** Write their words.

## Session E: pixel art (about 10 minutes)

Settings > Testing tools on, then in any two fights turn **Pixel art (for testing)** on, then off. Look at `art/look-tests/pixel_act1_vs_vector.png` and `pixel_lineup.png` beside it (the finished look, not the filter).

- Does the game feel **better or worse** as pixel art?
- Is a fight **easier or harder to read**?
- Painted (the style guide's direction) or pixel art (the style guide's Question SF)?

## Throughout: reading a fight (every session)

Keep these in mind in every fight; note any time one fails:
- Can you tell **who is attacking whom**?
- Can you tell **why a hero fell**?
- Do you see **warned areas** before they land, in time to know why someone got hit?
- In **Act 2** (the Glassmere), is the **water** clear, and do you see it slowing units?
- In **Act 3** (the Shattered Crown), is the **void** clear, and do you see a unit **fall** and why?
- Are **status tags** and **numbers** readable, or a clutter?
- Is **2x speed** watchable, or too much?

## Afterwards

Fill in the template's **Overall** section last, once you've slept on it: is a fight fun to watch? Is a run fun to play? What one thing would you change first? Then hand it back, and the findings go into the plans with their Decisions.
