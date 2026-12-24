# ZX Spectrum 48K assembly game

This project uses SjASMPlus to build a Spectrum 48K `.tap` tape and DeZog to debug
it in CSpect. The game draws an isometric floor with an 8 x 8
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
module uses the 48K beeper and does not require an AY sound chip.
See `music_instructions.txt` for editing the melody or replacing the music module.

Rooms are defined consecutively in `Rooms\rooms.map` under their own labels
(`room01`, `room02`, etc.). For each block in `block_table` order, provide two
layers of eight bytes: the lower
layer first, then the upper layer. Each byte represents one row of eight tiles;
bit 7 is the first column and bit 0 is the last. Set a bit to place that object
on the tile. Use zero bytes for an unused layer. Objects cannot share a tile in
the same layer; assembly checks this for every room.

Each room ends with a size assertion; keep this pattern when adding rooms.
Adding a block also requires adding its two layers to every room.
`room_count` is calculated automatically. The game unpacks the current room
into a buffer shared by rendering, collision, starting height and player
occlusion. `current_room_number` is its one-based room number.

`Rooms\enemies.map` contains one `db RoomNo, X, Y` line per enemy. Room numbers
are one-based; X is the column and Y the row, both zero-based from 0 to 7.
Each entry places the first sprite in `enemy_table` on the lower layer. Entries
may appear in any room order. An enemy cannot share its tile with another enemy
or a lower-layer block; invalid records fail assembly.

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

Blocks are defined in `block_table` in `Sprites\blocks.asm`. All blocks are
27 x 25 pixel sprites with a 10-pixel-high walkable top. The block sprite
uses `0` for transparent, `X` for black and `#` for white. The first map bit is
the top tile; rows run down-left and columns run down-right. Rebuild after
editing the map or sprites. Foreground objects cover the
player where their opaque pixels overlap.
The second layer is one block height above the first, even where the first layer
is empty. Blocks in that layer have walkable tops two block heights above the
floor; enemies occupy the lower layer.
An upper-layer block also prevents entry from below when the lower tile is empty.

Enemy sprites are listed in `enemy_table` in
`Sprites\enemies.asm`; each is 27 x 30 pixels (three 10-pixel block heights),
using `.` for transparent, `X` for black and `#` for white. The room enemy list
currently selects the first sprite in the table for every enemy. Enemies remain
solid at every player height. The game
internally uses values 1 through 127 for blocks and 128 through 255 for enemies.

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
Spectrum 48K emulator using `LOAD ""` and start tape playback. The BASIC loader
automatically loads and runs the machine code.

After a successful VS Code build, `main.tap` is also copied to
`C:\Next\Projects\3D48_Assembly_Designer\3D48_Assembly_Designer\3D48_Assembly_Designer\wwwroot\games`,
overwriting the existing file. Update the copy task in `.vscode\tasks.json` if the
designer is installed elsewhere.

DeZog cannot load a TAP into CSpect, so debugging loads `main.bin` directly instead of
running the tape loader. If your tools are installed elsewhere, update their paths in
`.vscode\tasks.json` and `.vscode\start-cspect.ps1`.
