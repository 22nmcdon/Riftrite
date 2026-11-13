# Ready to play: a playtest-ready pass

Status: **a draft for approval (2026-11-13).** No code yet. It answers the outside review of 2026-11-13: the game is complete as a system but untested on people, fights are hard to read, and developer details show on player screens. This pass changes no fight and no run's numbers: the sim, the bench's fingerprints, and the run report must not move. It ends in playtest build 28, played with `../playtest/playtest-script.md` and written up with `../playtest/findings-template.md`.

**Done when:** a new player can sit down with build 28, start a run, tell who's hitting whom in every fight, and never see a word meant for the developer; and the playtester has played the script and the findings are written into the plans.

## Why now

- **Nothing since September has been played by a person.** Gate 1 (2026-09-28) and a first read of gate 3 (2026-09-30) are the last findings in the plans; gate 2 (does each path change where you place the hero?) never closed. Ten heroes, Acts 2 and 3, apexes, endless, and enemy growth were tuned only against bots, which can't value shards or growing cards.
- **The review's readability findings hold up** (checked against build 27's screenshots): figures about 100 px tall, name and status tags overlapping in a crowd ("Pup", "Brannoc", and two pups' tags on one spot in Pup Warren), small damage numbers, Act 3's void drawn as near-black hexes (`ArenaView.VOID_FILL`, not the sky the style guide describes), and every act on Act 1's golden island.
- **Developer details show:** the seed in the top bar, three "(for testing)" toggles in the fight panel, deed lines like "Hearthwall deed 0 / 16 · +0 now", and the title still says "Act 1 of the rift is open: seven days, and Old Mother Ash at the end."
- **58% of drafted teams have no tank** (165 of 286: only Brannoc and Garrow tank), and the draft says nothing about it.

## Scope

In: what a player sees and hears, and the draft's warning. Out: anything that changes a fight, a run, or a number; new heroes, acts, items, relics, or systems; the cut list and the pillars (they come after the playtest, from what it finds: Decision 1); commissioned art and music; the Codex, unlocks, and difficulty tiers; release work (localization, controller, Steam).

## Parts (each: code, tests, green run, screenshots, commit)

### PR-1. The player's view and the testing tools

- **An Escape menu** on every screen (`PauseMenu`, `src/ui/widgets/`): Resume, Settings, Abandon run (in a run), Quit to title, Quit game. Escape opens and closes it; it pauses a fight. The hero panel's own Escape (close the panel) keeps working first.
- **Settings** (`Settings`, `src/ui/app/settings.gd`, saved to `user://settings.json`, never touching a fight): fullscreen, the default fight speed, sound volume (PR-5), and **Testing tools** (off by default, Question PA).
- **Testing tools on** shows what's for testers only: the seed (top bar), "Target lines", "Combo readout", "Pixel art" (the toggles move out of the player's panel into one "Testing" section), and the T key. **Off**, the screens show none of it; the seed is still shown in the Escape menu ("Seed 1234: put it in a bug report") so a playtester can always report one.
- **Abandon run** (Question PD): asks once ("Abandon this run? It ends as a loss."), then ends the run as lost through `RunFlow` (a new action, `abandon()`, beside `end_run()`), erases the save, and goes to the run's end screen. Records count it as a run that reached where it reached.
- Tests: the menu opens and closes on Escape and pauses a fight; settings save and load; testing tools off hides the seed and the toggles and on shows them; abandon ends the run, erases the save, and never changes a fight (`test_pause_menu.gd`, `test_settings.gd`, `tests/run/test_abandon.gd`).

### PR-2. Words on screens

