# sprig

Pixel art for AI agents. An agent writes a small text file, and sprig draws it in the style of a game in
milliseconds: from eight sides, in every pose, on one picture that both the agent and you can judge.

```
sprig look examples/tent.sprig       one picture with every view, and a list of defects
sprig gif examples/campfire.sprig
sprig export examples/tent.sprig --to godot --out sprites/tent
sprig guide                          the whole language on one page
```

It has no dependencies, needs no graphics card, and is a single file of about 2 MB.

## Install

With [Blood](https://blood-lang.org) 0.0.22 and Python 3:

```
curl -fsSL https://blood-lang.org/install.sh -o install.sh && sh install.sh --version 0.0.22
./tools/build.sh                     writes build/sprig
```

Agents can use it in two ways:

- **As a command.** Put `build/sprig` on the path and `skills/sprig` into the `.claude/skills` folder of the game.
- **As an MCP server.** The pictures then come back inside the answer, and one call writes the file and shows it:
  `{"mcpServers": {"sprig": {"command": "/path/to/sprig", "args": ["mcp"]}}}`

## How long an agent waits

`tools/bench.sh` measures this. These numbers are from a cloud container with an Intel Xeon at 2.3 GHz, the
middle one of nine runs each, with the start of the program and the writing of the files.

| | four cores | one core |
|---|---|---|
| look at a prop (chest) | 14 ms | 14 ms |
| look at a house (cottage) | 123 ms | 126 ms |
| change the hair, see 8 sides and 4 poses | 56 ms | 86 ms |
| change the hair, export all 272 sprites | 105 ms | 280 ms |
| GIF of a walk from 8 sides | 87 ms | 146 ms |
| check all examples | 324 ms | 505 ms |

A house takes as long with one core, because it is a single picture and one core draws one picture.

## How it works

**Shapes are formulas, not triangles.** Every shape is a signed distance function: give it a point, and it says
how far away the surface is, with a minus sign inside. That makes modelling cheap. Joining two shapes is the smaller
of two distances, cutting is the larger one with a flipped sign, and a round edge is a subtraction.

**One ray for each pixel.** (The style sunlit takes more, see below.) To find what a pixel shows, sprig walks along the view direction. The distance says how far
it can jump without missing anything, so a few jumps are enough. This is called sphere tracing. A sprite of 35 by 65
pixels needs only a few thousand rays, which is why a processor is fast enough and a renderer like Blender is not
needed.

**Colors are steps, not mixtures.** The light on a pixel becomes a number from 0 to 5, and the number picks a color
from a ramp. So a shadow of red is the dark red that you chose, never a grey mixture. This is the main reason why the
result looks like pixel art and not like a small photo.

**The style sunlit gets a photo first** (`src/photo.blood`). Its look comes from shrinking a soft photo, so sprig makes one too.
Every pixel has 16 samples. 64 lights stand around the sky, and each one has a depth map: a picture from the light that
says how far it sees. A sample that lies behind that distance is in its shadow, so hollows and deep windows get dark by
themselves. Sunlight that the ground throws back and the color of nearby walls are added. The 16 samples then become one
crisp pixel. This costs 1 to 3 seconds for each side of a large
house, and the other styles don't use it.

**Then come the rules of a pixel artist** (`src/finish.blood`): one dark line around things, softer lines inside,
no single stray pixels, faces placed by hand. A style picks one of these sets:

| finish | for | what it does |
|---|---|---|
| `soft` | props | a little dither, bright edges |
| `inked` | people and animals | a black outline and flat steps |
| `relight` | games with their own light | sun and sky in separate pictures, so that a game can mix them for each hour |

**A pose is a function of time.** `t` runs from 0 to 1, and the joints are computed from it. Nothing is drawn twice, so
all eight sides and all frames always fit together. A new haircut needs one word, and not 272 new pictures.

**Everything is repeatable.** The same file gives the same pixels every time, on one core or on many. Random numbers come from
the names and places of things. So a picture can be compared with the last one, and Godot only imports what changed.

## The parts

| folder | what is in it |
|---|---|
| `src` | `parse` and `make` read the language, `render` finds the pixels, `finish` applies the rules, `sheet` and `check` make the picture and the notes, `export` writes the files for a game |
| `styles` | `forest`, `sunlit` and `plain`. Colors, camera, sun, outline and materials of a game |
| `kits` | `folk`, `building`, `nature`, `gothic` and `clutter`, written in the language itself |
| `examples` | buildings, props and trees |
| `docs/guide.md` | the language. The tests draw every example in it |

`styles` and `kits` are built into the program. A file with the same name beside your asset wins.

## Work on it

```
./tools/build.sh
blood test
./build/sprig check examples/*.sprig
```
