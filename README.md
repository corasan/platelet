# platelet

![Platelet: pixel art for agents](docs/brand/banner.gif)

Pixel art for AI agents. An agent writes a small text file, and platelet draws it in the style of a game in
milliseconds: from eight sides, in every pose, on one picture that both the agent and you can judge.

```
platelet look examples/tent.platelet       one picture with every view, and a list of defects
platelet gif examples/campfire.platelet
platelet export examples/tent.platelet --to godot --out sprites/tent
platelet guide                          the whole language on one page
```

![A watermill, a market, a wagon and a gothic house](docs/pictures/buildings.png)
![Chests, a campfire, a lamp post, a tent and two trees](docs/pictures/props.png)

After every change an agent gets one sheet: the asset up close, in the game, at night, as a shape, in motion, and from all
sides, like this mill:

![The same watermill seen from four sides](docs/pictures/sides.png)

It comes with the styles `sunlit` (first picture) and `forest` (second picture), and with `plain` to start your own.
`platelet learn mygame *.png` makes a style from pictures that you have.

It has no dependencies, needs no graphics card, and is a single file of about 2 MB.

## Install

On Linux (Intel, AMD and ARM), and on Macs with an Apple chip and macOS 15 or later:

```
curl -fsSL https://raw.githubusercontent.com/corasan/platelet/main/install.sh | sh
```

On Windows 10 and 11, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/corasan/platelet/main/install.ps1 | iex
```

This puts one file into `~/.local/bin`, or on Windows into `%LOCALAPPDATA%\Programs\platelet`, which it also adds to your Path.
It checks the download against its checksum first. Run it again to update. You can also take a
file from the [releases](https://github.com/corasan/platelet/releases) by hand.

Agents can use it in two ways:

- **As a command.** Save the instructions for the agent into your game:
  `mkdir -p .claude/skills/platelet && platelet guide skill > .claude/skills/platelet/SKILL.md`,
  or in PowerShell `mkdir .claude\skills\platelet; platelet guide skill | Set-Content -Encoding ascii .claude\skills\platelet\SKILL.md`
- **As an MCP server.** The pictures then come back inside the answer, and one call writes the file and shows it:
  `{"mcpServers": {"platelet": {"command": "platelet", "args": ["mcp"]}}}`

## How long an agent waits

`tools/bench.blood` measures this. These numbers are from a cloud container with an Intel Xeon at 2.3 GHz, the
middle one of nine runs each, with the start of the program and the writing of the files.

| | four cores | one core |
|---|---|---|
| look at a prop (chest) | 12 ms | 14 ms |
| look at a simple house (cottage) | 342 ms | 985 ms |
| change the hair, see 8 sides and 4 poses | 48 ms | 91 ms |
| change the hair, export all 272 sprites | 121 ms | 353 ms |
| GIF of a walk from 8 sides | 86 ms | 168 ms |
| check the 7 examples in the style forest | 186 ms | 197 ms |

The style `sunlit` takes longer because of its light (see below). A look with all four sides and four cores takes 0.6 s for the
market or the wagon, 2 to 2.5 s for the watermill, and about 4 s for the ruin with its oak or for a gothic house.
Detail comes before speed here: `--near PART` is the quick way to work on one part.

Memory grows with the number of pixels. The houses in `examples` need up to 280 MB with all four sides, and a fortress
of 2041 x 1537 pixels needs 2.5 GB. Platelet works out the need before it draws and refuses what is over 4 GB. On a server,
set your own limit for every request: `platelet mcp --max-memory 1G`.

## How it works

**Shapes are formulas, not triangles.** Every shape is a signed distance function: give it a point, and it says
how far away the surface is, with a minus sign inside. That makes modelling cheap. Joining two shapes is the smaller
of two distances, cutting is the larger one with a flipped sign, and a round edge is a subtraction.

**One ray for each pixel.** (The style sunlit takes more, see below.) To find what a pixel shows, platelet walks along the view direction. The distance says how far
it can jump without missing anything, so a few jumps are enough. This is called sphere tracing. A sprite of 35 by 65
pixels needs only a few thousand rays, which is why a processor is fast enough and a renderer like Blender is not
needed.

**Colors are steps, not mixtures.** The light on a pixel becomes a number from 0 to 5, and the number picks a color
from a ramp. So a shadow of red is the dark red that you chose, never a grey mixture. This is the main reason why the
result looks like pixel art and not like a small photo.

**The style sunlit gets a photo first** (`src/photo.blood`). Its look comes from shrinking a soft photo, so platelet makes one too.
Every pixel has 16 samples. 64 lights stand around the sky, and each one has a depth map: a picture from the light that
says how far it sees. A sample that lies behind that distance is in its shadow, so hollows and deep windows get dark by
themselves. Sunlight that the ground throws back and the color of nearby walls are added. The 16 samples then become one
crisp pixel. This costs up to a second for each side of a large
house, and the other styles don't use it. At the end every color is looked up in the
palette of the style, with a fixed pattern where it lies between two.

**Trees grow** (`src/grow.blood`). A trunk splits into limbs and limbs into twigs, each thinner than the one before and bent
by a random stream that starts from `seed`. Leaves are flat ovals at the twigs, many thousands of them, drawn after the
shapes. A random stream with a fixed start is why the same file always gives the same tree.

**A reference is measured, not copied** (`src/like.blood`). `platelet look FILE --like PICTURE` cuts both pictures into squares
of 8 pixels and takes the mean step in brightness between neighbors. A square that is calmer than the calmest tenth of
the reference is marked in red. That finds bare walls, but it can't tell good detail from noise.

**Then come the rules of a pixel artist** (`src/finish.blood`): one dark line around things, softer lines inside,
no single stray pixels, faces placed by hand. A style picks one of these sets:

| finish | for | what it does |
|---|---|---|
| `soft` | props | a little dither, bright edges |
| `inked` | people and animals | a black outline and flat steps |
| `relight` | games with their own light | sun and sky in separate pictures, so that a game can mix them for each hour. The ground gets a soft shadow and the light of lamps |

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
| `docs/brand` | the logo and the banner. `banner.gif` is drawn by platelet alone, all 64 frames from one file: `platelet gif docs/brand/banner.platelet --zoom 2` |

`styles` and `kits` are built into the program. A file with the same name beside your asset wins.

## Build it yourself

You need clang and [Blood](https://blood-lang.org) 0.0.28:

```
curl -fsSL https://blood-lang.org/install.sh -o install-blood.sh && sh install-blood.sh --version 0.0.28
./tools/build.sh                     writes build/platelet
blood test
./build/platelet check examples/*.platelet
```

On Windows, install the C++ Build Tools of Visual Studio and LLVM, install Blood with its
[PowerShell script](https://blood-lang.org/install.ps1) and `-Version 0.0.28`, and run the rest in Git Bash.

GitHub builds and tests every push. For a release, raise the version in `package.blood`, run `tools/build.sh`, and make a
[release](https://github.com/corasan/platelet/releases/new) with that version as the tag, such as `v0.1.0`. GitHub then adds the
downloads to it, which takes about five minutes.

## License

[MIT](LICENSE), for the program, the styles, the kits and the examples.
