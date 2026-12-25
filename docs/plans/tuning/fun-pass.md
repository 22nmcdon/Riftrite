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

**Still open:** going without items costs a bot nothing, since the shards go to relics instead; a team without a tank still wins about half as often as one with.

## 4. What it changes in the older plans

- `design/loadout/README.md`, rule 2 (shops don't filter): still true that nothing is ruled out; offers now lean.
- `design/rebuild-combos.md`, no combo readouts: unchanged. Cards name no numbers they didn't.
- `phases/rebuild-phase8-acts.md`, Decision 11 (any two losses end the run): two losses still do, but a boss gives one back.
- `phases/easy-start.md`, Decisions 1 to 16 (fight sizes): the encounters are as they were; `day_strength_bp` sits over them.
- `design/upgrade-pools.md`: the stacking shares and the pick's odds, above.
- `design/rebuild-heroes.md`: the deeds' thresholds, above.

## 5. Screens it needs (for the look's redesign)

- **Placement:** mark the vanguard as heroes are dragged (`Vanguard.holder(content, formation)`), with what it gains.
- **Offers:** an item or relic card can say which thread it shares and with whom (`run.threads.shared(state, id)`, `heroes_on`).
- **The start:** the relic choice shows on the day screen before the route; it could be its own scene.
- **The result:** the loss's three sentences have a plain label (`ArenaScreen.result_story`).
- **The loadout on day 1** is a screen with nothing on it unless something was bought or found: skip straight to placement when nothing is owned.
