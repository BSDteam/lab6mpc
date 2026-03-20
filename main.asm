;
; AssemblerApplication3.asm
;
; Created: 20.03.2026 21:25:40
; Author : Sunrise
;


.include "m32adef.inc"
.org $000 rjmp Init
.org $002 rjmp P_INT0
.org $004 rjmp P_INT1
.org OVF0addr rjmp Timer_owf
.org OC0addr rjmp Timer_cmp


.dseg
.org 0x60
mas_a: .byte 16
mas_b: .byte 16
.org 0x85
mas_c: .byte 16


.cseg
.org 0x100
	RUN_LABA2:
    ldi r26, low(mas_a)
    ldi r27, high(mas_a)
    ldi r20, 16 // counter 
    ldi r21, 1 //accum

fill_a: // просто 1-16
    st x+, r21
    inc r21
    dec r20
    brne fill_a

    ldi r26, low(mas_b)
    ldi r27, high(mas_b)
    ldi r20, 16 // counter 
    ldi r21, 32 //accum

fill_b: // четные с 32  до 0
    st x+, r21
    subi r21, 2
    dec r20
    brne fill_b

    ldi r26, low(mas_a)    // x - mas a
    ldi r27, high(mas_a)
    ldi r28, low(mas_b)    // y - mas b
    ldi r29, high(mas_b)
    ldi r30, low(mas_c)    // z - mas c
    ldi r31, high(mas_c)


    ldi r20, 16 // counter 
    ldi r25, 0
taking_b:
    ld r23, y+
    ldi r26, low(mas_a)
    ldi r27, high(mas_a)
    ldi r24, 16
search_in_a:
    ld r22, x+
    cp r22,r23
    breq add_in_c
    dec r24
    brne search_in_a
    rjmp next_b
add_in_c:
    st z+, r23
    inc r25
next_b:
    dec r20
    brne taking_b

// sorting c
// r25 - len(c)
// r24 - buf next
// r23 - buf now
// r22 - counter outside
// r21 - counter inside
mov r22, r25
dec r22

start_c:
    ldi r30, low(mas_c)    // z - mas c
    ldi r31, high(mas_c)

    mov r21, r25
    dec r21

comparing:
    ld r23, z+
    ld r24, z
    cp r23,r24
    brlo no_swap
    breq no_swap
swaping:
    st z, r23
    st -z, r24
    inc r30
    brcc no_swap //check carry
    inc r31
no_swap:
    dec r21
    brne comparing
    dec r22
    brne start_c
    nop
	ret
; Replace with your application code
//.cseg
.def Temp = r16
.def CurMode = r17
.def ChooseMode = r18
.def Stage = r19
.def TmpCalc = r20
.def lenC = r21

.def SetupData = r22

//.org $000 rjmp Init
//.org $002 rjmp P_INT0
//.org $004 rjmp P_INT1
//.org OVF0addr rjmp Timer_owf
//.org OC0addr rjmp Timer_cmp
//.org 0x1000
.set CK_1 = 0b001
.set CK_8 = 0b010
.set CK_64 = 0b011
.set CK_256 = 0b100
.set CK_1024 = 0b001


//.cseg

P_INT0:

inc ChooseMode
cpi ChooseMode, 4
brlo ShowMode
clr ChooseMode
ShowMode:
out PORTB, ChooseMode 

reti



P_INT1:
clr Stage
cpi ChooseMode, 0
breq ch_mode_0

mov CurMode, ChooseMode
clr ChooseMode
ldi SetupData, CK_1024
out TCCR0, SetupData

ldi SetupData, 0
out TCNT0, SetupData
reti

ch_mode_0:
ldi SetupData, 0
out TCCR0, SetupData
out TCNT0, SetupData
reti




reti

Init:
ser SetupData
out ddrb, SetupData
ldi SetupData, 3
out TIMSK, SetupData
// Вписать число в порт, если что - {out PORTB, Rx}
// TCNT0 - текущее значение счёсчика
// OCR0 - Эталонное значение для сравнения
// TCCR0 - Для переключения передач
sei
ldi SetupData, 0b1010
out MCUCR, SetupData
ldi SetupData, 0b11000000
out GICR, SetupData


ldi Temp, low(RAMEND)
out SPL, Temp
ldi Temp, high(RAMEND)
out SPH, Temp
// Теперь стек начинаетсягде то в конце озу
call RUN_LABA2
// Сюда воткнуть еще вызов на вторую лабу (Читай посчитать массив C)
SPIM:
jmp SPIM

Timer_owf:
cpi CurMode,1
brlo owf_case0
breq owf_case1
brsh owf_case2

owf_case0:
ldi SetupData, CK_1024
out TCCR0, SetupData

ldi SetupData, 128
out OCR0, SetupData

ldi ZL, low(mas_c)
ldi ZH, high(mas_c)

add ZL, Stage
    brcc no_inc   ; Если нет переноса, пропускаем инкремент ZH
    inc ZH
no_inc:

ld Temp,Z
out PORTB, Temp
cp Stage,LenC
inc Stage
brlo skip_clr_Stage
	clr Stage
skip_clr_Stage:
reti

owf_case1:
ser Temp
out PORTB, Temp
clr Temp

cpi Stage,128
brsh oc1_skip1
;если stage < 128 то
add Temp, Stage
add Temp, Stage
;	TmpCalc переменная = stage * 2 
cpi Temp,10
brsh oc1_skip1
ldi Temp,10
	;если TmpCalc < 10 то TmpCalc = 10
oc1_skip1:
	;если stage >= 128 то TmpCalc = 10
cpi Stage, 128
brlo oc1_skip2
ldi Temp,10
oc1_skip2:

inc Stage
out OCR0, Temp
ldi SetupData, CK_1024
reti

owf_case2:
ser SetupData
out PORTB, SetupData

cpi stage, 64
brsh higher_64
	ldi Temp, CK_1024
	out TCCR0, Temp
	ldi Temp, 15*1
	out OCR0, Temp

  jmp oc2_End

higher_64:
  cpi stage, 128
  brsh higher_128

  	ldi Temp, CK_256
	out TCCR0, Temp
	ldi Temp, 15*4
	out OCR0, Temp


  jmp oc2_End

higher_128:
  cpi stage, 192
  brsh higher_192

  	ldi Temp, CK_64
	out TCCR0, Temp
	ldi Temp, 15*16
	out OCR0, Temp


  jmp oc2_End

higher_192:

	ldi Temp, CK_256
	out TCCR0, Temp
	ldi Temp, 15*4
	out OCR0, Temp

  jmp oc2_End

oc2_End:
inc Stage
reti

Timer_cmp:
cpi CurMode,1
brlo cmp_case0
breq cmp_case1
brsh cmp_case2

cmp_case0:
reti
cmp_case1:
ldi SetupData, 0
out PORTB, SetupData
reti
cmp_case2:
ldi SetupData, 0
out PORTB, SetupData
reti
// Прерывание посередине



