# Math Garden

A gentle math game for a 7-8 year old: solve problems to earn seeds, then plant and
decorate your own garden with them. Made in Godot 4.7, sized for an iPad in landscape.

## How it plays
- **Garden** (home screen): pick a flower or a thing, pick its colors, tap the grass to
  plant it (1 seed each). Drag anything to move it. **Dig** gives the seed back, so
  rearranging is free. **Water** makes everything dance.
- **Grow Seeds!** opens the practice menu:
  - **Flower Rows (×)**: multiplication as rows of flowers. "Help me count" skip-counts
    the rows out loud: 3, 6, 9, 12.
  - **Busy Bees (+)**: bees in ten-frames; the second group flies in and we count on.
  - **Bunny Snacks (−)**: the bunny eats some carrots; count what's left.
  - **Garden Mix**, or one times table at a time (each shows 0-3 stars).
- A round is 6 problems. Each solved problem earns a seed, and finishing a round gives
  2 bonus seeds and unlocks a new flower or decoration (16 to collect).
- A wrong answer never scolds: the button wobbles and the picture counts it out with her.
  Problems she missed come back more often later.
- Problems are read aloud in a natural voice (Siri's "Nicky" on a Mac, "Samantha" or an
  Enhanced voice on iPad). Grown-ups can pick another voice and "Try it" in settings.
  iPad tip: Settings > Accessibility > Spoken Content > Voices > English lets you download
  free "Enhanced" voices (Ava and Zoe sound best), and the game picks them up automatically.

## Grown-up settings
Press and **hold** the gear on the garden screen. Choose times tables, row length,
the adding/taking-away range, read-aloud and sound, rename the garden, see progress
and tricky facts, or reset. With "Level up by herself" on, new tables unlock when
every current table has 3 stars (starts at ×2 and ×10 up to ×5, then rows up to 10,
then ×5, ×3, ×4, ×6, ×8, ×7, ×9).

## Run it
Open the folder in Godot and press F5, or:
```bash
/Applications/Godot.app/Contents/MacOS/Godot --path ~/math-garden
```

## Web build (for the iPad)
```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path ~/math-garden --export-release "Web" build/web/index.html
```
Upload everything in `build/web/` to any static web host (it's single-threaded, so no
special server headers are needed). On the iPad, open the page in Safari, then
Share > Add to Home Screen. Her garden is saved in Safari's storage on that iPad.

## Self-test
Checks thousands of generated problems, plays a full round, and saves a screenshot of
every screen to `build/shots/` (never touches the real save):
```bash
/Applications/Godot.app/Contents/MacOS/Godot --path ~/math-garden -- --selftest
```

## Files
- `scripts/game.gd`: save data, problem maker, levels, sounds (made in code), read-aloud.
- `scripts/art.gd`: all the art, drawn with shapes (no image files).
- `scripts/garden_screen.gd`, `practice_menu.gd`, `practice_screen.gd`,
  `problem_visual.gd`, `settings_screen.gd`, `main.gd`.
- Tuning (seeds per round, problems per round, unlock order) is at the top of `game.gd`.
