# platelet on one page

An asset is a small text file. platelet builds it out of shapes in 3D and draws it pixel by pixel in
the style of a game, from every side and in every pose. You never count pixels, except in a stamp.

    platelet new lantern --style forest      writes lantern.platelet to start from
    platelet look lantern.platelet                   ONE picture with everything, in milliseconds
    platelet guide forest                    the colors and paints of a style (also: sunlit, plain)
    platelet guide folk                           what a kit can do (also: building, nature, gothic, clutter)

Work like this: change one thing, look, read the notes, repeat. Show the user the sheet or
`platelet gif` early, and `--vary roof=red,blue` when it is a matter of taste.

## Space
In the picture x runs to the lower right, y to the lower left and z up. The ground is z=0. So you see
the front (+x) on the right, the side +y on the left, where the sun shines, and the top. A person looks
along +x and is turned for every side. Points are `(1, 0, .5)` or `1,0,.5`, sizes are `(x, y, z)`.
`person` is the height of a grown-up in this style, so `.5 * person` is a table in every style.

## Shapes
```platelet
style forest
part post { box on=(0, 0, 0) size=(.1, .1, .9) round=.02 taper=.7 paint=wood }
part lamp {
  box at=(.25, 0, .72) size=(.12, .12, .16) paint=glowglass
  mirror { rod from=(.31, .06, .62) to=(.31, .06, .82) r=.012 paint=iron }
}
part arm { rod from=(0, 0, .86) to=(.25, 0, .86) r=.022 paint=iron }
part hook { tube path=[(.25, 0, .86), (.27, 0, .83), (.25, 0, .80)] r=.012 paint=iron }
```
| shape | arguments |
|---|---|
| `box` | `size=x,y,z` `round=` `taper=.6` (smaller at the top) |
| `ball` | `r=.2` or `r=x,y,z` |
| `rod` (round ends), `can` (flat ends), `cone` | `from= to= r= r2=` or `h= r=` |
| `ring` | `r= thick=` |
| `prism` (a gable), `beam` | `size= ridge=x|y`, and for a beam `from= to= size=wide,thick` |
| `tube` | `path=[points] r=.02` or `r=[.02, .01]` `bends=4` |
| `lathe` | `path=[(radius, height), ...]` turned around the middle, `sides=8` for corners: barrels, pots, wells |
| `plate` | `path=[(along, height), ...]` an outline cut from a board, `thick=`: flags, arches, stars. `cut plate` makes a window |
| `leaves` | `size= count=200 leaf=2 fill=.35 shape=ball|cone`: a crown out of single leaves |
| `grow oak`, `grow pine` | a whole tree: `at= tall= seed= paint=bark leaves=oakleaves`, see below |
| `boulder` | `on= size= seed= cuts=15 lean= layers=1`: a rock with broken faces, each seed another one. Fewer `cuts` make larger faces, `lean=.2,0` slopes its top, `layers=0` leaves out the ledges |
| `sheet` | `size=long,wide sag=.2 wave=.03 folds=5`: cloth that hangs between poles, such as an awning or a tent |
| `tiles` | `size=long,slope tile=.25,.3 loose=.5 seed=`: single slates or boards that overlap. y runs up from the eave |

Everywhere: `on=` puts the foot there, `at=` the middle. `turn=30` or `turn=x,y,z` in degrees,
`blend=.03` melts into the shape before it, `paint=`.
`cut box ...` takes away and `keep box ...` leaves only what is inside, both only in this block.
`place at= turn= about= scale= { }` moves a group. `mirror { }` draws it on the left and the right,
with `side` as 1 and -1.
`part name { }` is a thing with its own outline and name in the notes. `layer name { }` also becomes
a sprite of its own, so that a game can swap it (sword, hat).

`loose { }` holds something that somebody could carry away or that turns: a barrel, a tool, a mill wheel.
Nothing may run into it, and every look tells you when something does. The things of `clutter` are loose already.
Put your own into it as well: `loose { part anvil { ... } }`. The part around a `loose` may hold it, like an
axle its wheel. If it belongs in another part, name that one: `loose meets=water { part millwheel { ... } }`.
What hangs on a rope is looked at without it. Two parts of a building may always share room.

Let a wall end inside of its roof, not below it. A gable that is a little flatter than its roof leaves a slit, and
the grass behind the house shows in it. Every look tells you from all sides where light falls through like this.

