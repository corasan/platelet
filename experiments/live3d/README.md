# Live 3D as pixel art

An experiment: how far do 3D models from Blender and a Platelet style get when a game draws them live, with no sprites at all?
A gunship, a space station and a fuel pod move, turn, shoot and blow up in Godot at 480x270, and every pixel has a color of
[deepspace.platelet](deepspace.platelet).

![The gunship flies past the station](pictures/station.png)
![A fuel pod blows up and lights the station](pictures/explosion.png)

Open the folder `godot` with Godot 4.8 (Forward+) and press play. The demo flies by itself until you press an arrow key.

| key | |
|---|---|
| 1, 2, 3 | plain 3D, pixels the simple way, pixels that hold still |
| arrows, space | fly and shoot |
| C | camera without or with perspective |
| L | lines on and off |
| T, H | back to the tour, hide the help |

## How a pixel gets its color

A usual filter takes a finished 3D picture and squeezes it into a palette. By then it is too late: dark red metal in the
shade and brown metal in the sun can have the same color. So here the models never make a color.

1. **Models only say what they are.** `paint.gdshader` writes two numbers: the ramp of the style (`hull`, `rust`, `glass`)
   and how much light falls there. Blender names a material after its ramp, and that is the whole link between the two.
2. **A vote makes one pixel.** The scene is drawn four times as wide and high. Of the 16 samples in a pixel the most
   common ramp wins, and only its light is averaged. Averaging colors would give mud between two materials.
3. **Light becomes a step.** The average picks one of the six colors of the ramp, as in Platelet itself. Lines at edges
   and corners are part of the light at this point, so they are a darker step of the same ramp and not a black pen.
4. **Colored light changes the ramp.** Fire moves a surface to the ramp `ember`, an engine moves it to `frost`. The
   colors stay in the palette, even in an explosion.

`pixelate.glsl` does steps 2 to 4 on the graphics card, and `pixelate.gd` plugs it into Godot as a compositor effect.
That is a hook which runs after the scene is drawn and can read its color, depth, normals and movement.

## Why it doesn't shimmer

With so few pixels, a thin bar falls between two of them and blinks while it moves. Four cures work together:

| cure | what it does |
|---|---|
| `block` | the vote above. One sample for each pixel hits a detail or misses it, 16 know how much of it is there |
| `wire` | a bar thinner than a pixel is drawn one pixel wide. `wire.gdshader` pushes its corners outwards |
| `hold` | a pixel remembers its step and its ramp, and only changes when the new value is clearly past the border. The memory follows the movement of the surface |
| `grid` | things and the camera slide by whole pixels, and slow turns happen in steps of two pixels at the rim, like drawn frames |

![Left one sample for each pixel, right all four cures. The bars of the crane and the mast stay whole](pictures/compare.png)

`tools/shimmer.tscn` measures it. A flicker is a pixel that changes and gets its old color back within three frames, while
nothing moves more than about a quarter of a pixel in a frame. The numbers are flickers for each 1000 pixels and frame.

| cures | camera slides | ship turns | ship drifts | perspective |
|---|---|---|---|---|
| none, one sample for each pixel | 43.0 | 20.9 | 17.3 | 7.8 |
| `block` | 38.1 | 31.4 | 20.2 | 24.1 |
| `block`, `wire` | 36.1 | 31.3 | 20.2 | 23.7 |
| `block`, `wire`, `hold` | 10.1 | 10.9 | 12.7 | 2.3 |
| all four | 1.9 | 1.9 | 0.2 | 2.3 |

`hold` and `grid` make the picture calm. `block` and `wire` are there for the detail: they keep bars and small parts whole,
and so there is more in the picture that could flicker. Without the other two they often make it worse.

`grid` needs a camera without perspective. With perspective everything changes its size all the time, so there only the first
three cures work.

## Files

| | |
|---|---|
| `deepspace.platelet` | the style. `platelet palette deepspace --out godot/pixel/palette.json` writes it for the game |
| `models/*.py` | the models, as scripts for Blender 5.3: `pip install bpy`, then `python3 ship.py`. `DRAFT=1` is quick |
| `models/clash.py` | moves all parts through their range and names those that run into each other |
| `godot/pixel` | the part that another game could take: shaders, compositor effect, palette, grid |
| `godot/game` | the demo itself |
| `godot/tools` | `film.tscn` saves frames, `shimmer.tscn` measures |

## Limits

- It needs Forward+, because the lines use the normals that only this renderer keeps. That leaves out web and older phones.
- See-through things don't work, since a pixel belongs to one ramp. Fire and smoke are solid shapes with holes instead.
- The speed on a real graphics card is not measured yet. All pictures here were drawn without one, by a processor.
- With perspective the edges of turning things still crawl a little.
- A style can have up to 32 ramps.
