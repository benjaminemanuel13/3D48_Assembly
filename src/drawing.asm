; Draw both layers of each tile from the back of the floor to the front.
draw_room:
    xor a
    ld (room_depth), a
    ld a, 40
    ld (room_depth_y), a
.depth:
    xor a
    ld (room_row), a
.row:
    ld a, (room_depth)
    ld b, a
    ld a, (room_row)
    ld c, a
    ld a, b
    sub c
    jr c, .next_row
    cp 8
    jr nc, .next_row
    ld (room_column), a
    xor a
    ld (room_layer), a
.layer:
    ld a, (room_row)
    ld c, a
    ld a, (room_column)
    ld e, a
    ld a, c
    add a, a
    add a, a
    add a, a
    add a, e
    ld e, a
    ld d, 0
    ld hl, (current_room)
    add hl, de
    ld a, (room_layer)
    or a
    jr z, .tile_ready
    ld de, ROOM_TILE_COUNT
    add hl, de
.tile_ready:
    ld a, (hl)
    or a
    jr z, .next_layer
    ld (room_tile), a

    ld a, (room_column)
    ld e, a
    ld hl, room_offsets
    add hl, de
    ld b, (hl)
    ld a, (room_row)
    ld e, a
    ld hl, room_offsets
    add hl, de
    ld a, b
    sub (hl)
    add a, 128
    ld (block_x), a
    ld a, (room_depth_y)
    ld b, a
    ld a, (room_layer)
    or a
    ld a, b
    jr z, .y_ready
    sub BLOCK_HEIGHT
.y_ready:
    ld (block_y), a
    ld a, (room_tile)
    cp ENEMY_TILE_BASE
    jr nc, .enemy
    call draw_block
    jr .next_layer
.enemy:
    call draw_enemy
.next_layer:
    ld a, (room_layer)
    inc a
    ld (room_layer), a
    cp ROOM_LAYER_COUNT
    jr nz, .layer
.next_row:
    ld a, (room_row)
    inc a
    ld (room_row), a
    cp 8
    jp nz, .row
    ld a, (room_depth_y)
    add a, 7
    ld (room_depth_y), a
    ld a, (room_depth)
    inc a
    ld (room_depth), a
    cp 15
    jp nz, .depth
    ret

; Draw each room sprite relative to its tile's top corner.
draw_block:
    ld a, (block_x)
    sub 13
    ld (sprite_x), a
    ld a, (block_y)
    sub 10
    ld (sprite_y), a
    ld a, (room_tile)
    call block_sprite_address
    ld d, 25
    ld a, 27
    jr draw_room_sprite

draw_enemy:
    ld a, (block_x)
    sub ENEMY_X_OFFSET
    ld (sprite_x), a
    ld a, (block_y)
    sub ENEMY_TOP_OFFSET
    ld (sprite_y), a
    ld a, (room_tile)
    call enemy_sprite_address
    ld d, ENEMY_HEIGHT
    ld a, ENEMY_WIDTH
draw_room_sprite:
    ld (sprite_width), a
.row:
    ld a, (sprite_x)
    ld b, a
    ld a, (sprite_y)
    ld c, a
    ld a, (sprite_width)
    ld e, a
.pixel:
    ld a, (hl)
    cp '#'
    jr z, .white
    cp 'X'
    jr z, .black
    jr .next
.white:
    call floor_plot_pixel
    jr .next
.black:
    call floor_clear_pixel
.next:
    inc hl
    inc b
    dec e
    jr nz, .pixel
    ld a, (sprite_y)
    inc a
    ld (sprite_y), a
    dec d
    jr nz, .row
    ret

; A = one-based block index or 128-based enemy tile; return its pixels in HL.
block_sprite_address:
    ld hl, block_table
    jr room_sprite_address
enemy_sprite_address:
    sub ENEMY_TILE_BASE
    inc a
    ld hl, enemy_table
room_sprite_address:
    dec a
    add a, a
    ld e, a
    ld d, 0
    add hl, de
    ld e, (hl)
    inc hl
    ld d, (hl)
    ex de, hl
    ret

; Cache foreground objects whose bounds can overlap the player sprite.
prepare_player_occluders:
    push bc
    push de
    push hl
    ld hl, player_occluders
    ld (occlusion_tail), hl
    ld a, (player_row_quarter)
    ld b, a
    ld a, (player_column_quarter)
    add a, b
    ld (occlusion_player_depth), a
    ld hl, (current_room)
    xor a
    ld (occlusion_layer_height), a
.layer:
    ld d, 0
.row:
    ld e, 0
.column:
    ld a, (hl)
    or a
    jp z, .next_tile
    ld (occlusion_tile), a
    ; Blocks are below the player's feet once it is on or above their height.
    cp ENEMY_TILE_BASE
    jr nc, .depth_test
    ld a, (occlusion_layer_height)
    add a, BLOCK_HEIGHT
    ld b, a
    ld a, (player_z)
    cp b
    jp nc, .next_tile
.depth_test:
    ld a, d
    add a, e
    add a, a
    add a, a
    ld b, a
    ld a, (occlusion_player_depth)
    cp b
    jr c, .test_bounds
    jp nz, .next_tile
    ld a, d
    add a, a
    add a, a
    ld b, a
    ld a, (player_row_quarter)
    cp b
    jr c, .test_bounds
    jp nz, .next_tile
