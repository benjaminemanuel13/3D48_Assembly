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
    ld hl, room01
    ld de, room_buffer_a
    ld a, (current_room_number)
    call unpack_room
    call draw_floor
    call draw_room
    call show_room
    call support_height
    ld (player_z), a
    ld (next_z), a
    call project_player
    call show_player
    call music_init
    ei

loop:
    ;halt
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
ENEMY_TILE_BASE equ $80
ENEMY_WIDTH equ 27
ENEMY_HEIGHT equ 3 * BLOCK_HEIGHT
ENEMY_X_OFFSET equ ENEMY_WIDTH / 2
ENEMY_TOP_OFFSET equ ENEMY_HEIGHT - 12
ROOM_TILE_COUNT equ 8 * 8
ROOM_LAYER_COUNT equ 2
ROOM_SIZE equ ROOM_TILE_COUNT * ROOM_LAYER_COUNT
ROOM_PLANE_SIZE equ 8 * ROOM_LAYER_COUNT
ROOM_NORTH equ 0
ROOM_SOUTH equ 1
ROOM_EAST equ 2
ROOM_WEST equ 3

update_player:
    ld a, (player_row_quarter)
    ld (next_row_quarter), a
    ld a, (player_column_quarter)
    ld (next_column_quarter), a
    ld a, (player_z)
    ld (next_z), a
    xor a
    ld (player_moved), a
    ld (room_changed), a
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
    ld a, (room_changed)
    or a
    call z, update_vertical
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
    ld a, (room_changed)
    or a
    call z, hide_player
    ld a, (next_row_quarter)
    ld (player_row_quarter), a
    ld a, (next_column_quarter)
    ld (player_column_quarter), a
    ld a, (next_z)
    ld (player_z), a
    ld a, (next_frame)
    ld (player_frame), a
    call project_player
    ld a, (room_changed)
    or a
    jr z, .show_player
    call draw_floor
    call draw_room
    call show_room
.show_player:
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
    jr nz, .move_right
    ld a, ROOM_EAST
    jp try_room_transition
.move_right:
    add a, 2
    ld (hl), a
    jr .check
.up:
    ld hl, next_row_quarter
    ld a, (hl)
    or a
    jr nz, .move_up
    ld a, ROOM_NORTH
    jp try_room_transition
.move_up:
    sub 2
    ld (hl), a
    jr .check
.down:
    ld hl, next_row_quarter
    ld a, (hl)
    cp 28
    jr nz, .move_down
    ld a, ROOM_SOUTH
    jp try_room_transition
.move_down:
    add a, 2
    ld (hl), a
    jr .check
.left:
    ld hl, next_column_quarter
    ld a, (hl)
    or a
    jr nz, .move_left
    ld a, ROOM_WEST
    jp try_room_transition
.move_left:
    sub 2
    ld (hl), a
.check:
    call destination_max_height
    cp ENEMY_TILE_BASE
    jr nc, restore_player_destination
    ld b, a
    ld a, (player_z)
    cp b
    jr c, restore_player_destination
.moved:
    ld a, 1
    ld (player_moved), a
    ld a, 6
    ld (move_cooldown), a
    ret
restore_player_destination:
    ld a, (player_row_quarter)
    ld (next_row_quarter), a
    ld a, (player_column_quarter)
    ld (next_column_quarter), a
    ret

; A = exit direction. Check the opposite edge before committing the new room.
try_room_transition:
    ld c, a
    ld e, a
    ld d, 0
    ld a, (current_room_number)
    dec a
    ld l, a
    ld h, 0
    add hl, hl
    add hl, hl
    add hl, de
    ld de, map
    add hl, de
    ld a, (hl)
    or a
    ret z
    ld (next_room_number), a
    dec a
    ld l, a
    ld h, 0
    add hl, hl
    ld de, room_table
    add hl, de
    ld a, (hl)
    inc hl
    ld h, (hl)
    ld l, a
    ld de, (current_room)
    push de
    push hl
    ld hl, room_buffer_a
    or a
    sbc hl, de
    ld de, room_buffer_a
    jr nz, .buffer_ready
    ld de, room_buffer_b
.buffer_ready:
    ld (current_room), de
    pop hl
    push bc
    ld a, (next_room_number)
    call unpack_room
    pop bc
    ld a, c
    cp ROOM_SOUTH
    jr z, .south
    cp ROOM_EAST
    jr z, .east
    cp ROOM_WEST
    jr z, .west
    ld a, 28
    ld (next_row_quarter), a
    jr .check
.south:
    xor a
    ld (next_row_quarter), a
    jr .check
