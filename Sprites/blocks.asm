; Generated game blocks: 0 is transparent, X is black, # is white.
block_count EQU 2

block_pixels:
block_pixels_1:
    db "0000000000000##000000000000"
    db "000000000000#XX##0000000000"
    db "0000000000##XXXXX##00000000"
    db "00000000##XXXXXXXXX##000000"
    db "000000##XXXXXXXXXXXXX##0000"
    db "0000##XXXXXXXXXXXXXXXXX##00"
    db "00##XXXXXXXXXXXXXXXXXXXXX#0"
    db "##XXXXXXXXXXX##XXXXXXXXXXX#"
    db "#X##XXXXXXXXX##XXXXXXXXXX##"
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
block_pixels_1_end:
block_pixels_end:
    ASSERT block_pixels_1_end - block_pixels_1 = 27 * 25, Block 1 must be 27 by 25 pixels
    DUP block_pixels_1_end - block_pixels_1, block_pixel_1
        ASSERT ({b block_pixels_1 + block_pixel_1} = '0') || ({b block_pixels_1 + block_pixel_1} = 'X') || ({b block_pixels_1 + block_pixel_1} = '#'), Invalid block 1 pixel
    EDUP

block_pixels_2:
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
    db "#XXXXXXXXXXXX##XXXXXX#XXXX#"
    db "#XXXXXXXXXXXX#XXXXXX##XXXX#"
    db "#XXXXXXXXXXXX#XXXXX###XXXX#"
    db "##XXXXXXXXXXX#XXXXX##XXXXX#"
    db "00##XXXXXXXXX#XXXXX#XXXXX#0"
    db "0000##XXXXXXX#XXXXXXXXX##00"
    db "000000##XXXXX#XXXXXXX##0000"
    db "00000000##XXX#XXXXX##000000"
    db "0000000000##X#XXX##00000000"
    db "000000000000##X##0000000000"
    db "0000000000000##000000000000"
block_pixels_2_end:
    ASSERT block_pixels_2_end - block_pixels_2 = 27 * 25, Block 2 must be 27 by 25 pixels
    DUP block_pixels_2_end - block_pixels_2, block_pixel_2
        ASSERT ({b block_pixels_2 + block_pixel_2} = '0') || ({b block_pixels_2 + block_pixel_2} = 'X') || ({b block_pixels_2 + block_pixel_2} = '#'), Invalid block 2 pixel
    EDUP

block_table:
    dw block_pixels_1
    dw block_pixels_2
block_table_end:
    ASSERT block_table_end - block_table = block_count * 2, Block table must contain one address per block
