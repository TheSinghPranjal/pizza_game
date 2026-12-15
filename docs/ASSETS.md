# Asset specification

All art and audio is original and produced by scripts in `tool/`, so every asset can be
regenerated or restyled. Stage 2 of the build order; see `ARCHITECTURE.md` §18.

```
python3 tool/generate_art.py      # SVG → rsvg-convert → watercolour pass → WebP
python3 tool/generate_audio.py    # numpy synthesis → WAV / M4A
python3 tool/generate_data.py     # recipes, ingredients, customers, 100 levels
```

## 1. Visual guidelines

| Rule | Value |
|---|---|
| Style | Children's cookbook illustration: pencil outline, watercolour fill |
| Outline | Warm brown `#4B352A`, about 2% of the canvas, drawn twice with a small offset |
| Edge wobble | Turbulence displacement over the whole image |
| Light | Soft, from the upper left; shade lower right, highlight upper left |
| Texture | Low-frequency pigment mottling plus fine paper grain |
| Shapes | Rounded, slightly imperfect; no straight machine edges |
| Avoid | Photorealism, 3D gloss, neon, flat dashboard shapes, emoji, stock clip art |

Palette: cream `#FFF4DC`, paper `#FBE9C6`, tomato `#D9543F`, coral `#EE8B73`,
basil `#6F9E5A`, cheese `#F6CF6B`, sky `#9CC9DD`, wood `#D9A566`, dark wood `#A86F3D`.

Fonts: **Chewy** (titles, Apache 2.0) and **Mali** (text, OFL). Licences ship beside them.

## 2. Naming

`assets/images/<family>/<subject>[_<variant>].webp`, lower snake case. The subject equals
the ID in the JSON data, so paths are derived and never typed by hand.

## 3. Inventory

| Family | Files | Size (px) | Transparent |
|---|---|---|---|
| `background/` | `kitchen`, `home`, `map` | 2560 × 1440 | No |
| `characters/` | 10 customers × `neutral`, `happy`, `worried`, `eating`; `chef_wave`, `chef_point`, `chef_cheer` | 480 × 560 | Yes |
| `ingredients/raw/` | 16 toppings, 4 cheeses, 4 sauces, 6 sauce extras, dough | 256 × 256 | Yes |
| `ingredients/prepared/` | 16 topping pieces, as they look on a pizza | 160 × 160 | Yes |
| `ingredients/cooked/` | Toasted version of each piece | 160 × 160 | Yes |
| `ingredients/bowls/` | Filled bowl per topping, cheese and sauce; `empty` | 320 × 260 | Yes |
| `equipment/` | board, peel, chopping board, rolling pin, knife, grater, pot, spoon, pan, oven, oven door, cutter, boxes, delivery crate | 256 to 900 | Yes |
| `ui/` | 9-slice panels and buttons, logo plate | varies | Yes |
| `icons/` | 30 interface icons | 128 × 128 | Yes |
| `fx/` | `flame`, `steam` sprite sheets | 8 frames of 128 × 128, one row | Yes |

Transparent images keep at least 4% clear margin, so the pencil wobble is never clipped.

## 4. Animation frames

| Animation | Technique | Frames |
|---|---|---|
| Oven flame, steam | Sprite sheet | 8 at 10 fps, looping |
| Customer mood | Cross-fade between four poses, plus breathing and hop | 4 poses |
| Chopping | Raw image split live into strips by the painter | Continuous |
| Dough, sauce, melting, crust colour, slices | `CustomPainter` | Continuous |
| Oven door, box lid, buttons | Transforms | Continuous |
| Flour, shreds, crumbs, coins | Particle pool | Continuous |

Dough and the whole pizza are painted in code because size, crust, sauce coverage, melt and
toast level vary continuously. Toppings on it use the `prepared` and `cooked` images.

## 5. Asset mapping

