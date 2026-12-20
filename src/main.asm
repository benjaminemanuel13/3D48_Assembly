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
    call show_player
    im 1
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

update_player:
    ld a, (move_cooldown)
    or a
    jr z, .read_keys
    dec a
    ld (move_cooldown), a
    ret
.read_keys:
    call read_keys
    or a
    ret z
    ld b, a
    ld a, 6
    ld (move_cooldown), a
    ld a, (player_row_quarter)
    ld (next_row_quarter), a
    ld a, (player_column_quarter)
    ld (next_column_quarter), a
    bit 0, b
    jr nz, .up
    bit 1, b
    jr nz, .down
    bit 2, b
    jr nz, .left
    bit 3, b
    ret z

.right:
    ld hl, next_column_quarter
    ld a, (hl)
    cp 28
    ret z
    inc (hl)
    inc (hl)
    jr .move
.up:
    ld hl, next_row_quarter
    ld a, (hl)
    or a
    ret z
    dec (hl)
    dec (hl)
    jr .move
.down:
    ld hl, next_row_quarter
    ld a, (hl)
    cp 28
    ret z
    inc (hl)
    inc (hl)
    jr .move
.left:
    ld hl, next_column_quarter
    ld a, (hl)
    or a
    ret z
    dec (hl)
    dec (hl)
.move:
    call check_destination
    or a
    ret nz
    call hide_player
    ld a, (next_row_quarter)
    ld (player_row_quarter), a
    ld a, (next_column_quarter)
    ld (player_column_quarter), a
    ld a, (next_row)
    ld (player_row), a
    ld a, (next_column)
    ld (player_column), a
    ld a, (player_frame)
    inc a
    and 3
    ld (player_frame), a
    call project_player
    jp show_player

; Check every tile touched by the destination point, including shared edges.
check_destination:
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

    ld a, (next_row_low)
    ld d, a
    ld a, (next_column_low)
    ld e, a
    call room_tile_at
    or a
    ret nz
    ld a, (next_row_low)
    ld d, a
    ld a, (next_column)
    ld e, a
    call room_tile_at
    or a
    ret nz
    ld a, (next_row)
    ld d, a
    ld a, (next_column_low)
    ld e, a
    call room_tile_at
    or a
    ret nz
    ld a, (next_row)
    ld d, a
    ld a, (next_column)
    ld e, a
    jp room_tile_at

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
    ld (player_y), a
    ret

quarter_x_offsets:
    db 0, 3, 6, 9, 13, 16, 19, 22, 26, 29, 32, 35, 39, 42, 45
    db 48, 52, 55, 58, 61, 65, 68, 71, 74, 78, 81, 84, 87, 91
quarter_y_offsets:
    db 0, 1, 3, 5, 7, 8, 10, 12, 14, 15, 17, 19, 21, 22, 24
    db 26, 28, 29, 31, 33, 35, 36, 38, 40, 42, 43, 45, 47, 49

; Return pressed keys as P, L, Z, X in bits 0 to 3.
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
    ld a, d
    ret

player_row:    db 7
player_column: db 7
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
move_cooldown: db 0
border_colour: db 0

    INCLUDE "graphics.asm"
    INCLUDE "drawing.asm"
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

code_end:

    ASSERT start = $8000, Update the BASIC loader when changing the start address
    EMPTYTAP "main.tap"
    SAVETAP "main.tap", BASIC, "loader", basic_loader, basic_line_end - basic_loader, 10
    SAVETAP "main.tap", CODE, "main", start, code_end - start
    SAVEBIN "main.bin", start, code_end - start
