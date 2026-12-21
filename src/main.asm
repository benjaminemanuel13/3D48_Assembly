    DEVICE ZXSPECTRUM48
    SLDOPT COMMENT WPMEM, LOGPOINT, ASSERTION

    ORG $5ccb

basic_loader:
    db 0, 10
    dw basic_line_end - basic_line
basic_line:
    ; 10 CLEAR VAL "32767": LOAD "" CODE: RANDOMIZE USR VAL "32768"
    db $fd, $b0, '"32767"', ':', $ef, '""', $af, ':'
    db $f9, $c0, $b0, '"32768"', $0d
basic_line_end:

    ORG $8000

start:
    di
    ld sp, $fffe
    call draw_floor
    call draw_room
    call show_room
    call show_player
    call music_init
    ei

loop:
    halt
    call update_player
    ;ld a, (border_colour)
    ;inc a
    ;and 7
    ;ld (border_colour), a
    ;out ($fe), a
    jr loop

BLOCK_HEIGHT equ 10
LAND_TICKS   equ 2
FALL_START   equ 7

update_player:
    ld a, (player_row_quarter)
    ld (next_row_quarter), a
    ld a, (player_column_quarter)
    ld (next_column_quarter), a
    ld a, (player_z)
    ld (next_z), a
    xor a
    ld (player_moved), a
    call read_keys
    ld (keys_down), a

    ld a, (move_cooldown)
    or a
    jr z, .try_move
    dec a
    ld (move_cooldown), a
    jr .vertical
.try_move:
    ld a, (keys_down)
    and $0f
    call nz, try_horizontal
.vertical:
    call update_vertical
    call choose_frame

    ld a, (player_moved)
    or a
    jr nz, .redraw
    ld a, (next_z)
    ld b, a
    ld a, (player_z)
    cp b
    jr nz, .redraw
    ld a, (next_frame)
    ld b, a
    ld a, (player_frame)
    cp b
    ret z
.redraw:
    call hide_player
    ld a, (next_row_quarter)
    ld (player_row_quarter), a
    ld a, (next_column_quarter)
    ld (player_column_quarter), a
    ld a, (next_z)
    ld (player_z), a
    ld a, (next_frame)
    ld (player_frame), a
    call project_player
    jp show_player

; A = keys. Move half a tile if the destination is free or low enough to climb.
try_horizontal:
    ld b, a
    bit 0, b
    jr nz, .up
    bit 1, b
    jr nz, .down
    bit 2, b
    jr nz, .left
.right:
    ld hl, next_column_quarter
    ld a, (hl)
    cp 28
    ret z
    add a, 2
    ld (hl), a
    jr .check
.up:
    ld hl, next_row_quarter
    ld a, (hl)
    or a
    ret z
    sub 2
    ld (hl), a
    jr .check
.down:
    ld hl, next_row_quarter
    ld a, (hl)
    cp 28
    ret z
    add a, 2
    ld (hl), a
    jr .check
.left:
    ld hl, next_column_quarter
    ld a, (hl)
    or a
    ret z
    sub 2
    ld (hl), a
.check:
    call destination_max_tile
    cp 2
    jr z, .blocked
    cp 1
    jr nz, .moved
    ld a, (player_z)
    cp BLOCK_HEIGHT
    jr c, .blocked
.moved:
    ld a, 1
    ld (player_moved), a
    ld a, 6
    ld (move_cooldown), a
    ret
.blocked:
    ld a, (player_row_quarter)
    ld (next_row_quarter), a
    ld a, (player_column_quarter)
    ld (next_column_quarter), a
    ret

; Start jumps and falls, then apply one step of vertical motion to next_z.
update_vertical:
    ld a, (player_airborne)
    or a
    jr nz, .airborne
    call support_height
    ld b, a
    ld a, (next_z)
    cp b
    jr z, .check_jump
    jr c, .check_jump
    ld a, FALL_START
    ld (jump_index), a
    jr .start_air
