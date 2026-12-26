---
name: platelet
description: Draw or change pixel art for a game (props, people, buildings, trees, effects, animations) with the platelet command. Use for any new or changed sprite, and to show the user pictures of it.
---

# Pixel art with platelet

1. Run `platelet guide` once. It is the whole language on one page. `platelet guide forest` (or `sunlit`)
   lists the colors, and `platelet guide folk` (or `building`, `nature`) what a kit can do.
2. Begin with `platelet new NAME --style forest --kind person`, or copy the closest one of the
   [examples](https://github.com/corasan/platelet/tree/main/examples).
3. Change one thing, run `platelet look NAME.platelet`, and open the picture that it names. It shows the asset
   enlarged, in the game at its real size, at night, as a shape, from all sides, in motion, and what changed.
   This takes less than a second, so look after every change. A large building
   in the style sunlit takes 2 to 5 seconds, but `--near PART` shows one part up close, day and night, in 1.
   For a building, follow "Detail" in `platelet guide`, and don't stop while a wall or a roof is still bare.
   Then put it beside art of the game that has the same kind and size: `platelet look NAME.platelet --like art/cottage.png`.
   Work on the red squares and on every line that doesn't say "alike", unless the difference is what you want.
   Bare metal and glass: `metal=1 gloss=.7 brush=.4 dent=.9` in a `paint`, and `around space` (or `day`, `hall`) for what they
   mirror. If it looks like plaster or stone, `metal` is missing or the plates don't lean. If it looks like a new car, lower `gloss`.
4. Put everything that could be carried away or that turns into `loose { }`, so that platelet tells you what runs into it. Let walls end inside of their roof: platelet also tells you where light falls through between two parts.
   Fix every line that begins with `-` or a number in brackets. The numbers are drawn at their spot in the picture.
   Then look for what no check knows. Go over all sides with `--dir` and `--near PART`, and ask of every rope, pole,
   beam and tool: where does it begin, where does it end, what holds it, and could it move? A rope that ends in a
   wheel is a mistake even when it only looks like that from one side. Never explain a note away, and don't
   show the user a picture while one is left.
5. Show the user the sheet early, before the details. For motion send `platelet gif NAME.platelet --pose walk`.
   When it is a matter of taste, let them choose: `platelet look NAME.platelet --vary roof=red,blue,thatch`.
6. Export into the game, and commit the `.platelet` file beside it, because the pictures can always be made again:
   - Everything in one atlas: `platelet export NAME.platelet --to atlas --out assets`
   - Sun and sky apart, for a game that lights its sprites: `platelet export NAME.platelet --to relight --out pixel`
   - A scene for Godot: `platelet export NAME.platelet --to godot --out sprites/NAME`

Judge it at real size first. A good shape in SHAPE and a clear outline in GAME matter more than details.
Never change the exported PNG files by hand. Use a `stamp` for single pixels.