.test_bounds:
    ld a, d
    add a, e
    ld b, a
    add a, a
    add a, a
    add a, a
    sub b
    add a, 40
    ld b, a
    ld a, (occlusion_layer_height)
    ld c, a
    ld a, b
    sub c
    ld (occlusion_object_y), a
    ld b, a
    ld a, (player_y)
    sub 43
    jr c, .lower_y_ok
    cp b
    jr c, .lower_y_ok
    jp nz, .next_tile
.lower_y_ok:
    ld a, (player_y)
    add a, 18
    cp b
    jp c, .next_tile

    push hl
    ld b, 0
    ld c, e
    ld hl, room_offsets
    add hl, bc
    ld a, (hl)
    ld (occlusion_column_x), a
    ld c, d
    ld hl, room_offsets
    add hl, bc
    ld a, (occlusion_column_x)
    sub (hl)
    add a, 128
    ld (occlusion_object_x), a
    ld b, a
    ld a, (player_x)
    sub 21
    cp b
    jr c, .lower_x_ok
    jr nz, .bounds_done
.lower_x_ok:
    ld a, (player_x)
    add a, 20
    cp b
    jr c, .bounds_done
    ld hl, (occlusion_tail)
    ld a, (occlusion_object_x)
    ld (hl), a
    inc hl
    ld a, (occlusion_object_y)
    ld (hl), a
    inc hl
    ld a, (occlusion_tile)
    ld (hl), a
    inc hl
    ld (occlusion_tail), hl
.bounds_done:
    pop hl
.next_tile:
    inc hl
    inc e
    ld a, e
    cp 8
    jp nz, .column
    inc d
    ld a, d
    cp 8
    jp nz, .row
    ld a, (occlusion_layer_height)
    or a
    jr nz, .layers_done
    ld a, BLOCK_HEIGHT
    ld (occlusion_layer_height), a
    jp .layer
.layers_done:
    ld hl, (occlusion_tail)
    ld (hl), $ff
    pop hl
    pop de
    pop bc
    ret

; B = x, C = y. Return A = 1 if a cached foreground object covers the pixel.
player_pixel_occluded:
    push bc
    push de
    push hl
    ld a, b
    ld (occlusion_x), a
    ld a, c
    ld (occlusion_y), a
    ld hl, player_occluders
.next:
    ld a, (hl)
    cp $ff
    jr z, .clear
    ld (occlusion_object_x), a
    inc hl
    ld a, (hl)
    ld (occlusion_object_y), a
    inc hl
    ld a, (hl)
    ld (occlusion_tile), a
    inc hl
    push hl
    call occlusion_test_bounds
    pop hl
    or a
    jr z, .next
    ld a, 1
    jr .done
.clear:
    xor a
.done:
    pop hl
    pop de
    pop bc
    ret

; Test the saved pixel against this object's opaque area.
occlusion_test_bounds:
    ld a, (occlusion_tile)
    cp ENEMY_TILE_BASE
    jr nc, .enemy

    ld a, (occlusion_object_x)
    sub 13
    ld b, a
    ld a, (occlusion_x)
    sub b
    jp c, .clear
    cp 27
    jp nc, .clear
    ld (occlusion_sprite_x), a
    ld a, (occlusion_object_y)
    sub 10
    ld b, a
    ld a, (occlusion_y)
    sub b
    jr c, .clear
    cp 25
    jr nc, .clear
    ld e, a
    ld d, 0
    ld l, a
    ld h, 0
    ; HL = row * 27.
    add hl, hl
    add hl, de
    add hl, hl
    add hl, de
    add hl, hl
    add hl, hl
    or a
    sbc hl, de
    ld a, (occlusion_sprite_x)
    ld e, a
    add hl, de
    push hl
    ld a, (occlusion_tile)
    call block_sprite_address
    pop de
    add hl, de
    ld a, (hl)
    cp '0'
    jr nz, .covered
    jr .clear

.enemy:
    ld a, (occlusion_object_x)
    sub ENEMY_X_OFFSET
    ld b, a
    ld a, (occlusion_x)
    sub b
    jr c, .clear
    cp ENEMY_WIDTH
    jr nc, .clear
    ld (occlusion_sprite_x), a
    ld a, (occlusion_object_y)
    sub ENEMY_TOP_OFFSET
    ld b, a
    ld a, (occlusion_y)
    sub b
    jr c, .clear
    cp ENEMY_HEIGHT
    jr nc, .clear
    ld e, a
    ld d, 0
    ld l, a
    ld h, 0
    ; HL = row * 27.
    add hl, hl
    add hl, de
    ld d, h
    ld e, l
    add hl, hl
    add hl, hl
    add hl, hl
    add hl, de
    ld a, (occlusion_sprite_x)
    ld e, a
    add hl, de
    push hl
    ld a, (occlusion_tile)
    call enemy_sprite_address
    pop de
    add hl, de
    ld a, (hl)
    cp '.'
    jr nz, .covered
.clear:
    xor a
    ret
.covered:
    ld a, 1
    ret

room_offsets:
    db 0, 13, 26, 39, 52, 65, 78, 91
room_depth:   db 0
room_depth_y: db 0
room_row:     db 0
room_column:  db 0
room_layer:   db 0
room_tile:    db 0
block_x:      db 0
block_y:      db 0
sprite_x:     db 0
sprite_y:     db 0
sprite_width: db 0
player_occluded:        db 0
occlusion_x:            db 0
occlusion_y:            db 0
occlusion_player_depth: db 0
occlusion_layer_height: db 0
occlusion_tile:         db 0
occlusion_object_x:     db 0
occlusion_object_y:     db 0
occlusion_column_x:     db 0
occlusion_sprite_x:     db 0
occlusion_tail:         dw 0
player_occluders:       ds ROOM_SIZE * 3 + 1