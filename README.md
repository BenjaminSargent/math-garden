# Math Garden

A gentle math game for a 7-8 year old: solve problems to earn seeds, then plant and
decorate your own garden with them. Made in Godot 4.7, sized for an iPad in landscape.

## How it plays
- It opens on a title card (made by Penny and Dad, Biscuit designed by Penny). Her first
  tap starts the game, which also lets the iPad play sound.
- The blue speaker button (garden and practice screens) mutes everything at once, for a
  classroom; tap again for sound.
- **Garden** (home screen) is a flower coloring book. Each picture (heart, fish,
  butterfly, rainbow, cat, house, snail, caterpillar, whale, giant flower) is a dotted
  outline on the lawn with pale color hints. She colors it in by planting flowers: pick
  a type, petal and middle colors, and a size (small for details, big to fill fast), then
  tap. The flower head lands where she taps. 1 seed per flower or thing.
- A bar under the sign fills as the picture gets covered. At 70% it's finished: confetti,
  a gold outline, and the next picture unlocks. **Pictures** lets her switch between
  them; there's also a **Free Garden** page for planting anything anywhere.
- After the coloring book comes the **Paint by Number** book (strawberry, ladybug, hot air
  balloon, sailboat, ice cream, mushroom house, owl, turtle, castle, rocket). Every part
  of the picture has a number, and the key above it says which flower and color goes
  there (tap a number in the key to pick it). A part only counts when it's filled with the
  right flower in the right color, and every part has to be 80% filled, so these take about
  twice as many flowers. If she plants the wrong flower on a number, Biscuit says which
  one it needs.
- After that comes **Famous Paintings**, paint by number in a picture frame: Mondrian's
  Colors, Sunflowers, Water Lilies, The Starry Night, The Great Wave, The Pearl Earring and
  the Mona Lisa (all old enough to be public domain). Finishing one says who painted it.
- Drag anything to move it. **Dig** gives the seed back, so rearranging is free.
- **Start Over** (top right, on a picture she's begun but not finished) asks first, then
  clears it and gives every seed back.
  **Water** makes everything dance.
- **Grow Seeds!** opens the practice menu:
  - **Flower Rows (×)**: multiplication as rows of flowers. "Help me count" skip-counts
    the rows out loud: 3, 6, 9, 12.
  - **Busy Bees (+)**: bees in ten-frames; the second group flies in and we count on.
  - **Bunny Snacks (−)**: the bunny eats some carrots; count what's left.
  - **Garden Mix**, or one times table at a time (×2 to ×12, each fact up to ×12).
- **Scenery.** Every screen sits in a layered scene: sky, puffy clouds, far mountains,
  hills, trees and a near strip, each layer drifting at its own speed, plus weather
  (petals, leaves, snow, sparkles). Ten scenes: the original Sunny Garden plus nine from
  Biscuit's Road Trip (Flower Meadow, Farm Fields, Rainbow Hills, Autumn Forest, Camping
  Lake, Snowy Woods, Candy Land, Jungle, Starry Night), copied into `assets/scenes/`.
  She starts with two; each finished picture unlocks the next and switches to it. The
  green mountain button in the garden picks any unlocked scene (`scripts/scenery.gd`).
- **Critters to tap.** Each scene's critters stand on the menu's lawn, and now and then
  one ambles along the garden's horizon. Tap one and it hops, spins, wiggles, grows or
  flies off with a burst of hearts, stars or notes, and Biscuit says something. Just for
  fun: no seeds (`scripts/critters.gd`).
- **Picnic Share (÷).** Division the way it's taught in 2nd–3rd grade: strawberries
  *shared* between bunny friends on plates ("Help me share" hands them out a round at a
  time, one to each plate), or put into *baskets* of a set size ("Fill baskets"), plus the
  times table backwards ("5 × ? = 30"). Every answer links back: "12 divided by 3 equals 4!
  Because 3 times 4 is 12." Dividing by 2, 5 and 10 is open from the start; another
  table's division opens once that times table has 2 stars. Answers go up to 5, then 10,
  then 12 as she gets good; after the first step up, division joins Garden Mix and story
  problems. No remainders yet. The strawberry and basket are PixelLab art in
  `assets_src/picnic/`.