| Asset | Widget | Animation |
|---|---|---|
| `characters/*` | `CustomerFigure`, `ChefGuide` | Enter, breathe, mood, leave |
| `ingredients/raw/*` | `Workbench`, sauce tray | Strip splitting, drop into pot |
| `ingredients/prepared`, `cooked` | `PizzaPainter`, tickets | Cross-fade by bake level |
| `ingredients/bowls/*` | `IngredientShelf` | Bump when refilled |
| `equipment/oven`, `oven_door`, `fx/flame` | `OvenPanel` | Door, flame loop |
| `equipment/cutter`, `box_*` | `PizzaBoard` | Cut, lid close |
| `ui/*`, `icons/*` | `SketchPanel`, `SketchButton`, `GameIcon` | Press squash |

## 6. Loading strategy

1. Splash: fonts, catalog, logo, home background.
2. Entering the kitchen: only the ingredients, customers and equipment that the chosen day uses,
   decoded at display size.
3. Leaving the kitchen: that set is evicted.

## 7. Generation prompts

The shipped art comes from the script. These prompts exist so an illustrator or an image model can replace
any family without changing code. Prepend the base style to each one.

**Base style.** *Original 2D hand-drawn children's cookbook illustration, warm brown pencil outline with
slightly imperfect doubled lines, soft watercolour fill with visible pigment variation, subtle paper grain,
rounded friendly shapes, gentle light from upper left, muted cream, coral, tomato, basil, cheese-yellow and
sky palette. No text, no logos, no photorealism, no 3D gloss, no resemblance to existing game characters.*

| Asset | Prompt |
|---|---|
| `background/kitchen` | Cosy woodland-town pizzeria interior, straight-on view, 16:9. Left: door and window onto a pastel street. Middle: cream wall with a shelf of jars and herbs. Right: soft tiled wall for an oven. Lower third: plain wooden counter. Low contrast so game pieces read on top |
| `background/home` | Outside of a small corner pizzeria at golden hour, striped awning, flower boxes, hills behind, open sky for a title |
| `background/map` | Gentle illustrated countryside from above, hills, trees and a river, low contrast, space for a path |
| `characters/<customer>` | Half-length front view of a friendly anthropomorphic {animal} wearing {clothing}, {mood} expression, transparent background, 480×560. Same pose and proportions for all moods |
| Moods | neutral: small smile. happy: closed smiling eyes, open smile, blush. worried: raised brows, small wavy mouth, never angry. eating: full cheeks, holding a pizza slice |
| `characters/chef_*` | Plump brown bear chef, white hat, red neckerchief, cream apron; waving, pointing right, cheering |
| `ingredients/raw/<id>` | Single whole {ingredient}, three-quarter view, centred, transparent, 256×256 |
| `ingredients/prepared/<id>` | One {cut shape} of {ingredient} seen from directly above, transparent, 160×160 |
| `ingredients/cooked/<id>` | The same piece, gently toasted, darker at the edges |
| `ingredients/bowls/<id>` | Cream ceramic bowl heaped with prepared {ingredient}, slightly above eye level, 320×260 |
| `equipment/oven` | Front of a rounded brick pizza oven with a dark arched opening, no door, transparent, 640×520 |
| `equipment/<tool>` | Single {tool} with wooden handle, seen from above, transparent |
| `ui/panel_*` | Blank {paper or wood} panel, even borders suitable for 9-slice scaling |
| `icons/<id>` | Simple pencil-and-watercolour {symbol}, readable at 24 px |

## 8. Audio

Synthesised, mono, 44.1 kHz. Effects are WAV under 1.5 s for low latency; music is looping M4A.

Effects: `bell`, `chop`, `grate`, `dough`, `toss`, `stir`, `plop`, `sprinkle`, `oven_open`, `oven_ready`,
`cutter`, `box`, `happy`, `meh`, `sad`, `coin`, `star`, `tap`, `error`, `sizzle`, `collect`.
Music: `menu`, `kitchen`.
