# ZX Spectrum 48K assembly skeleton

This project uses SjASMPlus to build a 48K `.tap` tape and DeZog to debug it in
CSpect. The sample draws an isometric floor with an 8 x 8 tile grid and cycles the
border colours using standard Z80 instructions. The `draw_floor` routine is in
`src\graphics.asm`; it clears the room buffer and sets white ink on black paper. CSpect
emulates a Spectrum Next, so use a 48K Spectrum emulator to verify machine-specific
behaviour and timing.

The floor and room are drawn once into a screen-sized buffer at `$c000`, then copied
to the display before the player is drawn. Subsequent sprite drawing uses the display.

Each uncovered tile has a center dot. The player starts on the bottom tile. Hold
**P** to move up-right, **L** down-left, **Z** up-left, or **X** down-right along
the isometric grid in half-tile steps. The player in `Sprites\player.asm` has four
walking frames, cycling once every two tiles moved, plus crouch, rising, and
falling frames for jumps. The player's center cannot leave the floor, enter a tile
containing a statue, or enter a block tile while on the ground.

Press **Space** to jump (14 pixels high). Hold a direction with Space to jump onto
a block; the player can then walk along adjoining block tops and falls back to the
floor when walking off the edge. Statues are always solid.

An original looping melody plays through the Spectrum speaker while the game runs.
It is driven by the 50 Hz interrupt, independently of player movement. On the 48K
speaker, each interrupt plays a short tone burst, so the sound is not continuous.
See `music_instructions.txt` for editing the melody or replacing the music module.

The room is defined in `Rooms\room01.map` as eight rows of eight values:
`0` leaves a floor tile, `1` draws the 10-pixel-high block in `Sprites\blocks.asm`,
and `2` draws the 30-pixel-high statue in `Sprites\gargoyle.asm`. The block sprite
uses `0` for transparent, `X` for black and `#` for white. The first map value is
the top tile; rows run down-left and columns run down-right. The bottom tile must
be `0`. Rebuild after editing the map or sprites. Foreground objects cover the
player where their opaque pixels overlap.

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
48K Spectrum emulator using `LOAD ""` and start tape playback. The BASIC loader
automatically loads and runs the machine code.

After a successful VS Code build, `main.tap` is also copied to
`C:\Next\Projects\3D48_Assembly_Designer\3D48_Assembly_Designer\3D48_Assembly_Designer\wwwroot\games`,
overwriting the existing file. Update the copy task in `.vscode\tasks.json` if the
designer is installed elsewhere.

DeZog cannot load a TAP into CSpect, so debugging loads `main.bin` directly instead of
running the tape loader. If your tools are installed elsewhere, update their paths in
`.vscode\tasks.json` and `.vscode\start-cspect.ps1`.