- **The title:** "Three acts of the rift, then endless beyond." (or the playtester's words), with the build's number.
- **Deed lines** (`HeroBar._deed_text`, the hero panel's track): a progress bar and a percent, with the deed's own short sentence on hover; numbers only with testing tools on (Question PE). "Deadeye 7% · +13% this fight" in place of "Deadeye deed 62 / 900 · +121 now".
- **A sweep of all 45 screenshots** for developer words (ids, "for testing", raw counts, "placeholder", internal names like "boss shop" where the player sees "the Pedlar"), each fixed or moved behind testing tools. The list goes in this plan's "Built in PR-2".
- Tests: the title names the acts; a deed line has no slash and no raw count with testing tools off; `test_unit_info.gd`'s text checks still pass.

### PR-3. Fights you can read

- **Bigger figures:** `UnitToken.FIGURE_HEXES` from 1.35 to about 1.75 (tried at 1.6, 1.75, and 1.9 on the crowd screenshots; Question PC), and less empty room round the board (`ArenaView.MARGIN`, the left gutter only as wide as the log needs).
- **Tags that don't collide:** heroes keep their name plate; enemies' names show on hover and while paused, not always (the enemy panel names them). Status tags become one row of small icons-with-stacks above the HP bar (the tag text where no icon is drawn), and tokens closer than a tag's width stack their rows instead of overlapping.
- **Hits you can see:** damage numbers about 50% bigger with an ink outline, crits bigger again; a hit flashes its target white for a frame; a kill gets a short burst. Colors stay the reserved ones (style guide, section 3).
- **The void is the sky:** `ArenaView` draws void hexes as the rift's sky showing through (the backdrop texture sampled into the hexes, with a pale edge and the island's earth hanging below the edge facing the screen), not `VOID_FILL`.
- **Each act its own ground:** the board's ground, island frame, and sky are tinted by the act from the act look tests' palettes (`art/look-tests/act2_look_test`, `act3_look_test`): Act 1 as now, the Glassmere wet sage under a pale sky, the Shattered Crown crag under violet. Tints, not new art (the real art comes with commissioning).
- Tests: `test_every_encounter_plays.gd` (the board still plays exactly the sim's fight, every log kind still has a form); a crowd of six round one unit lays out its tag rows without overlap; a void fight draws no `VOID_FILL`; each act's tint is used for its fights. The bench's fingerprints don't move.

### PR-4. The draft says what a team needs

- **A tank warning** on the draft (`RunStartScreen`): once three heroes are drafted and none is a tank, a note under the team: "No tank: enemies will reach your back line quickly. Teams without a tank can win, but it's harder; Brannoc and Garrow are the tanks." It's a note, not a block.
- **Role chips** on every draft card (Tank, Damage, Support, from `HeroDef.role`), and the drafted three's roles in a line ("Tank · Damage · Support").
- Tests: the note shows for a tankless team and not otherwise; drafting is never blocked by it.

### PR-5. Sound (Question PB)

- **Placeholder sound effects,** made by a script (`tools/audio/sfx_kit.py`: simple synthesized sounds, so no license to track) into `audio/sfx/`: a hit, a crit, a heal, a Shield breaking, a death, a signature cast, an area's warning and its landing, Rift Collapse starting, a button press, a fight won and lost.
- **`FightSounds`** (`src/ui/arena/`) plays them from the same log entries `FightFx` draws, with a cap per tick so a chain or a swarm doesn't roar, and only at 1x and 2x speed (skipping is silent). A Sound bus with the volume from Settings. It reads the log, never the sim's state (rule 2).
- Tests: each log kind that should sound maps to a sound; a skip plays nothing; the cap holds in the chain bench fight's log.

### PR-6. Docs and playtest build 28

- `HOW-TO-PLAY.txt` trimmed to what a player needs to start (the rest stays in the plans), with the Escape menu and testing tools.
- `CLAUDE.md`, `design.md`, and the build order say what this pass built and that new content waits on the playtest (Decision 1).
- The screenshots (every screen, with testing tools off, and one with them on), the full suite, and playtest build 28.

## Decisions (proposed; the playtester's approval makes them)

1. **New systems and content are frozen** until the playtest of build 28 is written into the plans. Fixes, readability, and what the findings ask for are not frozen.
2. **Nothing in this pass changes a fight or a run:** the bench's fingerprints, `test_every_encounter_plays.gd`, and the run report stay as they are.
3. **Testing tools are a setting, not a build:** the same build serves players and testers.

## Questions

- **PA. Testing tools in build 28:** off by default (the playtester sees what a player sees, and turns them on in Settings) or on? Proposed: **off**.
- **PB. Sound in this pass:** placeholder synthesized effects now (PR-5), or leave sound for the art and audio pass? Proposed: **now**; it does much of "who's hitting whom".
- **PC. Figure size:** bigger figures (more overlap in a crowd, simplest) or a camera that zooms on the fighting (more work, and a new thing to read)? Proposed: **bigger figures first**, judged in the playtest.
- **PD. Abandon run:** a loss that counts in the records, or a run that never happened? Proposed: **a loss**, recorded where it reached.
- **PE. Deed lines:** percent and a bar (proposed), or keep the numbers with their unit ("62 of 900 damage from 4+ hexes")?

## Order of work

PR-1, PR-2, PR-3, PR-4, PR-5, PR-6. PR-1 and PR-2 are small and clear the screens first; PR-3 is the biggest. Each part ends with the screenshots so the playtester can follow along.