.check_jump:
    ld a, (keys_down)
    bit 4, a
    ret z
    xor a
    ld (jump_index), a
.start_air:
    ld a, 1
    ld (player_airborne), a
.airborne:
    ld a, (jump_index)
    ld e, a
    ld d, 0
    ld hl, jump_frames
    add hl, de
    ld a, (hl)
    ld (air_frame), a
    ld hl, jump_deltas
    add hl, de
    ld b, (hl)
    ld a, e
    inc a
    cp jump_deltas_end - jump_deltas
    jr nc, .keep_index
    ld (jump_index), a
.keep_index:
    ld a, (next_z)
    bit 7, b
    jr nz, .descend
    add a, b
    ld (next_z), a
    ret
.descend:
    add a, b
    jr nc, .land
    ld (next_z), a
    call support_height
    ld b, a
    ld a, (next_z)
    cp b
    jr c, .land_on_b
    jr z, .land_on_b
    ret
.land:
    call support_height
    ld b, a
.land_on_b:
    ld a, b
    ld (next_z), a
    xor a
    ld (player_airborne), a
    ld a, LAND_TICKS
    ld (land_timer), a
    ret

; Return the height of the highest surface under the destination point.
support_height:
    call destination_max_tile
    cp 1
    ld a, 0
    ret nz
    ld a, BLOCK_HEIGHT
    ret

choose_frame:
    ld a, (player_airborne)
    or a
    jr z, .grounded
    ld a, (air_frame)
    ld (next_frame), a
    ret
.grounded:
    ld a, (player_moved)
    or a
    jr z, .no_step
    ld a, (walk_frame)
    inc a
    and 3
    ld (walk_frame), a
.no_step:
    ld a, (land_timer)
    or a
    jr z, .walk
    dec a
    ld (land_timer), a
    ld a, 4
    ld (next_frame), a
    ret
.walk:
    ld a, (walk_frame)
    ld (next_frame), a
    ret

; Vertical motion per update. The total rise must keep the sprite on screen.
jump_deltas:
    db 0, 4, 4, 3, 2, 1, 0, -1, -2, -3, -3, -4
jump_deltas_end:
jump_frames:
    db 4, 5, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6
jump_frames_end:
JUMP_PEAK equ 4 + 4 + 3 + 2 + 1
    ASSERT jump_frames_end - jump_frames = jump_deltas_end - jump_deltas, Jump tables must match
    ASSERT {b jump_deltas + FALL_START} = $ff, FALL_START must index the first falling step
    ASSERT 47 - BLOCK_HEIGHT - JUMP_PEAK - 22 >= 0, Jump would draw the player above the screen

; Return the highest room value touched by the destination point.
destination_max_tile:
    ld a, (next_row_quarter)
    add a, 2
    srl a
    srl a
    ld (next_row), a
    ld b, a
    ld a, (next_row_quarter)
    and 3
    cp 2
    jr nz, .row_ready
    dec b
.row_ready:
    ld a, b
    ld (next_row_low), a

    ld a, (next_column_quarter)
    add a, 2
    srl a
    srl a
    ld (next_column), a
    ld b, a
    ld a, (next_column_quarter)
    and 3
    cp 2
    jr nz, .column_ready
    dec b
.column_ready:
    ld a, b
    ld (next_column_low), a

    ld c, 0
    ld a, (next_row_low)
    ld d, a
    ld a, (next_column_low)
    ld e, a
    call .max_tile
    ld a, (next_row_low)
    ld d, a
    ld a, (next_column)
    ld e, a
    call .max_tile
    ld a, (next_row)
    ld d, a
    ld a, (next_column_low)
    ld e, a
    call .max_tile
    ld a, (next_row)
    ld d, a
    ld a, (next_column)
    ld e, a
    call .max_tile
    ld a, c
    ret
.max_tile:
    call room_tile_at
    cp c
    ret c
    ld c, a
    ret

; D = row, E = column; return the room value in A.
room_tile_at:
    ld a, d
    add a, a
    add a, a
    add a, a
    add a, e
    ld e, a
    ld d, 0
    ld hl, room01
    add hl, de
    ld a, (hl)
    ret

