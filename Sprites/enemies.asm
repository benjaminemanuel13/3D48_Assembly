; Enemy sprites use '.' for transparency, X for black and # for white.
enemy_blob_pixels:
    db "............X#X............"
    db "..........X#####X.........."
    db "........X#########X........"
    db ".....X#############X......."
    db "...X#################X....."
    db "..X#####################X.."
    db "..X#######################X"
    db "X#########################X"
    db "X#########################X"
    db "X#########################X"
    db "X#########################X"
    db "X#########################X"
    db "X#######XX#######XX#######X"
    db "X#######XX#######XX#######X"
    db "X#########################X"
    db "X#########################X"
    db "X#########################X"
    db "X#########################X"
    db "X###########XXX###########X"
    db "X#########################X"
    db "X#########################X"
    db "X#########################X"
    db ".X#######################X."
    db "..X#####################X.."
    db "...X###################X..."
    db "....X#################X...."
    db ".....X###############X....."
    db ".......X###########X......."
    db ".........X#######X........."
    db "...........X###X..........."
enemy_blob_pixels_end:
    ASSERT enemy_blob_pixels_end - enemy_blob_pixels = ENEMY_WIDTH * ENEMY_HEIGHT, Blob creature must be 27 by 30 pixels
    DUP enemy_blob_pixels_end - enemy_blob_pixels, enemy_blob_pixel
        ASSERT ({b enemy_blob_pixels + enemy_blob_pixel} = '.') || ({b enemy_blob_pixels + enemy_blob_pixel} = 'X') || ({b enemy_blob_pixels + enemy_blob_pixel} = '#'), Invalid blob creature pixel
    EDUP

enemy_table:
    dw enemy_blob_pixels
enemy_table_end:
enemy_count equ (enemy_table_end - enemy_table) / 2
    ASSERT enemy_table_end - enemy_table = enemy_count * 2, Enemy table must contain one address per enemy