- **Times-table champions.** A fact is *fluent* once she gets it right on the first try,
  within 8 seconds, twice in a row (3 × 7 and 7 × 3 count as one fact; the 8 seconds
  include Biscuit reading it out). Each table's tile shows a star for every 4 of its 12
  facts she knows fluently. At 3 stars the tile turns pink and sparkles: **Challenge!**
  That's all 12 facts, shuffled, with no counting help. All 12 right on the first try
  makes her that table's champion: a drumroll, fireworks and a fanfare, then Biscuit
  spins into a champion outfit made for that number. The tile turns gold with a crown.
  The outfits live in the wardrobe's gold Champion tab:

  | Table | Outfit | Table | Outfit |
  |---|---|---|---|
  | ×2 | Twin Star Bows | ×8 | Octopus Hat (8 arms) |
  | ×3 | Triple Scoop Hat | ×9 | Nine Lives Bell |
  | ×4 | Lucky Clover Crown | ×10 | Perfect Ten Crown (10 jewels) |
  | ×5 | Starfish Princess (tiara + shell necklace) | ×11 | Team Captain (sweatband + team scarf) |
  | ×6 | Honeybee (wings + antennae) | ×12 | Midnight Star (starry cape + clock tiara) |
  | ×7 | Rainbow Cape (7 colors) | | |

  Their art is PixelLab, kept in `assets_src/champ/`; `tools/import_champ.gd` trims it into
  `assets/art/`. `tools/wear_sheet.gd -- champ` draws Biscuit in all of them to check the fit.
  - **Story Time**: a round of story problems ("Biscuit plants 4 rows of tulips. Each row
    has 6 tulips. How many tulips does she plant?"). The picture stays hidden until she taps
    **Show me** or gets one wrong. Locked until she's ready (× up to 10 with ×2, ×5, ×10, or
    + and − up to 20). Once she's ready, regular rounds also mix in 1-3 stories, more as she
    gets them right.
- At the end of a round she sees how many she got right on the first try (a star for each,
  a sprout for ones that took another go) and the ones to remember.
- A round is 6 problems, plus 4 bonus seeds and a new flower or decoration for finishing
  (16 to collect). Harder problems grow more seeds (a "+3" floats up): 1 for easy ones like
  2 × 3 or 4 + 3, up to 5 for ones like 7 × 8 or 47 + 38, and one more for a story
  problem (`Game.seeds_for`). The first time she ever gets a fact right (first try) it gives 2
  extra; once she has mastered it (quick and right twice running) it gives just 1, for good
  (`Game.seeds_due`). A picture takes a few rounds of seeds.
- Big adding and taking away (past 20) show tens-and-ones blocks instead of bees or carrots.
  The first hint, **Line them up**, writes the problem in columns (tens over tens, ones over
  ones); **Show the steps** then works it out ones first, then tens, while the blocks move:
  ones join up, 10 ones bundle into a ten (carry the 1), or a ten breaks into 10 ones
  (borrow) and the bunny nibbles what's taken away. A wrong answer shows the steps.
- A wrong answer never scolds: the button wobbles and the picture counts it out with her.
  Problems she missed come back more often later.