.east:
    xor a
    ld (next_column_quarter), a
    jr .check
.west:
    ld a, 28
    ld (next_column_quarter), a
.check:
    call destination_max_height
    cp ENEMY_TILE_BASE
    jr nc, .blocked
    ld (next_z), a
    pop hl
    ld a, (next_room_number)
    ld (current_room_number), a
    xor a
    ld (player_airborne), a
    ld (jump_index), a
    ld (land_timer), a
    ld (air_frame), a
    ld a, 1
    ld (room_changed), a
    ld (player_moved), a
    ld a, 6
    ld (move_cooldown), a
    ret
.blocked:
    pop hl
    ld (current_room), hl
    jp restore_player_destination

; HL = packed room, DE = destination buffer, A = room number.
; Bit 7 is the first column.
unpack_room:
    ld (unpack_room_number), a
    push hl
    ld (unpack_destination), de
    xor a
    ld (de), a
    ld h, d
    ld l, e
    inc de
    ld bc, ROOM_SIZE - 1
    ldir
    pop hl
    ld (unpack_block_list), hl
.find_planes:
    ld a, (hl)
    inc hl
    or a
    jr nz, .find_planes
.object:
    ld de, (unpack_block_list)
    ld a, (de)
    inc de
    ld (unpack_block_list), de
    or a
    jp z, place_room_enemies
    ld (unpack_tile), a
    ld de, (unpack_destination)
    ld b, ROOM_PLANE_SIZE
.row:
    ld a, (hl)
    inc hl
    push bc
    ld b, 8
.bit:
    rlca
    jr nc, .empty
    push af
    ld a, (unpack_tile)
    ld (de), a
    pop af
.empty:
    inc de
    djnz .bit
    pop bc
    djnz .row
    jr .object

place_room_enemies:
    ld hl, enemy_data_start
.next:
    ld a, (hl)
    or a
    ret z
    ld c, a
    inc hl
    ld b, (hl)
    inc hl
    ld e, (hl)
    inc hl
    ld d, (hl)
    inc hl
    ld a, (unpack_room_number)
    cp c
    jr nz, .next
    push hl
    ld a, d
    add a, a
    add a, a
    add a, a
    add a, e
    ld e, a
    ld d, 0
    ld hl, (unpack_destination)
    add hl, de
    ld a, b
    dec a
    add a, ENEMY_TILE_BASE
    ld (hl), a
    pop hl
    jr .next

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
    call destination_max_height
    cp ENEMY_TILE_BASE
    ret c
    xor a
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
    ASSERT 47 - ROOM_LAYER_COUNT * BLOCK_HEIGHT - JUMP_PEAK >= 0, Player anchor would move above the screen

; Return the highest block surface touched, or ENEMY_TILE_BASE for an enemy.
destination_max_height:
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
    or a
    jr z, .upper
    cp ENEMY_TILE_BASE
    jr nc, .enemy
    ld a, BLOCK_HEIGHT
    cp c
    jr c, .upper
    ld c, a
.upper:
    ld de, ROOM_TILE_COUNT
    add hl, de
    ld a, (hl)
    or a
    ret z
    cp ENEMY_TILE_BASE
    jr nc, .enemy
    ld a, ROOM_LAYER_COUNT * BLOCK_HEIGHT
    cp c
    ret c
    ld c, a
    ret
.enemy:
    ld c, ENEMY_TILE_BASE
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
    ld hl, (current_room)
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

current_room:          dw room_buffer_a
current_room_number:   db 1
next_room_number:      db 1
room_changed:          db 0
unpack_destination:    dw 0
unpack_room_number:    db 0
unpack_tile:           db 0
unpack_block_list:     dw 0
room_buffer_a:         ds ROOM_SIZE
room_buffer_b:         ds ROOM_SIZE
player_row_quarter:    db 0
player_column_quarter: db 0
next_row_quarter:      db 0
next_column_quarter:   db 0
next_row:              db 0
next_column:           db 0
next_row_low:          db 0
next_column_low:       db 0
player_x:      db 128
player_y:      db 47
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
    INCLUDE "..\Sprites\enemies.asm"
    INCLUDE "..\Sprites\player.asm"

    ASSERT block_count > 0 && block_count < ENEMY_TILE_BASE, Block count must be between 1 and 127
    ASSERT enemy_count > 0 && enemy_count <= 256 - ENEMY_TILE_BASE, Enemy count must fit in the tile range

    INCLUDE "..\Rooms\rooms.map"
    ASSERT room01 = room_data_start, Room map must start with the room01 label
