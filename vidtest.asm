;=====================================================================
; VIDIOT BENCH TEST ROM V1.3  -  for the Bally Vidiot board (AS-2518-121)
; Copyright (c) 2026 ThatOldPinball.com - MIT License (see LICENSE)
; Original code. Contains no Bally/Midway program code or artwork.
; Replaces U12 (2764, $E000-$FFFF) on the bench. U9-U11 not used.
;
; Screen: title, 15 colour bars, character set, full 4x4 switch
; matrix test, sound tester, and 4 moving 16x16 sprites.
; Matrix test: scans all four strobe rows (PA7 J2-10, PA6 J2-14,
;       PA5 J2-15, PA4 J2-16) against returns J2-2..J2-5.
;
; Hardware (from the Bally schematic and the game's documented behaviour):
;   VDP TMS9928A  : $4000 data, $4001 control/status
;   PIA MC6821 U7 : $2000 PRA/DDRA, $2001 CRA, $2002 PRB/DDRB, $2003 CRB
;   RAM 2114 x2   : $6000-$63FF
;   Joystick      : strobe PA7 (J2-10), returns PB7 UP (J2-2),
;                   PB6 DOWN (J2-3), PB5 LEFT (J2-4), PB4 RIGHT (J2-5)
;   Sound command : low nybble on PB0-3, CB2 high; high nybble, CB2 low
;                   (same handshake the game uses)
;=====================================================================

VDPD    EQU     $4000
VDPC    EQU     $4001
PIAPA   EQU     $2000
PIACA   EQU     $2001
PIAPB   EQU     $2002
PIACB   EQU     $2003

NAMET   EQU     $1800           ; name table
COLT    EQU     $2000           ; colour table (Graphics I)
SATT    EQU     $1B00           ; sprite attribute table
SPAT    EQU     $3800           ; sprite pattern table

; RAM variables
FRAME   EQU     $6000
JOYS    EQU     $6020           ; 4 rows: PA7, PA6, PA5, PA4 (bits 7-4)
JOY     EQU     JOYS            ; PA7 row = joystick
JOYOLD  EQU     $6002
NEW     EQU     $6003
CODE    EQU     $6004
MODE    EQU     $6005           ; 0 = auto, 1 = manual
TIMER   EQU     $6006
SENT    EQU     $6007
SPRX    EQU     $6010           ; 4 sprite X positions
STACK   EQU     $6400

NORM    EQU     $60             ; ASCII -> normal font (chars 128-191)
HILI    EQU     $A0             ; ASCII -> highlight font (chars 192-255)

        ORG     $E000

RESET   ORCC    #$50            ; IRQ and FIRQ masked
        LDS     #STACK

; ---- PIA: both ports output, no interrupts, CB2 output low ----------
        LDA     #$30
        STA     PIACA           ; select DDRA
        STA     PIACB           ; select DDRB, CB2 low
        LDA     #$FF
        STA     PIAPA           ; DDRA = all out
        STA     PIAPB           ; DDRB = all out
        LDA     #$04
        STA     PIACA           ; PRA, CA1/CA2 interrupts off
        LDA     #$34
        STA     PIACB           ; PRB, CB2 low
        CLR     PIAPA
        LDA     #$FF
        STA     PIAPB

; ---- clear variables -------------------------------------------------
        LDX     #$6000
CLRRAM  CLR     ,X+
        CMPX    #$6100
        BNE     CLRRAM
        LDA     #180
        STA     TIMER           ; first auto sound after about 3 s
        LDA     #$FF
        STA     SENT

; ---- VDP registers (display blanked during setup) ---------------------
        LDA     VDPC            ; reset control-port latch
        LDX     #VDPREGS
        CLRB
VR1     LDA     ,X+
        STA     VDPC
        TFR     B,A
        ORA     #$80
        STA     VDPC
        INCB
        CMPB    #8
        BNE     VR1

; ---- clear all 16K of VRAM ---------------------------------------------
        LDD     #$0000
        JSR     SETW
        LDX     #$4000
        CLRA
CV1     STA     VDPD
        LEAX    -1,X
        BNE     CV1

; ---- solid patterns for colour-bar chars 8,16,...,120 -------------------
        LDA     #1
SB1     PSHS    A
        LDB     #64
        MUL                     ; D = group * 64 = char 8*group * 8
        JSR     SETW
        LDB     #8
        LDA     #$FF
SB2     STA     VDPD
        NOP
        DECB
        BNE     SB2
        PULS    A
        INCA
        CMPA    #16
        BNE     SB1

; ---- font: normal at char 128, highlight copy at char 192 -------------
        LDD     #$0400
        JSR     SETW
        JSR     COPYFONT
        LDD     #$0600
        JSR     SETW
        JSR     COPYFONT

; ---- colour table -----------------------------------------------------
        LDD     #COLT
        JSR     SETW
        LDX     #COLTAB
        LDB     #32
CT1     LDA     ,X+
        STA     VDPD
        DECB
        BNE     CT1

; ---- sprite patterns ---------------------------------------------------
        LDD     #SPAT
        JSR     SETW
        LDX     #SPRPAT
        LDB     #64
SP1     LDA     ,X+
        STA     VDPD
        DECB
        BNE     SP1

; ---- colour bars: rows 2-9, cols 1-30, two columns per colour ----------
        LDA     #2
BR1     PSHS    A
        LDB     #32
        MUL
        ADDD    #NAMET
        JSR     SETW
        CLRA
        STA     VDPD            ; col 0 blank
        LDA     #8
BR2     STA     VDPD
        NOP
        NOP
        STA     VDPD
        ADDA    #8
        CMPA    #128
        BNE     BR2
        CLRA
        STA     VDPD            ; col 31 blank
        PULS    A
        INCA
        CMPA    #10
        BNE     BR1

; ---- fixed text --------------------------------------------------------
        LDU     #TEXTS
PT1     LDD     ,U++
        BEQ     PT9
        JSR     SETW
        LDB     ,U+             ; font offset (NORM or HILI)
PT2     LDA     ,U+
        BEQ     PT1
        PSHS    B
        ADDA    ,S+
        STA     VDPD
        BRA     PT2
PT9

; ---- sprite start positions --------------------------------------------
        LDX     #SPRX
        LDA     #0
SX1     STA     ,X+
        ADDA    #64
        CMPX    #SPRX+4
        BNE     SX1

; ---- enable display -----------------------------------------------------
        LDA     #$C2            ; 16K, display on, no interrupt, 16x16 sprites
        STA     VDPC
        LDA     #$81
        STA     VDPC

;=====================================================================
; Main loop: one pass per video frame
;=====================================================================
MAIN    LDA     VDPC            ; status: bit 7 = frame flag
        BPL     MAIN
        INC     FRAME
        JSR     DOSPR
        JSR     READJOY
        JSR     DOJOY
        JSR     DOSND
        BRA     MAIN

; ---- move and draw sprites ----------------------------------------------
DOSPR   LDX     #SPRX
        LDB     #4
DS1     INC     ,X+             ; one lane, moving right
        DECB
        BNE     DS1
        LDD     #SATT
        JSR     SETW
        LDX     #SPRX
        LDY     #SPRTAB
        LDB     #4
DS3     LDA     ,Y+             ; Y
        STA     VDPD
        LDA     ,X+             ; X
        STA     VDPD
        LDA     ,Y+             ; pattern name
        STA     VDPD
        LDA     ,Y+             ; colour
        STA     VDPD
        DECB
        BNE     DS3
        LDA     #$D0            ; end of sprite list
        STA     VDPD
        RTS

; ---- read the switch matrix (same method as the game, all 4 rows) -------
READJOY LDA     #$30
        STA     PIACB           ; select DDRB, CB2 stays low
        LDA     #$0F
        STA     PIAPB           ; PB0-3 out, PB4-7 in
        LDA     #$34
        STA     PIACB
        LDX     #JOYS
        LDA     #$80            ; first strobe: PA7 (J2-10)
RJ0     STA     PIAPA           ; this row's strobe high, others low
        LDB     #$0D
RJ1     DECB
        BNE     RJ1
        LDB     PIAPB
        ANDB    #$F0
        STB     ,X+
        LSRA                    ; next: PA6, PA5, PA4
        CMPA    #$08
        BNE     RJ0
        CLR     PIAPA           ; strobes off
        LDA     #$30
        STA     PIACB
        LDA     #$FF
        STA     PIAPB           ; DDRB all out again
        LDA     #$34
        STA     PIACB
        LDA     #$FF
        STA     PIAPB
        RTS

; ---- joystick words: highlighted while pressed ---------------------------
DOJOY   LDX     #JOYWORDS
DJ1     LDD     ,X++
        BEQ     DJ9
        JSR     SETW
        LDY     #JOYS
        LDA     ,X+             ; row index 0-3
        LEAY    A,Y
        LDA     ,X+             ; bit mask
        LDB     #NORM
        ANDA    ,Y
        BEQ     DJ2
        LDB     #HILI
DJ2     LDA     ,X+
        BEQ     DJ1
        PSHS    B
        ADDA    ,S+
        STA     VDPD
        BRA     DJ2
DJ9     RTS

; ---- sound tester ---------------------------------------------------------
DOSND   LDA     JOYOLD
        COMA
        ANDA    JOY
        STA     NEW             ; newly pressed directions
        LDA     JOY
        STA     JOYOLD
        LDA     NEW
        BEQ     DSA
        LDB     #1
        STB     MODE            ; any press -> manual mode
        BITA    #$10            ; RIGHT = next code
        BEQ     DSL
        INC     CODE
DSL     BITA    #$20            ; LEFT = previous code
        BEQ     DSU
        DEC     CODE
DSU     LDB     CODE
        ANDB    #$1F
        STB     CODE
        BITA    #$80            ; UP = play
        BEQ     DSA
        LDA     CODE
        JSR     SENDSND
DSA     LDA     MODE
        BNE     DSSHOW
        DEC     TIMER
        BNE     DSSHOW
        LDA     #180            ; auto: one code every 3 s
        STA     TIMER
        LDA     CODE
        JSR     SENDSND
        LDA     CODE
        INCA
        ANDA    #$1F
        STA     CODE
DSSHOW  LDD     #NAMET+20*32+12
        JSR     SETW
        LDA     CODE
        JSR     HEX2
        LDD     #NAMET+20*32+16
        JSR     SETW
        LDX     #TXAUTO
        LDA     MODE
        BEQ     DSS1
        LDX     #TXMAN
DSS1    JSR     PSTR
        LDD     #NAMET+20*32+29
        JSR     SETW
        LDA     SENT
        JSR     HEX2
        RTS

; ---- send sound command in A (nybble + CB2 handshake) ----------------------
SENDSND STA     SENT
        PSHS    A
        ORA     #$F0
        STA     PIAPB           ; low nybble on PB0-3
        LDB     #$3C
        STB     PIACB           ; CB2 high
        PULS    A
        LSRA
        LSRA
        LSRA
        LSRA
        ORA     #$F0
        PSHS    X
        PULS    X
        STA     PIAPB           ; high nybble on PB0-3
        LDB     #$34
        STB     PIACB           ; CB2 low
        RTS

; ---- helpers ----------------------------------------------------------------
SETW    STB     VDPC            ; VRAM write address in D
        ANDA    #$3F
        ORA     #$40
        STA     VDPC
        RTS

COPYFONT LDX    #FONT
        LDY     #512
CF1     LDA     ,X+
        STA     VDPD
        LEAY    -1,Y
        BNE     CF1
        RTS

PSTR    LDA     ,X+             ; print zero-terminated string, normal font
        BEQ     PS9
        ADDA    #NORM
        STA     VDPD
        BRA     PSTR
PS9     RTS

HEX2    PSHS    A               ; print A as two hex digits
        LSRA
        LSRA
        LSRA
        LSRA
        BSR     HEX1
        PULS    A
        ANDA    #$0F
HEX1    CMPA    #10
        BLO     HX1
        ADDA    #7
HX1     ADDA    #$30+NORM
        STA     VDPD
        RTS

RTIV    RTI

;=====================================================================
; Data
;=====================================================================
VDPREGS FCB     $00             ; R0 Graphics I
        FCB     $82             ; R1 16K, blanked, 16x16 sprites
        FCB     $06             ; R2 name table  $1800
        FCB     $80             ; R3 colour table $2000
        FCB     $00             ; R4 pattern table $0000
        FCB     $36             ; R5 sprite attr  $1B00
        FCB     $07             ; R6 sprite patt  $3800
        FCB     $01             ; R7 backdrop black

COLTAB  FCB     $F1                                     ; group 0
        FCB     $11,$22,$33,$44,$55,$66,$77,$88         ; bars 1-8
        FCB     $99,$AA,$BB,$CC,$DD,$EE,$FF             ; bars 9-15
        FCB     $F1,$F1,$F1,$F1,$F1,$F1,$F1,$F1         ; normal font
        FCB     $1B,$1B,$1B,$1B,$1B,$1B,$1B,$1B         ; highlight font

; sprites: Y, pattern name, colour (X kept in RAM)
SPRTAB  FCB     175,0,11        ; yellow ball + 3 diamonds
        FCB     175,4,8
        FCB     175,4,13
        FCB     175,4,7

TEXTS
        FDB     NAMET+0*32+1
        FCB     HILI
        FCC     " VIDIOT BENCH TEST ROM  V1.3  "
        FCB     0
        FDB     NAMET+10*32+1
        FCB     NORM
        FCC     "1 2 3 4 5 6 7 8 9 A B C D E F"
        FCB     0
        FDB     NAMET+12*32+3
        FCB     NORM
        FCC     "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
        FCB     0
        FDB     NAMET+13*32+2
        FCB     NORM
        FCC     "0123456789 !#$()*+,-./:<=>?"
        FCB     0
        FDB     NAMET+15*32+0
        FCB     NORM
        FCC     "J2-10 JOY:"
        FCB     0
        FDB     NAMET+16*32+0
        FCB     NORM
        FCC     "J2-14 AUX:"
        FCB     0
        FDB     NAMET+17*32+0
        FCB     NORM
        FCC     "J2-15 AUX:"
        FCB     0
        FDB     NAMET+18*32+0
        FCB     NORM
        FCC     "J2-16 AUX:"
        FCB     0
        FDB     NAMET+20*32+0
        FCB     NORM
        FCC     "SOUND CODE:"
        FCB     0
        FDB     NAMET+20*32+24
        FCB     NORM
        FCC     "SENT"
        FCB     0
        FDB     NAMET+21*32+0
        FCB     NORM
        FCC     "UP=PLAY  LEFT/RIGHT=CHANGE CODE"
        FCB     0
        FDB     0

; switch words: name-table address, row index, bit mask, text
JOYWORDS
        FDB     NAMET+15*32+11
        FCB     0,$80
        FCC     "UP"
        FCB     0
        FDB     NAMET+15*32+15
        FCB     0,$40
        FCC     "DOWN"
        FCB     0
        FDB     NAMET+15*32+21
        FCB     0,$20
        FCC     "LEFT"
        FCB     0
        FDB     NAMET+15*32+26
        FCB     0,$10
        FCC     "RIGHT"
        FCB     0
        FDB     NAMET+16*32+11
        FCB     1,$80
        FCC     "A1"
        FCB     0
        FDB     NAMET+16*32+15
        FCB     1,$40
        FCC     "A2"
        FCB     0
        FDB     NAMET+16*32+21
        FCB     1,$20
        FCC     "A3"
        FCB     0
        FDB     NAMET+16*32+26
        FCB     1,$10
        FCC     "A4"
        FCB     0
        FDB     NAMET+17*32+11
        FCB     2,$80
        FCC     "B1"
        FCB     0
        FDB     NAMET+17*32+15
        FCB     2,$40
        FCC     "B2"
        FCB     0
        FDB     NAMET+17*32+21
        FCB     2,$20
        FCC     "B3"
        FCB     0
        FDB     NAMET+17*32+26
        FCB     2,$10
        FCC     "B4"
        FCB     0
        FDB     NAMET+18*32+11
        FCB     3,$80
        FCC     "C1"
        FCB     0
        FDB     NAMET+18*32+15
        FCB     3,$40
        FCC     "C2"
        FCB     0
        FDB     NAMET+18*32+21
        FCB     3,$20
        FCC     "C3"
        FCB     0
        FDB     NAMET+18*32+26
        FCB     3,$10
        FCC     "C4"
        FCB     0
        FDB     0

TXAUTO  FCC     "AUTO  "
        FCB     0
TXMAN   FCC     "MANUAL"
        FCB     0

SPRPAT
        INCLUDE "sprites.inc"

FONT
        INCLUDE "font.inc"

;---------------------------------------------------------------------
        ORG     $FFF0
        FDB     RTIV            ; reserved
        FDB     RTIV            ; SWI3
        FDB     RTIV            ; SWI2
        FDB     RTIV            ; FIRQ
        FDB     RTIV            ; IRQ
        FDB     RTIV            ; SWI
        FDB     RESET           ; NMI  (SW1 "video test" = restart)
        FDB     RESET           ; RESET
        END