- Problems are read aloud by a recorded voice built into the game ("Ruby Roo", an
  Australian voice from ElevenLabs, the same Biscuit as in Biscuit's Road Trip), so it sounds the same on every device.

## Biscuit
Biscuit, a cat girl designed by Penny (pink hair and cat ears, red dress, fluffy tail), gardens alongside her. She is animated pixel art made with
PixelLab: idle, talk, wave, cheer, happy, encourage and think clips, 9 frames each, in
`assets/biscuit/`. Her hat, glasses, scarf, medal, boots and tools are drawn on top and
follow her head as she moves. Biscuit narrates every line (she plays her talking clip
while the voice speaks), hops for right answers, cheers on streaks, encourages after misses, waves
from the menu, compliments the garden now and then, and celebrates finished pictures.
Tap Biscuit in the garden to open **Biscuit's Things**.

To bring in new PixelLab frames: download the character's ZIP, unzip it, then run
`Godot --headless --path . --script tools/import_biscuit.gd -- <unzipped folder>`.
It recolors her tail and ears pink and saves the frames plus `anchors.json`; copy the
printed head positions into `FRAME_TOP` / `FRAME_BOTTOM` in `scripts/cat.gd` if they changed.

Every correct problem counts toward Biscuit's level, up to 1260 problems for level 56 (the
numbers are `LEVEL_AT` in `scripts/cat.gd`). Each level brings one reward, celebrated on the
end-of-round card. The garden tools:

| Problems | Tool | What it does |
|---|---|---|
| 30 | Seed Bag | one tap plants a bunch of five flowers |
| 84 | Garden Plan | the Plan button sparkles where a picture still needs flowers |
| 162 | Wheelbarrow | adds a Giant flower size |
| 264 | Flower Brush | drag a finger to paint rows of flowers |

Everything else is to wear. First batch: sun hats, flower crown, bows, flower clips, star and
heart sunglasses, scarves, medal, rain boots and fairy wings, many in several colors. Second
batch (`"added": 2`), slotted in between: Santa hat, antlers, butterfly and star clips, heart
locket, bunny slippers, round glasses, angel and dragon wings, wizard and strawberry hats,
roller skates, flower necklace, bow tie, snow boots, swim goggles, unicorn horn, superhero
cape. To add more, give them problem counts in between or at the end and never move an
existing one, so nothing she has earned gets locked. `data.cat.given` lists what's been
celebrated. A save from before the second batch gets its own numbers for those (`data.cat.at`,
made once by `Game._plan_new_things`), so they all wait ahead of where she is.

New things go straight on. In Biscuit's Things she can tap to swap them; tabs sort them
into Hats, Bows, Glasses, Scarves, Boots, Wings and Tools (one of each worn at a time).
The levels and rewards live in `scripts/cat.gd`.

How her things are fitted: `tools/biscuit_layers.gd` measures her collar in every frame
and saves a skin-only layer, drawn back over scarves and medals so her chin and hands stay
in front. Her ears are redrawn over hats, the top of her head over the back of the crown,
and her hair over the arms of glasses; wings go behind her. Color versions come from
`tools/make_wear_art.gd`, which splits each thing's main color into a grey layer the game
colors in (and draws the bow, heart sunglasses and wings pixel by pixel). To check them all,
run `Godot --path . --script res://tools/wear_sheet.gd` and look in `build/wear/`.

## Adaptive difficulty (behind the scenes)
Each skill (×, +, −) keeps her last 10-20 first-try answers. At 95%+ right it steps up a
notch; under 80% it steps down a notch; then it starts counting fresh. Changes take
effect from the next round and are never announced.
- × ladder: ×2 & ×10 up to 5 in a row → +×5 → rows up to 10 → +×3 → +×4 → +×6 → +×8 → +×7 → +×9
- + and − each: up to 10 → 15 → 20 → 30 → 50 → 100 (starting at 20)

The numbers live at the top of `scripts/game.gd` (`ADAPT_*`, `MUL_LADDER`, `RANGE_LADDER`).

## Grown-up settings
Press and **hold** the gear on the garden screen. Turn automatic difficulty off to pick
times tables and ranges yourself; turn read-aloud and sounds on or off, and "Try it" to hear the voice; rename the Free
Garden; choose when story problems come up; see her current level, accuracy and tricky facts; or reset.