room_count equ (room_table_end - room_table) / 2 - 1
    ASSERT room_count > 0, Room map must contain at least one room
    ASSERT room_count <= 255, Room connections support at most 255 rooms
    ASSERT (room_table_end - room_table) % 2 = 0, Room table must contain addresses
    ASSERT {room_table} = room_data_start && {room_table + room_count * 2} = room_data_end, Room table must span room data
    DUP room_count, room_index
        DEFINE room_record {room_table + room_index * 2}
        DEFINE room_next {room_table + (room_index + 1) * 2}
        DEFINE room_blocks ((room_next - room_record - 1) / (ROOM_PLANE_SIZE + 1))
        ASSERT room_next > room_record, Room table must list consecutive rooms
        ASSERT (room_next - room_record - 1) % (ROOM_PLANE_SIZE + 1) = 0, Room must contain a block list and two planes per block
        ASSERT room_blocks <= block_count, Room has too many block types
        ASSERT {b room_record + room_blocks} = 0, Room block list must end with zero
        DUP block_count, object_index
            ASSERT object_index >= room_blocks || ({b room_record + object_index} > 0 && {b room_record + object_index} <= block_count), Room block index must exist
            DUP object_index, earlier_object
                ASSERT object_index >= room_blocks || {b room_record + object_index} != {b room_record + earlier_object}, Room block indexes must be unique
            EDUP
        EDUP
        DUP ROOM_PLANE_SIZE, plane_row
            DUP block_count, object_index
                DUP object_index, earlier_object
                    ASSERT object_index >= room_blocks || ({b room_record + room_blocks + 1 + object_index * ROOM_PLANE_SIZE + plane_row} & {b room_record + room_blocks + 1 + earlier_object * ROOM_PLANE_SIZE + plane_row}) = 0, Room objects must not overlap in the same layer
                EDUP
            EDUP
        EDUP
        UNDEFINE room_blocks
        UNDEFINE room_next
        UNDEFINE room_record
    EDUP

enemy_data_start:
    INCLUDE "..\Rooms\enemies.map"
enemy_data_end:
    db 0
    ASSERT (enemy_data_end - enemy_data_start) % 4 = 0, Enemy records must contain room, enemy number, X and Y
    DUP (enemy_data_end - enemy_data_start) / 4, enemy_index
        DEFINE enemy_record enemy_data_start + enemy_index * 4
        ASSERT {b enemy_record} > 0 && {b enemy_record} <= room_count, Enemy room must exist
        ASSERT {b enemy_record + 1} > 0 && {b enemy_record + 1} <= enemy_count, Enemy number must exist
        ASSERT {b enemy_record + 2} < 8 && {b enemy_record + 3} < 8, Enemy coordinates must be between 0 and 7
        DEFINE enemy_start {room_table + ({b enemy_record} - 1) * 2}
        DEFINE enemy_room_blocks (({room_table + {b enemy_record} * 2} - enemy_start - 1) / (ROOM_PLANE_SIZE + 1))
        DUP block_count, block_index
            ASSERT block_index >= enemy_room_blocks || ({b enemy_start + enemy_room_blocks + 1 + block_index * ROOM_PLANE_SIZE + {b enemy_record + 3}} & ($80 >> {b enemy_record + 2})) = 0, Enemy must not overlap a lower-layer block
        EDUP
        UNDEFINE enemy_room_blocks
        UNDEFINE enemy_start
        DUP enemy_index, earlier_enemy
            ASSERT ({b enemy_record} != {b enemy_data_start + earlier_enemy * 4}) || ({b enemy_record + 2} != {b enemy_data_start + earlier_enemy * 4 + 2}) || ({b enemy_record + 3} != {b enemy_data_start + earlier_enemy * 4 + 3}), Enemies must not overlap
        EDUP
        UNDEFINE enemy_record
    EDUP

map_data_start:
    INCLUDE "..\Rooms\map.map"
map_data_end:
    ASSERT map = map_data_start, Room connections must start with the map label
    ASSERT map_data_end - map_data_start = room_count * 4, Each room must have North South East West connections
    DUP map_data_end - map_data_start, connection_index
        ASSERT {b map_data_start + connection_index} <= room_count, Connection must be 0 or an existing room number
    EDUP

    INCLUDE "music.asm"

code_end:

    ASSERT start = $8000, Update the BASIC loader when changing the start address
    ASSERT code_end <= ROOM_BUFFER, Code must not overlap the room buffer
    EMPTYTAP "main.tap"
    SAVETAP "main.tap", BASIC, "loader", basic_loader, basic_line_end - basic_loader, 10
    SAVETAP "main.tap", CODE, "main", start, code_end - start
    SAVEBIN "main.bin", start, code_end - start
