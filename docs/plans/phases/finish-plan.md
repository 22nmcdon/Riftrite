# Finishing Riftrite

Status: **in progress (2026-12-24).** The playtester asked for the finished game: all three acts, free licensed art first but swappable (AI-made art may come later), downloads before any store, and no audio. It takes over from `playtest-ready.md`, whose parts it builds (PR-1 to PR-4 and PR-6; PR-5, sound, is out), and it brings in what the other plans left for "later".

**Finished means:** someone who has never seen the game can download it, learn it from inside it, play a run through all three acts or lose trying, see what they found and unlocked, and want another run; every screen looks made for the game; and nothing says "for testing" or shows a placeholder.

## What was already there

The sim, thirteen heroes with 39 paths and 78 apexes, three acts with their bosses, endless, relics, items, upgrades, bonds, camp, events, saves, the bots, and a green suite (about 1,900 tests). What was missing is what a player meets first: menus, words, looks, teaching, and a reason to come back.

## Parts, in order

| Part | What it builds | Finished when |
| --- | --- | --- |
| **F-1. Figures** | Art packs (`art/packs/`, the top one wins, file by file) and the first one, `riftkit`: every hero form, apex, companion, enemy, and boss, animated (idle, walk, attack, cast, hit, fall), with portraits | No figure is a placeholder; a new pack replaces any of it without code |
| **F-2. Fights you can read** | `playtest-ready.md` PR-3: bigger figures, tags and names that don't collide, hits you can see, the void as sky, each act's own ground and sky, status icons | A crowded fight at 1x can be followed; each act looks like its own place |
| **F-3. The shell** | PR-1: the Escape menu, settings, abandon run, testing tools behind a setting; the title | A player never meets a developer's word or a dead end |
| **F-4. Every screen** | The run's screens laid out to fill the window and drawn over scenes: the draft and vows, the route, loadout, picks, nodes, camp, events, the shops, the end; Practice's list; PR-2's words and PR-4's tank note | Each screen reads at a glance at 1080p, with nothing cut off |
| **F-5. Learning the game** | Short tips the first time each thing appears, a glossary of keywords on hover, a How to play screen | Someone new gets through Act 1's first days without outside help |
| **F-6. Coming back** | Difficulty tiers, unlocks (variety only, never stats), the Codex, run history | A won run opens something; the Codex fills |
| **F-7. Balance and bugs** | Bot runs through every act and tier, long soak runs for crashes, saves from every point | The bands in the tuning plans hold; no crash in hundreds of runs |
| **F-8. The builds** | Version, icon, how-to-play, credits, Windows and Mac downloads | Both open and play a whole fight |

## Decisions

1. **`playtest-ready.md`'s questions take their proposed answers,** since the playtester asked for the game to be finished: testing tools off by default (PA), bigger figures rather than a camera (PC), abandoning counts as a loss (PD), a deed as a bar and a percent (PE). No sound (PB): audio is out.
2. **Nothing in F-1 to F-5 changes a fight or a run.** The bench's fingerprints and the run report stay where they are. F-6 adds rules only through difficulty tiers; F-7 changes numbers, with the bots' runs to show why.
3. **Art comes in packs** (`asset-contract.md`, section 11): the look can change file by file, or all at once.

4. **The difficulty tiers** (F-6; `rebuild-enemies.md` section 8, its named modifiers in order of how hard they bite, and one of our own, Hardened). Each adds to the ones below it, and opens when the one before is won (the last act's boss beaten). They are data, `data/run/tiers.json`; the numbers are tuning values:

   | Tier | What it adds |
   | --- | --- |
   | The Rift | nothing: the game as it's tuned |
   | Twisted | specialized enemies from day 3 of every act, at least half of them |
   | Hardened | two upgrades on every elite |
   | Long Oaths | deeds take a tenth longer |
   | It Learns | the rift learns for every elite and boss, in every act |
   | Veiled | what's specialized, upgraded, or learned isn't told before the fight |

5. **Every hero, item, and relic is open from the start.** The thirteen heroes have always been, and hiding them now would only take something away. What a won run opens is the next difficulty; what every run fills is the Codex.
6. **The pack draws the screens too:** each has its own scene (`asset-contract.md`, section 11). The uploaded shops, keepers, item icons, and map nodes stay as they are and sit over them.
7. **The game doesn't try its data on opening.** `RunContent`'s checks (every card on every hero, about ten seconds) run in the tests and tools, not when a player starts a run.

## Questions

- **FA. The look of the figures:** the riftkit pack (free 3D characters drawn with the style guide's ink line and gold light) or something else? Waiting on the playtester's eye.

## F-7: what the runs showed

- **The normal rift hasn't moved.** The bench's 30 fingerprints and the random bot's run report are the same, line for line, as before the finishing plan.
- **The difficulties, by the simple bot** (80 runs each on the same seeds, drafting; runs won, and Act 1 won). The first numbers had a cliff: a quarter longer on every deed pushed most first transformations past day 4, and Act 1 went from 68% to 36%. A tenth keeps the step a step. Hardened's one upgrade changed nothing the runs could show, so it's two.

  | Difficulty | Runs won | Act 1 won |
  | --- | --- | --- |
  | The Rift | 21% | 72% |
  | Twisted | 13% | 67% |
  | Hardened | 10% | 65% |
  | Long Oaths | 10% | 51% |
  | It Learns, and Veiled | 11% | 48% |

  Veiled hides words, not numbers, so a bot can't tell it from It Learns.
- **The soak** (`tools/runners/soak.gd`) played whole runs through the real screens, in every difficulty, into endless. It found: a fight's result with thralls on the heroes' side, a path's own snowball on the day screen, Dig In's rock refused at camp, and a Trapper's snare on a rock (the Tide Choir) keeping Maren off the board and the fight from starting. All fixed, each with a test.
- **A first run, walked through with the tips on** at the window's own size, found what the screenshots (which turn tips off) hadn't: a tip as tall as the window, tips over what they were about, the draft's roster wrapping onto a second row and pushing the way on off the screen, and headings lost over bright scenes. All fixed.
