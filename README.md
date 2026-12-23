# ZX Spectrum 128K assembly game

This project uses SjASMPlus to build a Spectrum 128K `.tap` tape and DeZog to debug
it in CSpect's ZX Spectrum 128 mode. The game draws an isometric floor with an 8 x 8
tile grid and cycles the border colours using standard Z80 instructions. The
`draw_floor` routine is in `src\graphics.asm`; it clears the room buffer and sets
white ink on black paper.

The floor and room are drawn into a screen-sized buffer at `$c000` on entry, then
copied to the display before the player is drawn. Subsequent player drawing uses
the display.

Each uncovered tile has a center dot. The player starts at row 1, column 1 (the
first map value), on the floor or on top of its block. Hold
**P** to move up-right, **L** down-left, **Z** up-left, or **X** down-right along
the isometric grid in half-tile steps. The player in `Sprites\player.asm` has four
walking frames, cycling once every two tiles moved, plus crouch, rising, and
falling frames for jumps. The player's center cannot cross an unconnected edge, enter a tile
containing a statue, or enter a block tile below its top.

Press **Space** to jump (14 pixels high). Hold a direction with Space to jump onto
a block; the player can then walk along adjoining block tops, jump onto a second
layer, and fall back down when walking off an edge. Statues are always solid.

An original looping melody plays through the Spectrum speaker while the game runs.
It is driven by the 50 Hz interrupt, independently of player movement. The music
module uses the beeper; it does not currently use the 128K model's AY sound chip.
See `music_instructions.txt` for editing the melody or replacing the music module.

Rooms are defined consecutively in `Rooms\rooms.map`, each as two layers of eight
rows of eight values under its own label (`room01`, `room02`, etc.). Each room ends with a
size assertion; keep this pattern when adding rooms. `room_count` is calculated
automatically, and tile values are checked in every room.

The `current_room` pointer starts at `room01` and is shared by rendering,
collision, starting height and player occlusion. `current_room_number` is its
one-based room number.

`Rooms\map.map` defines one row per room, in the same order as `rooms.map`.
Each row contains North, South, East and West destination room numbers.
`0` means no connection; other values are one-based room numbers. Connections
are directional: add the reverse connection separately when needed.
For example, `db 2,0,0,0` connects room 1 North to room 2, and the next row
`db 0,1,0,0` connects room 2 South back to room 1.

Press beyond an edge to use its connection: **P** is North (up-right),
**L** South (down-left), **X** East (down-right), and **Z** West (up-left).
The player arrives at the opposite edge, keeping its position along that edge.
Arrival resets jumping and places the player on the destination floor or block;
an enemy at the arrival point blocks the transition. The new room redraws while
music continues. Invalid connection counts or destination numbers fail assembly.

Within each room:
`0` leaves a floor tile. Numbers `1` through `block_count` select entries in
`block_table` in `Sprites\blocks.asm`, starting at 1. All blocks are 27 x 25 pixel
sprites with a 10-pixel-high walkable top. `E1` selects the blob creature (tile
value 128), not `2`; numeric `2` selects the second block. The block sprite
uses `0` for transparent, `X` for black and `#` for white. The first map value is
the top tile; rows run down-left and columns run down-right. Rebuild after
editing the map or sprites. Foreground objects cover the
player where their opaque pixels overlap.
The second layer is one block height above the first, even where the first layer
is empty. Blocks in that layer have walkable tops two block heights above the
floor; either layer can contain solid enemies.
An upper-layer block also prevents entry from below when the lower tile is empty.

Enemy tiles are encoded as `128 + zero-based table index`, so `E1` is 128 and
the next enemy would be 129. Enemy sprites are listed in `enemy_table` in
`Sprites\enemies.asm`; each is 27 x 30 pixels (three 10-pixel block heights),
using `.` for transparent, `X` for black and `#` for white. Add another sprite
and append its address to the table to extend the enemy set; define
`E2 equ ENEMY_TILE_BASE + 1` for the second entry and use `E2` in the room map.
Enemies remain solid at every player height. Blocks use values 1 through 127,
while enemy values can use 128 through 255. Invalid map indices fail assembly.

## Requirements

- SjASMPlus at `C:\Next\SJASMPlus\sjasmplus-1.23.1.win\sjasmplus.exe`.
- CSpect and its DeZog plugin at `C:\Next\CSpect`.
- The VS Code DeZog extension (`maziac.dezog`).

## Build and debug

Open this folder in VS Code and press **F5**, or select **Build and debug in CSpect**
in Run and Debug. VS Code assembles `src\main.asm`, starts CSpect, and connects DeZog.
Execution starts paused at `start`; press **F5** again to run, or step through the source.
Close CSpect after debugging before starting another session: its debugger uses port 11000.

Use **Ctrl+Shift+B** to build without launching CSpect. The generated `main.tap`,
`main.bin`, and `main.sld` files are placed in the project root. Load `main.tap` in a
Spectrum 128K emulator using `LOAD ""` and start tape playback. The BASIC loader
automatically loads and runs the machine code.

After a successful VS Code build, `main.tap` is also copied to
`C:\Next\Projects\3D48_Assembly_Designer\3D48_Assembly_Designer\3D48_Assembly_Designer\wwwroot\games`,
overwriting the existing file. Update the copy task in `.vscode\tasks.json` if the
designer is installed elsewhere.

DeZog cannot load a TAP into CSpect, so debugging loads `main.bin` directly instead of
running the tape loader. If your tools are installed elsewhere, update their paths in
`.vscode\tasks.json` and `.vscode\start-cspect.ps1`.
