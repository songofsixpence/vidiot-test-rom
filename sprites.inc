; Sprite patterns: 16x16, TMS9928 quadrant order (TL, BL, TR, BR)
; Pattern 0: ball.  Pattern 4: diamond.  Original artwork.
; ball
        FCB     $01,$0F,$1F,$3F,$7F,$7F,$7F,$FF
        FCB     $FF,$7F,$7F,$7F,$3F,$1F,$0F,$01
        FCB     $80,$F0,$F8,$FC,$FE,$FE,$FE,$FF
        FCB     $FF,$FE,$FE,$FE,$FC,$F8,$F0,$80
; diamond
        FCB     $01,$03,$07,$0F,$1F,$3F,$7F,$FF
        FCB     $FF,$7F,$3F,$1F,$0F,$07,$03,$01
        FCB     $80,$C0,$E0,$F0,$F8,$FC,$FE,$FF
        FCB     $FF,$FE,$FC,$F8,$F0,$E0,$C0,$80