**Progress report** (button at the top of Grown-up settings): this week's practice (days,
problems, first-try %, minutes), a 14-day chart, each skill's level and accuracy, a
times-table map (which facts she knows, is learning, or keeps missing), adding and taking
away by size and crossing ten, the facts she finds hardest with the wrong answers she picked
and what they suggest (added instead of multiplying, one group too few, off by one...), and
her recent rounds. **Share** sends a text copy through the iPad's share menu (Messages, Mail)
or copies it. It all lives in the game's save on that device.

## Re-recording the voice
The clips live in `assets/voice/` (one small OGG per line). After changing any spoken
text in `scripts/game.gd`, or to switch voices:
```bash
cd ~/math-garden
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/voice_lines.gd
build/voice-env/bin/python tools/make_voice.py --dry-run   # how many lines and credits
build/voice-env/bin/python tools/make_voice.py
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import
```
It needs `ELEVENLABS_API_KEY` (environment, `.env`, or `~/spelling-road/.env`; never commit it).
A full re-record is about 34,000 credits, most of a month on the Starter plan.
Lines without their own clip are stitched together from number and word pieces.

## Run it
Open the folder in Godot and press F5, or:
```bash
/Applications/Godot.app/Contents/MacOS/Godot --path ~/math-garden
```

## Play on the iPad
**https://benjaminsargent.github.io/math-garden/**

Open it in Safari, then Share > Add to Home Screen. Her garden is saved in Safari's
storage on that iPad (clearing Safari's website data would erase it).

After changing the game, rebuild and republish with:
```bash
~/math-garden/tools/publish_web.sh
```
Each publish gets the next version number (shown small under the gear, and in Grown-up
Settings). The game checks for a newer version when it opens and every 5 minutes; if
there is one, a "New version! Tap to update" button appears on the garden screen.

It works without internet once it has loaded once: an offline cache (`web/sw.js`, filled
in by the publish script with every file's hash) keeps a copy of the game. With internet
the page comes from the network, so updates still arrive; with none, or wifi too slow to
answer in 4 seconds, the cached copy runs. A new version only downloads the files that
changed.

## Self-test
Checks thousands of generated problems, plays a full round, and saves a screenshot of
every screen to `build/shots/` (never touches the real save):
```bash
zsh ~/math-garden/tools/selftest.sh   # all parts side by side, about a minute
```

## Art
Everything is pixel art made with PixelLab in one style, matched to Biscuit: the hills
backdrop (sky, sun and clouds sit behind it), 8 flowers, the garden things, Biscuit's
wearables and tools, and little bits (stars, padlocks, sparkles, grass tufts). Flowers
and things come out of PixelLab with white petals/parts, and the import splits those
into a separate greyscale layer, so the game still colors them in any petal or center
color. To bring in new or redone sprites, put the PNGs (named by id, e.g. `daisy.png`,
`backdrop.png`) in a folder and run
`Godot --headless --path . --script tools/import_art.gd -- <folder>`.

## Files
- `scripts/game.gd`: save data, problem maker, levels, sounds (made in code), read-aloud.
- `scripts/art.gd`: draws the pixel-art sprites (flowers, critters, scenery) with their colors.
- `assets/art/`: the sprites, made with PixelLab; `scripts/sprite_info.gd` (generated) says where each sits in its PNG.
- `assets/fonts/Fredoka.ttf`: the rounded font (SIL Open Font License, `assets/fonts/OFL.txt`).
- `scripts/cat.gd`: Biscuit's animation, things to wear, levels and rewards; `scripts/cat_view.gd` puts her on screen.
- `scripts/pictures.gd`: the coloring-book and paint-by-number pictures (add your own: a list of
  shapes and colors; a paint-by-number picture also has a key of [flower, color] per number).
- `scripts/garden_screen.gd`, `practice_menu.gd`, `practice_screen.gd`,
  `problem_visual.gd`, `settings_screen.gd`, `report_screen.gd` (the progress report), `main.gd`.
- Tuning (seeds per round, problems per round, unlock order) is at the top of `game.gd`.
