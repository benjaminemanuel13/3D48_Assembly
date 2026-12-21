; 27 x 25 pixels: 0 is transparent, X is black, # is white.
block_pixels:
    db "0000000000000##000000000000"
    db "000000000000#XX##0000000000"
    db "0000000000##XXXXX##00000000"
    db "00000000##XXXXXXXXX##000000"
    db "000000##XXXXXXXXXXXXX##0000"
    db "0000##XXXXXXXXXXXXXXXXX##00"
    db "00##XXXXXXXXXXXXXXXXXXXXX#0"
    db "##XXXXXXXXXXXXXXXXXXXXXXXX#"
    db "#X##XXXXXXXXXXXXXXXXXXXXX##"
    db "#XXX##XXXXXXXXXXXXXXXXX##X#"
    db "#XXXXX##XXXXXXXXXXXXX##XXX#"
    db "#XXXXXXX##XXXXXXXXX##XXXXX#"
    db "#XXXXXXXXX##XXXXX##XXXXXXX#"
    db "#XXXXXXXXXXX#XX##XXXXXXXXX#"
    db "#XXXXXXXXXXXX##XXXXXXXXXXX#"
    db "#XXXXXXXXXXXX#XXXXXXXXXXXX#"
    db "#XXXXXXXXXXXX#XXXXXXXXXXXX#"
    db "##XXXXXXXXXXX#XXXXXXXXXXXX#"
    db "00##XXXXXXXXX#XXXXXXXXXXX#0"
    db "0000##XXXXXXX#XXXXXXXXX##00"
    db "000000##XXXXX#XXXXXXX##0000"
    db "00000000##XXX#XXXXX##000000"
    db "0000000000##X#XXX##00000000"
    db "000000000000##X##0000000000"
    db "0000000000000##000000000000"
block_pixels_end:
    ASSERT block_pixels_end - block_pixels = 27 * 25, Block must be 27 by 25 pixels
    DUP block_pixels_end - block_pixels, block_pixel
        ASSERT ({b block_pixels + block_pixel} = '0') || ({b block_pixels + block_pixel} = 'X') || ({b block_pixels + block_pixel} = '#'), Invalid block pixel
    EDUP
