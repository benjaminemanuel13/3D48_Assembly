ROOM_BUFFER equ $c000
SCREEN_BITMAP_SIZE equ 6144
SCREEN_SIZE equ 6912

; Draw a centered isometric floor in the room buffer.
; Clears the buffer and clobbers AF, BC, DE and HL.
draw_floor:
    xor a
    ld hl, ROOM_BUFFER
    ld de, ROOM_BUFFER + 1
    ld bc, SCREEN_BITMAP_SIZE - 1
    ld (hl), a
    ldir

    ld hl, ROOM_BUFFER + SCREEN_BITMAP_SIZE
    ld de, ROOM_BUFFER + SCREEN_BITMAP_SIZE + 1
    ld bc, SCREEN_SIZE - SCREEN_BITMAP_SIZE - 1
    ld (hl), $47
    ldir

    ld bc, $8028
    ld l, 9
.down_lines:
    push bc
    ld d, 1
    call floor_line
    pop bc
    ld a, b
    sub 13
    ld b, a
    ld a, c
    add a, 7
    ld c, a
    dec l
    jr nz, .down_lines

    ld bc, $1860
    ld l, 9
.up_lines:
    push bc
    ld d, $ff
    call floor_line
    pop bc
    ld a, b
    add a, 13
    ld b, a
    ld a, c
    add a, 7
    ld c, a
    dec l
    jr nz, .up_lines

    ld bc, $802f
    ld h, 8
.dot_row:
    push bc
    ld l, 8
.dot_column:
    call floor_plot_pixel
    ld a, b
    add a, 13
    ld b, a
    ld a, c
    add a, 7
    ld c, a
    dec l
    jr nz, .dot_column
    pop bc
    ld a, b
    sub 13
    ld b, a
    ld a, c
    add a, 7
    ld c, a
    dec h
    jr nz, .dot_row
    ret

; Copy the finished room to the display and draw subsequent pixels there.
show_room:
    ld hl, ROOM_BUFFER
    ld de, $4000
    ld bc, SCREEN_SIZE
    ldir
    ld a, $40
    ld (bitmap_page), a
    ret

; Save and draw the opaque pixels of the current player frame.
show_player:
    push bc
    push de
    push hl
    push ix
    call prepare_player_occluders
    call player_frame_address
    ld ix, player_background
    ld a, (player_y)
    sub 22
    ld c, a
    ld d, 23
.row:
    ld a, (player_x)
    sub 8
    ld b, a
    ld e, 16
.pixel:
    ld a, (hl)
    cp '.'
    jr z, .next
    ld (player_ink), a
    call player_pixel_occluded
    ld (player_occluded), a
    push hl
    call floor_pixel_address
    ld (player_pixel_mask), a
    and (hl)
    ld (ix+0), a
    ld a, (player_occluded)
    or a
    jr nz, .background_only
    ld a, (player_ink)
    cp '#'
    ld a, (player_pixel_mask)
    jr z, .white
    cpl
    and (hl)
    ld (hl), a
    jr .background_only
.white:
    or (hl)
    ld (hl), a
.background_only:
    pop hl
.next:
    inc hl
    inc ix
    inc b
    dec e
    jr nz, .pixel
    inc c
    dec d
    jr nz, .row
    pop ix
    pop hl
    pop de
    pop bc
    ret

; Restore the exact pixels that were behind the player sprite.
hide_player:
    push bc
    push de
    push hl
    push ix
    call player_frame_address
    ld ix, player_background
    ld a, (player_y)
    sub 22
    ld c, a
    ld d, 23
.row:
    ld a, (player_x)
    sub 8
    ld b, a
    ld e, 16
.pixel:
    ld a, (hl)
    cp '.'
    jr z, .next
    push hl
    call floor_pixel_address
    cpl
    and (hl)
    or (ix+0)
    ld (hl), a
    pop hl
.next:
    inc hl
    inc ix
    inc b
    dec e
    jr nz, .pixel
    inc c
    dec d
    jr nz, .row
    pop ix
    pop hl
    pop de
    pop bc
    ret

player_frame_address:
    ld a, (player_frame)
    add a, a
    ld e, a
    ld d, 0
    ld hl, player_frames
    add hl, de
    ld e, (hl)
    inc hl
    ld d, (hl)
    ex de, hl
    ret

player_ink: db 0
player_pixel_mask: db 0
player_background:
    ds 16 * 23

; B = x, C = y, D = y direction (+1 or -1); L is preserved.
floor_line:
    ld h, 105
    ld e, 0
.loop:
    call floor_plot_pixel
    inc b
    ld a, e
    add a, 56
    cp 104
    jr c, .no_y_step
    sub 104
    ld e, a
    ld a, c
    add a, d
    ld c, a
    jr .next
.no_y_step:
    ld e, a
.next:
    dec h
    jr nz, .loop
    ret

; B = x, C = y. Preserve BC, DE and HL.
floor_plot_pixel:
    push hl
    call floor_pixel_address
    or (hl)
    ld (hl), a
    pop hl
    ret

floor_clear_pixel:
    push hl
    call floor_pixel_address
    cpl
    and (hl)
    ld (hl), a
    pop hl
    ret

; B = x, C = y, D = width (1..27); the span must fit on screen.
floor_clear_span:
    push bc
    push de
    push hl
    ld a, b
    and 7
    add a, d
    dec a
    ld d, a
    and 7
    ld e, a
    srl d
    srl d
    srl d
    call floor_pixel_address
    ; Preserve bits outside the span in its first and last bytes.
    ld b, a
    dec a
    or b
    cpl
    ld b, a
    ld c, d
    ld d, 0
    push hl
    ld hl, floor_pixel_masks
    add hl, de
    ld a, (hl)
    dec a
    ld e, a
    pop hl
    ld a, c
    or a
    jr z, .single_byte
    ld a, b
    and (hl)
    ld (hl), a
    inc l
    dec c
.full_bytes:
    ld a, c
    or a
    jr z, .last_byte
    xor a
    ld (hl), a
    inc l
    dec c
    jr .full_bytes
.last_byte:
    ld a, e
    and (hl)
    ld (hl), a
    jr .done
.single_byte:
    ld a, b
    or e
    and (hl)
    ld (hl), a
.done:
    pop hl
    pop de
    pop bc
    ret

; B = x, C = y; return the bitmap address in HL and pixel mask in A.
floor_pixel_address:
    push de

    ld a, c
    and $c0
    rrca
    rrca
    rrca
    ld h, a
    ld a, (bitmap_page)
    or h
    ld h, a
    ld a, c
    and 7
    or h
    ld h, a
    ld a, c
    and $38
    rlca
    rlca
    ld l, a
    ld a, b
    rrca
    rrca
    rrca
    and $1f
    or l
    ld l, a

    ld a, b
    and 7
    ld e, a
    ld d, 0
    push hl
    ld hl, floor_pixel_masks
    add hl, de
    ld a, (hl)
    pop hl

    pop de
    ret

floor_pixel_masks:
    db $80, $40, $20, $10, $08, $04, $02, $01
bitmap_page: db ROOM_BUFFER / 256
