; one_shot_demo.asm (SCOMP Assembly)
; Timer A: 12-second one-shot countdown
; HEX5-HEX4: Total elapsed time (seconds)
; HEX3-HEX2: Timer A duration (seconds)
; HEX1-HEX0: Timer A remaining (seconds)
; Sneha Narayan, Sanjushree Bastia, Shan Momin, Muge Zhang, and Zeyu Chen
; ECE L05
; 11/19/2026

ORG 0

Start:
    ; Configure Timer A for one-shot mode
    LOADI 0
    OUT A_Mode

    ; Initialize Timer A to 12 seconds (12000 ms)
    LOAD TimerDuration
    OUT A_Duration


; Main display loop
Display:

    ; Display total elapsed time
    IN Elapsed
    STORE TempTicks

    CALL ConvertTime

    ; Display elapsed seconds
    LOAD Seconds
    STORE Value

    CALL SplitDigits

    LOAD Ones
    OUT HEX4

    LOAD Tens
    OUT HEX5


    ; Display Timer A duration
    IN A_Duration
    STORE TempTicks

    CALL ConvertTime

    LOAD Seconds
    STORE Value

    CALL SplitDigits

    LOAD Ones
    OUT HEX2

    LOAD Tens
    OUT HEX3


    ; Display Timer A remaining
    IN A_Remaining
    STORE TempTicks

    CALL ConvertTime

    LOAD Seconds
    STORE Value

    CALL SplitDigits

    LOAD Ones
    OUT HEX0

    LOAD Tens
    OUT HEX1

    JUMP Display


; Convert milliseconds to seconds
; TEMP / 1000 using repeated subtraction
ConvertTime:
    LOADI 0
    STORE Seconds

ConvertLoop:
    LOAD TempTicks
    SUB Thousand
    JNEG ConvertDone

    STORE TempTicks

    LOAD Seconds
    ADDI 1
    STORE Seconds

    JUMP ConvertLoop

ConvertDone:
    RETURN


; Split decimal value into tens and ones
SplitDigits:
    LOADI 0
    STORE Tens

SplitLoop:
    LOAD Value
    SUB Ten
    JNEG SplitDone

    STORE Value

    LOAD Tens
    ADDI 1
    STORE Tens

    JUMP SplitLoop

SplitDone:
    LOAD Value
    STORE Ones

    RETURN


; Timer configuration
TimerDuration: DW 12000

; Working memory
TempTicks: DW 0
Seconds:   DW 0
Value:     DW 0
Tens:      DW 0
Ones:      DW 0

; Constants
Thousand: DW 1000
Ten:      DW 10

; Standard SCOMP I/O
HEX0: EQU &H02
HEX1: EQU &H03
HEX2: EQU &H04
HEX3: EQU &H05
HEX4: EQU &H06
HEX5: EQU &H07

; DualTimer I/O
A_Remaining: EQU &H70
A_Duration:  EQU &H71
A_Mode:      EQU &H72
A_State:     EQU &H73

Elapsed:     EQU &H78