## Color
`paint=red` takes a ramp of the style: six steps from dark (0) to light (5). The light picks the step.
```platelet
style sunlit
paint oakwood = planks color=oak base=1.8 rough=.6 size=(.2, 2, .2)
paint roofing = shingles color=tile also=moss moss=.2
box on=0,0,0 size=(2, 2, 1.2) paint=oakwood
prism on=(0, 0, 1.2) size=(2.4, 2.4, 1) paint=roofing
```
Materials: plain cloth stone brick wood planks shingles thatch metal hair skin plaster moss glass mail
dirt rock bark, and with their own light: glow crystal burning. `stained` is glass in lead: its six steps are six colors.
`base` is the step in half light, `span` the contrast, `rough` the grain, `low`/`high` the limits,
`age` how much weather it shows (0 is new: no lichen, rain streaks or worn edges), `stripe=.28` stripes with `also`,
`vary` how much single stones, shingles and boards differ in color (1; 0 is all alike),
`also` a second ramp (moss, joints, or without `moss=` one stone or shingle in six), `wear` and `moss` from 0 to 1, `size` one plank or stone.
Bare metal and glass show what is around them, in styles with `finish relight` (`sunlit`). All four go from 0 to 1, and
without them nothing shines:
| paint | arguments |
|---|---|
| bare metal, glass | `metal=` 0 a coat of paint, 1 bare metal, `gloss=` 0 matte, 1 a mirror, `brush=` fine level lines, `dent=` how uneven the sheet is |

`around day`, `around space` or `around hall` says what they mirror. Change it with `above= band= below= horizon=` (colors),
`bright=1.5` (the band) and `glide=.03` (how much the light moves along a long wall).
```platelet
style sunlit
around space
floats
paint hull = plain color=steel base=4.4 rough=.1 metal=1 gloss=.7 brush=.4 dent=.9
paint chrome = plain color=steel base=5 rough=0 metal=1 gloss=.85
paint dome = glass color=window base=.5 size=9 gloss=.9
for i in 0..4 { part plate_ { box at=(0, i * 1.24 - 1.8, 1) size=(.2, 1.2, 1.9) turn=(0, rand(i) * 4 - 2, rand(i, 2) * 4 - 2) paint=hull } }
part tank { can on=(-1.3, 0, 0) r=.7 h=2.6 round=.2 paint=chrome }
part eye { ball at=(-1.3, 0, 2.6) r=.5 paint=dome }
```
Metal mirrors in its own color, so give it a light one. Let every plate lean by about 2 degrees, or all of them mirror the
same place. Worn metal has a `gloss` of .5 to .7, with one or two polished things beside it. See `examples/hull.platelet`.

A style with a palette never shows another color. `#a04030` works as a color and becomes a ramp.

## Detail
A building with bare walls and roofs looks cheap, however good the light is. Work from large to small, and
look after each step. `platelet look house.platelet --near portal` shows one part up close by day and night
(also `--near 40,-30`, a place in the picture), and is much quicker than the whole sheet.
1. The outline: one idea that is seen from far away, such as a tall bay, a row of arches, corner towers.
2. Depth: `cut` real holes and set the glass, the door and the walk back into the wall. Let floors, sills,
   bands and beams stick out. Shadows then draw the lines for you.
3. Edges: a foot, corner stones, a board along the gable, something on the ridge and on every tip.
4. Every large face gets something of its own: a window, a dormer, a band, a flag, ivy. The note "is bare" says where.
5. Life: three or four things from `use clutter` in one or two groups, and one `lamp at= power=9` at the door.
6. Compare. `platelet look mill.platelet --like PICTURE` (a PNG, or a folder from `--to relight`) puts both
   side by side, says in numbers what is different, and marks in red where yours is emptier. Take something of the
   same kind and size. It measures how much there is to see, not whether it looks good, so judge the shapes yourself.

Set `size=` of stones and shingles so that one piece is 6 to 12 pixels wide. Things that are made of pieces look
best when they are: single boards in a `for` with a little `rand` in each, single stones in an arch, `tiles` on a roof.
Copy from `examples/watermill.platelet` (a house), `ruin` (stone, a statue, a tree), `herbalist` (many
small things) and `gothic_*`.