; Project quarter-tile coordinates without accumulating rounding errors.
project_player:
    ld d, 0
    ld a, (player_column_quarter)
    ld e, a
    ld hl, quarter_x_offsets
    add hl, de
    ld b, (hl)
    ld a, (player_row_quarter)
    ld e, a
    ld hl, quarter_x_offsets
    add hl, de
    ld a, b
    sub (hl)
    add a, 128
    ld (player_x), a

    ld a, (player_column_quarter)
    ld e, a
    ld hl, quarter_y_offsets
    add hl, de
    ld b, (hl)
    ld a, (player_row_quarter)
    ld e, a
    ld hl, quarter_y_offsets
    add hl, de
    ld a, b
    add a, (hl)
    add a, 47
    ld hl, player_z
    sub (hl)
    ld (player_y), a
    ret

quarter_x_offsets:
    db 0, 3, 6, 9, 13, 16, 19, 22, 26, 29, 32, 35, 39, 42, 45
    db 48, 52, 55, 58, 61, 65, 68, 71, 74, 78, 81, 84, 87, 91
quarter_y_offsets:
    db 0, 1, 3, 5, 7, 8, 10, 12, 14, 15, 17, 19, 21, 22, 24
    db 26, 28, 29, 31, 33, 35, 36, 38, 40, 42, 43, 45, 47, 49

; Return pressed keys as P, L, Z, X and Space in bits 0 to 4.
read_keys:
    ld d, 0
    ld bc, $dffe
    in a, (c)
    bit 0, a
    jr nz, .no_p
    set 0, d
.no_p:
    ld bc, $bffe
    in a, (c)
    bit 1, a
    jr nz, .no_l
    set 1, d
.no_l:
    ld bc, $fefe
    in a, (c)
    bit 1, a
    jr nz, .no_z
    set 2, d
.no_z:
    bit 2, a
    jr nz, .no_x
    set 3, d
.no_x:
    ld bc, $7ffe
    in a, (c)
    bit 0, a
    jr nz, .no_space
    set 4, d
.no_space:
    ld a, d
    ret

player_row_quarter:    db 28
player_column_quarter: db 28
next_row_quarter:      db 28
next_column_quarter:   db 28
next_row:              db 7
next_column:           db 7
next_row_low:          db 7
next_column_low:       db 7
player_x:      db 128
player_y:      db 145
player_frame:  db 0
player_z:      db 0
next_z:        db 0
next_frame:    db 0
walk_frame:    db 0
air_frame:     db 0
jump_index:    db 0
land_timer:    db 0
player_airborne: db 0
player_moved:  db 0
keys_down:     db 0
move_cooldown: db 0
border_colour: db 0

    INCLUDE "graphics.asm"
    INCLUDE "drawing.asm"
    INCLUDE "..\Sprites\blocks.asm"
    INCLUDE "..\Sprites\gargoyle.asm"
    INCLUDE "..\Sprites\player.asm"

room_data_start:
    INCLUDE "..\Rooms\room01.map"
room_data_end:
    ASSERT room01 = room_data_start, Room map must start with the room01 label
    ASSERT room_data_end - room_data_start = 64, Room map must contain 64 tiles
    ASSERT {b room01 + 63} = 0, The starting tile must be 0
    DUP 64, tile_index
        ASSERT {b room01 + tile_index} <= 2, Room tiles must be 0, 1 or 2
    EDUP

    INCLUDE "music.asm"

code_end:

    ASSERT start = $8000, Update the BASIC loader when changing the start address
    ASSERT code_end <= ROOM_BUFFER, Code must not overlap the room buffer
    EMPTYTAP "main.tap"
    SAVETAP "main.tap", BASIC, "loader", basic_loader, basic_line_end - basic_loader, 10
    SAVETAP "main.tap", CODE, "main", start, code_end - start
    SAVEBIN "main.bin", start, code_end - start
