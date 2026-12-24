# src/ui/app/

The app's frame: `Main` (the main scene, `main.tscn`, moving between screens), the look (`UiStyle`: colors, fonts, boxes), the art loader (`ArtFile`), and names for units in a fight.

## Files

| File | What it is |
| --- | --- |
| `art_file.gd` | Every art file the game loads: the file ArtPath names, loaded once and cached. |
| `fight_names.gd` | Display names for a fight's units, and the log's lines with them. |
| `main.gd` | The game's root: the scene behind the screen (one fading into the next), the current screen, and the hover card, tips, a toast, and the Escape menu floating over everything. |
| `main.tscn` | The main scene (project.godot's run/main_scene): a full-screen Control running main.gd. |
| `settings.gd` | The player's settings (fullscreen, fight speed, damage numbers, calmer effects, tips, testing tools), kept in user://settings.json. |
| `ui_style.gd` | The look: colors, fonts, the drawn frames for panels, cards, and buttons, and the pieces every screen shares. |