```platelet
style sunlit
use trees
use clutter
old_oak at=(-2, -2, 0) tall=6 seed=5
boulder on=(1.6, -.6, 0) size=(1.4, 1.1, 1) seed=4 paint=crag
stall at=(.4, 1.6, 0) goods=[redfruit, greenfruit]
place at=(3.4, 1, 1) { tiles at=(0, 0, 0) turn=(45, 0, 180) size=(1.6, 1.2) tile=(.22, .3) paint=slates }
floats
```
`use trees` has old_oak young_oak autumn_oak birch willow apple dead_tree spruce, each with `tall=` and `seed=`.
They are short for `grow`, whose other handles are `r reach lean limbs levels wild droop open clear leaf count spread
bare twigs fruit fruits`. `platelet look FILE --vary seed=1,2,3,4` helps to pick one, when the file has `param seed = 1`.
`use clutter` has barrel crate sack bench bush pot logs ivy basket pumpkin cartwheel awning_on stall cart paling herbs.
For rocks see `examples/outcrop.platelet`: sink large ones (`on=(0, 0, -1)`) until they lean on each other, then put
`scree` (loose stones) and `tufts` (grass) from `use nature` around the foot. The look `rock`, as in `paint crag`, has
layers and cracks of its own, and `moss=` grows on top.
`trees` and `clutter` are made for the style sunlit. For the others use `nature` and `building`.

## Motion
A `pose` gives `t`, which runs from 0 to 1 and starts again. Write motion with `t`, and the loop closes.
```platelet
style forest
pose sway frames=8 fps=8
pose open frames=4 loop=no
let a = pose == sway ? 6 * wave(t) : 0
place turn=(a, 0, 0) about=(0, 0, 1) { part sign { box at=(0, 0, .7) size=(.05, .5, .3) paint=wood } }
part bar { rod from=(0, -.4, 1) to=(0, .4, 1) r=.025 paint=iron }
```
`wave(t)` is a sine. `keys(t, [0, 10, -5])` runs through values and back, `track(t, [...])` stops at the
last. `knee(hip, foot, upper, lower, way)` finds the joint, `reach(from, to, most)` limits an arm.
`mark hand at=p` puts a point into the export. With `foot=yes` platelet checks that it doesn't slide.
Effects: `fx fire|smoke|sparks|splash|burst|slash|magic at= size=wide,tall color= count=`. They loop.

## People, houses, trees
```platelet
style forest
use folk
folk_poses
folk hair=blond cut=messy shirt=teal trousers=leather scarf=red
layer sword { rod from=hand_r to=(hand_r + grip * .45) r=.02 r2=.008 paint=steel }
```
Every pose and side works at once. Gear goes on `hand_r hand_l head neck chest hip`; `grip` is the way
the right hand points.

## Pixels by hand
For eyes, signs and marks. A stamp is tied to a point, so it follows every pose. Put `if dir == s`
around it when it belongs to one side only (`dir` is s sw w nw n ne e se).
```platelet
style forest
box on=0,0,0 size=(.4, .4, .5) paint=stone
key K=[ink, 0] R=[red, 4] G=[fire, 5, glow]
stamp rune at=(.2, 0, .3) x=-2 y=-2 {
  | .R.
  | RGR
  | .R.
}
```

## Words
`let a = 1` makes a name, `a = 2` changes it. `param open = 0` can be set from outside (`--set open=1`).
`if x > 1 { } else { }`, `for i in 0..5 { }`, `for p in [(1, 0, 0), (0, 1, 0)] { }`, `a ? b : c`.
`def leg(x, high=1) { ... }` is a command of your own: `leg x=2`. `def half(x) = x / 2` is a function.
`rand(i)` gives the same number from 0 to 1 every time, and `--seed` rolls again.
sin cos (degrees) abs min max mix(a, b, t) clamp floor round sqrt smooth noise unit turnx turny turnz.

## For the whole asset
`expect height=60,70` complains when the size in pixels is off. `views 8` or `views 4` for the sides.
`finish soft|inked|relight` when it should differ from the style. `floats` for things in the air.
`shadow no`. `use other` takes in another file. A new style: `platelet learn mygame art/*.png`.

## Into the game
    platelet export lamp.platelet --to godot --out res/lamp      SpriteFrames, normal map, scene, script
    platelet export lamp.platelet --to atlas --out assets        one atlas: sheet, data sheet, atlas.json
    platelet export barn.platelet --to relight --out buildings   sun, sky and shadow in pictures of their own
    platelet export lamp.platelet --to png --out sheets          one sheet and a JSON file for anything else
Export again as often as you like. Files that did not change are left alone, so Godot imports nothing twice.
