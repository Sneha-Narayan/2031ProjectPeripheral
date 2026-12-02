ORG 0

;loop

    

LoopModeFunc: 
 	LOADI 1
 	OUT B_Mode ; loop mode: B will reload with duration and run again
  	LOAD fiveSec
  	OUT B_Load ; set duration to 5
  	LOADI 2
  	OUT B_State ;start the timer
    
ShowingLoop:
  	CALL Clear
  	CALL PauseResumeFunc

	LOADI 0

	STORE Seconds
	IN B_Remaining
	STORE inMs
    Load inMs
    
Display:
    JZERO Done
    JNEG Done
    SUB OneSec
    STORE inMs
    LOAD Seconds
    ADDI 1
    STORE Seconds
    LOAD inMs
    JUMP Display

Done:
    LOAD Seconds
    OUT HEX0
    
  	JUMP ShowingLoop


PauseResumeFunc:
  	IN Switches
  	AND IsolatePause
  	JZERO Resume
  	LOADI 1
  	OUT B_State
  	JUMP PauseResumeFunc

Resume:
  	LOADI 2
  	OUT B_State
  	RETURN


Clear:
  	IN Switches
    AND IsolateClear
    JZERO DontClear
  	LOADI 0
  	OUT B_State
  	LOADI 0
  	OUT HEX0
  	OUT HEX1

WaitClear:
	IN Switches
    AND IsolateClear
    JNZ WaitClear
	LOADI 3
    OUT B_State

 DontClear:
  	RETURN
  



OneSec: DW 1000
inMs: DW 0
Seconds: DW 0


IsolatePause: DW &B0100000000
IsolateClear: DW &B1000000000

; SCOMP and DualTimer I/O addresses
fiveSec: DW 5000
Switches: EQU 000
LEDs: EQU 001
Timer: EQU 002
Hex0: EQU 004
Hex1: EQU 005
B_Remaining: EQU &H74
B_Load: EQU &H75
B_Mode: EQU &H76
B_State: EQU &H77

