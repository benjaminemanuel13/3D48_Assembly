; Draw nonzero room tiles from the back of the floor to the front.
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
    ld e, a
    ld a, c
    add a, a
    add a, a
    add a, a
    add a, e
    ld e, a
    ld d, 0
    ld hl, room01
    add hl, de
    ld a, (hl)
    or a
    jr z, .next_row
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
    ld (block_y), a
    ld a, (room_tile)
    cp 2
    jr z, .gargoyle
    call draw_block
    jr .next_row
.gargoyle:
    call draw_gargoyle
.next_row:
    ld a, (room_row)
    inc a
    ld (room_row), a
    cp 8
    jr nz, .row
    ld a, (room_depth_y)
    add a, 7
    ld (room_depth_y), a
    ld a, (room_depth)
    inc a
    ld (room_depth), a
    cp 15
    jr nz, .depth
    ret

; Draw the statue centered on the tile, with its base on the floor.
draw_gargoyle:
    ld a, (block_x)
    sub 10
    ld (sprite_x), a
    ld a, (block_y)
    sub 18
    ld (sprite_y), a
    ld hl, gargoyle_pixels
    ld d, 30
.row:
    ld a, (sprite_x)
    ld b, a
    ld a, (sprite_y)
    ld c, a
    ld e, 21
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
    ld hl, room01
    ld d, 0
.row:
    ld e, 0
.column:
    ld a, (hl)
    or a
    jp z, .next_tile
    ld (occlusion_tile), a
    ; Blocks are below the player's feet once it is on or above their height.
    cp 1
    jr nz, .depth_test
    ld a, (player_z)
    cp BLOCK_HEIGHT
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
    cp 2
    jr z, .gargoyle

    ld a, (occlusion_object_x)
    sub 13
    ld b, a
    ld a, (occlusion_x)
    sub b
    jr c, .clear
    cp 27
    jr nc, .clear
    ld c, a
    ld e, a
    ld d, 0
    ld hl, block_insets
    add hl, de
    ld e, (hl)
    ld a, c
    cp 14
    jr c, .block_bounds
    cp 26
    jr nc, .block_bounds
    ld d, 1
.block_bounds:
    ld a, (occlusion_object_y)
    sub 3
    sub e
    sub d
    ld b, a
    ld a, (occlusion_y)
    cp b
    jr c, .clear
    ld a, (occlusion_object_y)
    add a, 7
    add a, e
    add a, d
    ld b, a
    ld a, (occlusion_y)
    cp b
    jr c, .covered
    jr z, .covered
    jr .clear

.gargoyle:
    ld a, (occlusion_object_x)
    sub 10
    ld b, a
    ld a, (occlusion_x)
    sub b
    jr c, .clear
    cp 21
    jr nc, .clear
    ld (occlusion_sprite_x), a
    ld a, (occlusion_object_y)
    sub 18
    ld b, a
    ld a, (occlusion_y)
    sub b
    jr c, .clear
    cp 30
    jr nc, .clear
    ld e, a
    ld d, 0
    ld l, a
    ld h, 0
    add hl, hl
    add hl, hl
    add hl, de
    add hl, hl
    add hl, hl
    add hl, de
    ld a, (occlusion_sprite_x)
    ld e, a
    add hl, de
    ld de, gargoyle_pixels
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

; Clear the block silhouette, then draw its top and visible sides.
draw_block:
    ld a, (block_y)
    sub 10
    ld (block_clear_y), a
    ld hl, block_clear_spans
    ld a, 25
    ld (block_clear_rows), a
.clear_row:
    ld a, (block_x)
    sub 13
    add a, (hl)
    ld b, a
    inc hl
    ld d, (hl)
    inc hl
    ld a, (block_clear_y)
    ld c, a
    call floor_clear_span
    ld a, (block_clear_y)
    inc a
    ld (block_clear_y), a
    ld a, (block_clear_rows)
    dec a
    ld (block_clear_rows), a
    jr nz, .clear_row

    ld a, (block_x)
    sub 13
    ld b, a
    ld a, (block_y)
    sub 3
    ld c, a
    ld d, $ff
    call block_edge

    ld a, (block_x)
    ld b, a
    ld a, (block_y)
    sub 10
    ld c, a
    ld d, 1
    call block_edge

    ld a, (block_x)
    sub 13
    ld b, a
    ld a, (block_y)
    sub 3
    ld c, a
    ld d, 1
    call block_edge

    ld a, (block_x)
    ld b, a
    ld a, (block_y)
    add a, 4
    ld c, a
    ld d, $ff
    call block_edge

    ld a, (block_x)
    sub 13
    ld b, a
    ld a, (block_y)
    add a, 7
    ld c, a
    ld d, 1
    call block_edge

    ld a, (block_x)
    ld b, a
    ld a, (block_y)
    add a, 14
    ld c, a
    ld d, $ff
    call block_edge

    ld a, (block_x)
    sub 13
    ld b, a
    ld a, (block_y)
    sub 3
    ld c, a
    call block_vertical

    ld a, (block_x)
    add a, 13
    ld b, a
    ld a, (block_y)
    sub 3
    ld c, a
    call block_vertical

    ld a, (block_x)
    ld b, a
    ld a, (block_y)
    add a, 4
    ld c, a
    jp block_vertical

; B = x, C = y, D = y direction (+1 or -1).
block_edge:
    ld h, 14
    ld e, 0
.pixel:
    call floor_plot_pixel
    inc b
    ld a, e
    add a, 7
    cp 13
    jr c, .no_y_step
    sub 13
    ld e, a
    ld a, c
    add a, d
    ld c, a
    jr .next
.no_y_step:
    ld e, a
.next:
    dec h
    jr nz, .pixel
    ret

block_vertical:
    ld d, 11
.pixel:
    call floor_plot_pixel
    inc c
    dec d
    jr nz, .pixel
    ret

room_offsets:
    db 0, 13, 26, 39, 52, 65, 78, 91
block_insets:
    db 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 7
    db 6, 5, 5, 4, 4, 3, 3, 2, 2, 1, 1, 0, 0, $ff
; Horizontal spans of the silhouette described by block_insets.
block_clear_spans:
    db 13, 1, 12, 3, 10, 7, 8, 11, 6, 15, 4, 19, 2, 23
    DUP 11
        db 0, 27
    EDUP
    db 2, 23, 4, 19, 6, 15, 8, 11, 10, 7, 12, 3, 13, 1
room_depth:   db 0
room_depth_y: db 0
room_row:     db 0
room_column:  db 0
room_tile:    db 0
block_x:      db 0
block_y:      db 0
block_clear_y:    db 0
block_clear_rows: db 0
sprite_x:     db 0
sprite_y:     db 0
player_occluded:        db 0
occlusion_x:            db 0
occlusion_y:            db 0
occlusion_player_depth: db 0
occlusion_tile:         db 0
occlusion_object_x:     db 0
occlusion_object_y:     db 0
occlusion_column_x:     db 0
occlusion_sprite_x:     db 0
occlusion_tail:         dw 0
player_occluders:       ds 64 * 3 + 1