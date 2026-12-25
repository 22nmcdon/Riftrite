# tools/runners/

The long-running entry points: `sim_runner.gd` (fights every encounter from placed teams; the placement gate, and the tactics, paths, deeds, apexes, and builds reports) and `run_runner.gd` (plays many runs with a bot; `--jobs=N` splits them over processes). Their work is in `tools/reports/`.

## Files

| File | What it is |
| --- | --- |
| `run_runner.gd` | The run report: plays many runs with a bot and prints how they pace. |
| `feel_runner.gd` | The feel report: what a run is like to play, and which kinds of choice matter. |
| `soak.gd` | Plays whole runs looking for anything that breaks: every difficulty, random drafts, the save checked at every step, and with `--ui` every screen built along the way. |
| `sim_runner.gd` | Fights the Act 1 encounters with placed parties and reports whether placement matters. |
