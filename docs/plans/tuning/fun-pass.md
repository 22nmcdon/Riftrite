# The fun pass

Status: **built on `claude/gameplay-rework`, not merged.** Asked for on 2026-12-24 ("virtually free liberty to change this idea into an enjoyable game keeping the same general goal"). This file lists what it changes in the older plans, plan by plan, so those stay as they were written.

## 1. What was wrong

Measured with `tools/runners/feel_runner.gd` (the feel report): the simple-peek bot over every team the draft offers, Act 1. Bots, not people.

- **The draft decided the run.** Teams with a tank won Act 1 68% of the time, teams without one 5% (240 runs; with the faster deeds below alone, 84% and 20%; 165 of the 286 teams have no tank).
- **Choices between fights hardly mattered.** Over 140 to 160 runs each: 31% won as it was, 31% with no upgrade picks, 34% with no items, 28% with no relics, 27% with one fixed formation.
- **The curve was a wall.** Days 1 to 3: 100% of fights won; day 4: 29%; days 6 and 7: 96%. A team with nobody transformed won day 4 20% of the time, one with a hero transformed 65%, and the median first transformation was day 4.

## 2. What changed

1. **The vanguard** (`Vanguard`, `tuning.json`'s `vanguard_by_act`): the hero placed farthest forward gains flat max HP and DEF (280 and 10 in Act 1, 340 and 10, then 400 and 10). Two in one row: the tougher base kit. In runs and Practice; the sim runner's own reports don't have it.
2. **Deeds fill in about half the fights:** every path's threshold x0.55. Apex deeds as they were.
3. **Threads** (`ThreadsDef`, `data/run/threads.json`): twelve things a team can build around. Each path, item, and relic names its own. Shops, relic choices, and the Magpie draw an offer that shares one with the team 6 times to 2 for one with no thread and 1 for one that only has others. A thread counts for the team if a path runs on it, or two held items or relics do.
4. **A relic to start with** (`Offers.start_relics`, `act.json`'s `start_relics`): one of three rares, each on a different thread of the team's where it can be.
5. **Picks that count:** stacking cards lock in a fifth of the stat (it was a tenth; CRIT two fifths, it was a quarter), and 65% of the time a hero's card comes from its path's own cards (`path_card_pct`).
6. **Items rank up sooner:** charms 2 then 4 won fights (4, 8), gambits 2, 4 (3, 6), sigils 6, 15 casts (10, 25), tactics 40s, 100s (60s, 180s).
7. **Each day has its strength** (`day_strength_bp`): the enemies' HP and ATK by day, so a fight that comes on days 4 and 6 isn't the same fight twice.
8. **A boss gives a loss back** (`RunFlow._next_act`).
9. **A loss says why** (`FightStory`): how close it was, which enemy did most of the damage and with what, and who fell first.
10. **Items cost about a third less:** charms 4 (6), tactics 3 (4), sigils 5 (8), gambits 8 (12), the Magpie's charms 8 (12). At the old prices a bot that bought none won more (68% to 62%): the shards did more as relics. Act 1's strengths went up half a step on days 4 to 7 to take it back.
11. **The difficulties step up again** (`TierDef`, `data/run/tiers.json`). With faster deeds and the vanguard all six played alike in Act 1 (62 to 67%). Each now adds, over what it did:
    - Twisted: a rift modifier (the Rift Tears' own) on days 4 and 6 of every act.
    - Hardened: one on days 3 and 5.
    - Long Oaths: one on day 2, deeds a quarter longer (it was a tenth), and no loss back from a boss.
    - It Learns: two on the boss's day.
    - Veiled: one on day 1, and a second on days 3 to 6.
    - Each of the five: enemies' HP and ATK 3% over the one before. The modifiers alone made fights different, not harder: over 36 to 48 runs each, 62, 60, 60, and 58% of Act 1 for the first four.
    `Offers.tier_modifiers` draws them; the fight's card names them. `camps.json`'s modifier texts no longer say "tomorrow", since they now also show on the day itself.
12. **One command a fight** (`Commands`, `FightSetup.orders`; Noah's yes, 2026-12-26). At a moment you choose, a hero uses their signature: free, at once (no cast), even Stunned, over whatever their tactic waits for, and 50% stronger (`tuning.json`'s `command_power_bp`). With nobody in reach they wait, and you can call someone else; if they fall first, the command isn't spent. It can be given while paused.
    - It's an input like a placement: the setup's orders (a tick and a hero) replay exactly, and the log says ORDER, then a FIRE noted "on your command".
    - A run's fight can't be commanded where it's been watched already, so a restart isn't a second try. In Practice a restart clears it.
    - What it's worth, Act 1 (48 runs each): 62% without it, 65% on a random hero at a random moment, 75% with perfect timing (`feel_runner.gd --command=random|best`). So when matters more than having it. Bots never use it otherwise: every other number here is without it.

## 3. What it did

The same bot, the same measure:

| | Before | After |
| --- | --- | --- |
| Act 1 won (every team) | 31% | 62% (104 runs) |
| with a tank, without | 68%, 5% (240 runs) | 86%, 45% |
| Fights won, days 1 to 7 | 100 100 100 29 54 96 96 | 100 100 100 92 80 83 65 |
| Median first transformation | day 4 | day 2 to 3 |
| Act 1 won without picks, relics, items | 31, 28, 34 (of 31) | 48, 41, 64 (of 59; 64 runs each, before the vanguard's last change) |

Runs that beat Act 1 now lose across Acts 2 and 3 instead of coasting: 5 of 32 won the whole run.

That was before the item prices. After them, and Act 1's strengths with them: 62% of Act 1 (104 runs), by day 100 100 100 83 88 84 66, with a tank 88%, without 43%. The same bot with no tactics or gambits won 76% before the strengths moved, against 69% with them: it hands orders out blind, so they can hurt. Charms and sigils beat going without by about 8 points.

The difficulties, the same bot (all three acts; 48 runs each, 36 for the last two):

| Difficulty | Act 1 won | Runs won |
| --- | --- | --- |
| The Rift | 62% | 25% |
| Twisted | 56% | 21% |
| Hardened | 50% | 17% |
| Long Oaths | 48% | 15% |
| It Learns | 28% | 8% |
| Veiled | 19% | 3% |

Between neighbours a step is about the size of the noise (7 points); the slope isn't. Veiled also hides what a person would plan around, which a bot never reads.

**Still open:** a team without a tank still wins about half as often as one with.

## 4. What it changes in the older plans

- `design/loadout/README.md`, rule 2 (shops don't filter): still true that nothing is ruled out; offers now lean.
- `design/rebuild-combos.md`, no combo readouts: unchanged. Cards name no numbers they didn't.
- `phases/rebuild-phase8-acts.md`, Decision 11 (any two losses end the run): two losses still do, but a boss gives one back.
- `phases/easy-start.md`, Decisions 1 to 16 (fight sizes): the encounters are as they were; `day_strength_bp` sits over them.
- `phases/finish-plan.md`, item 4 (the difficulty tiers): what each adds is above, and "never by raising an enemy's stats" (`TierDef`) no longer holds: 3% a tier.
- `docs/design.md`, "Fights are watched, not played" (and `rebuild-phase3-fight-sandbox.md`'s fight controls): placement is still the skill, with one command a fight on top.
- `design/upgrade-pools.md`: the stacking shares and the pick's odds, above.
- `design/rebuild-heroes.md`: the deeds' thresholds, above.

## 5. Screens it needs (for the look's redesign)

- **The fight:** the command needs a place near the heroes: a button and key for each (`CommandBar`, a widget that only reads the `FightPlayer` and emits `hero_called`), who's waiting for a target, and who answered. The rules are all in `Commands` and `FightPlayer.order`, so the control can move or be redrawn freely.
- **Placement:** mark the vanguard as heroes are dragged (`Vanguard.holder(content, formation)`), with what it gains.
- **Offers:** an item or relic card can say which thread it shares and with whom (`run.threads.shared(state, id)`, `heroes_on`).
- **The start:** the relic choice shows on the day screen before the route; it could be its own scene.
- **A fight's card on a harder difficulty** names the day's rift modifiers (`Offers.tier_modifiers`), under the enemies.
- **The result:** the loss's three sentences have a plain label (`ArenaScreen.result_story`).
- **The loadout on day 1** is a screen with nothing on it unless something was bought or found: skip straight to placement when nothing is owned.

## 6. Bringing it together with `claude/painted-look`

Checked 2026-12-26: the two branches clash in only `arena_screen.gd` and `run_day_screen.gd`. Take the painted layout in both, then put these back:

- **The command**, on the painted `HeroBar`: connect `hero_bar.command_given` to `ArenaScreen.command`, set `player.once = run_session != null` in `start_fight`, and each frame call `show_command(id, state, unit.signature.def.name, tip)`. `CommandBar` is then not needed on the screen; its `refresh` holds the same cases:
  - spent (`sim.command_spent`): USED for `sim.commanded`, NONE for the others.
  - called and waiting (`signature.ordered`, or the setup's last order is for the next tick): WAITING.
  - `player.order_problem(id)` is empty: READY. Otherwise WAITING, or NONE for a hero with no signature or who fell.
  - Keys Q, W, and E go to the heroes in the bar's order. "Watch again" is `restart.bind(true)`.
- **The loss's story:** `result_story` in the result.
- **The day screen:** the start's relic choice before the route, and the day's rift modifiers on each fight card (`Offers.tier_modifiers`).
