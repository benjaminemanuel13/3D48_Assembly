; The 48K ULA interrupts at 50 Hz; its bus value is not guaranteed.
; Every entry in the IM 2 table therefore points to the same RAM trampoline.
MUSIC_VECTOR equ $bfbf

; Called once with interrupts disabled. The caller enables them after return.
music_init:
    xor a
    ld (music_index), a
    ld (music_speaker), a
    ld a, (music_durations)
    ld (music_remaining), a
    ld a, (music_periods)
    ld (music_period), a
    ld a, $c3
    ld (MUSIC_VECTOR), a
    ld hl, music_interrupt
    ld (MUSIC_VECTOR + 1), hl
    ld a, music_interrupt_table / 256
    ld i, a
    im 2
    ret

music_interrupt:
    push af
    push bc
    push de
    push hl
    call update_music
    pop hl
    pop de
    pop bc
    pop af
    ei
    reti

; Advance the melody and synthesize a short burst once per interrupt.
update_music:
    call .play
    ld a, (music_remaining)
    dec a
    ld (music_remaining), a
    ret nz
    ld a, (music_index)
    inc a
    ld b, a
    ld a, music_durations_end - music_durations
    cp b
    jr nz, .load
    ld b, 0
.load:
    ld a, b
    ld (music_index), a
    ld e, a
    ld d, 0
    ld hl, music_periods
    add hl, de
    ld a, (hl)
    ld (music_period), a
    ld hl, music_durations
    add hl, de
    ld a, (hl)
    ld (music_remaining), a
    ret
.play:
    ld a, (music_period)
    or a
    ret z
    ld d, a
    ld e, 16
    ld bc, $00fe
.tone_half:
    ld b, d
.tone_delay:
    djnz .tone_delay
    ld a, (music_speaker)
    xor $10
    ld (music_speaker), a
    ld c, a
    ld a, (border_colour)
    and 7
    or c
    out ($fe), a
    dec e
    jr nz, .tone_half
    ret

music_periods:
    db 210, 167, 140, 105, 111, 140, 125, 140
    db 167, 0, 187, 157, 125, 94, 105, 125
    db 140, 167, 0, 167, 140, 105, 140, 125
    db 140, 157, 187, 210, 140, 105, 0
music_periods_end:

music_durations:
    db 12, 12, 12, 24, 12, 12, 12, 12
    db 24, 6, 12, 12, 12, 24, 12, 12
    db 12, 24, 6, 12, 12, 12, 12, 12
    db 12, 12, 12, 24, 12, 24, 12
music_durations_end:

    ASSERT music_durations_end - music_durations = music_periods_end - music_periods, Melody tables must match
    ASSERT music_durations_end - music_durations > 0, Melody must contain at least one entry
    ASSERT music_durations_end - music_durations <= 255, Melody must contain at most 255 entries
    DUP music_durations_end - music_durations, music_note
        ASSERT {b music_durations + music_note} != 0, Melody durations must be nonzero
    EDUP

music_index: db 0
music_remaining: db 0
music_period: db 0
music_speaker: db 0

    ALIGN 256
music_interrupt_table:
    ds 257, MUSIC_VECTOR / 256
music_interrupt_table_end:
    ASSERT (music_interrupt_table & $ff) = 0, Interrupt table must be page aligned
    ASSERT music_interrupt_table_end - music_interrupt_table = 257, Interrupt table must cover all bus values
    ASSERT (MUSIC_VECTOR & $ff) = MUSIC_VECTOR / 256, Interrupt trampoline address must use matching bytes
    ASSERT code_end <= MUSIC_VECTOR, Code must not overlap the interrupt trampoline
    ASSERT MUSIC_VECTOR + 3 <= ROOM_BUFFER, Interrupt trampoline must not overlap the room buffer
