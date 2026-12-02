ORG 0

;loop

 	LOADI 0
 	OUT B_Mode ; one-shop mode 
  	LOAD time
  	OUT B_Load ; set duration to 5

    ; Display initial duration (5132 ms)
    LOAD time
    OUT Hex0

  	LOADI 2
  	OUT B_State ;start the timer

loop:
   	;converting to normal numbers
	IN    B_Remaining   
    STORE storeSeconds
    LOADI 0
    STORE inMS

;one second
OneSecVal:
    LOAD  storeSeconds ; if the value is decremented a second
    SUB   value1000
    JNEG  hundredMS
    STORE storeSeconds
    LOAD  inMS
    ADD   adding1000 ; make it show in ms
    STORE inMS
    JUMP  OneSecVal

;0.1 second
hundredMS:                
    LOAD  storeSeconds
    SUB   value100
    JNEG  tenMS
    STORE storeSeconds
    LOAD  inMS
    ADD   adding100
    STORE inMS
    JUMP  hundredMS

;0.01 sec
tenMS:                  
    LOAD  storeSeconds
    SUB   value10
    JNEG  oneMS
    STORE storeSeconds
    LOAD  inMS
    ADD   adding10
    STORE inMS
    JUMP  tenMS

;0.001 sec
oneMS:
    LOAD  storeSeconds
    SUB   value1
    JNEG  Display
    STORE storeSeconds
    LOAD  inMS
    ADD   adding1
    STORE inMS
    JUMP  oneMS

Display:
	;after everything: show on hex
	LOAD  inMS
    OUT   Hex0 
    CALL PauseResumeFunc
    JUMP  loop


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
    
    
storeSeconds: DW 0
inMS: DW 0

value1000: DW 1000
value100: DW 100
value10: DW 10
value1: DW 1
adding1000: DW &H1000
adding100: DW &H100
adding10: DW &H10
adding1: DW &H1

IsolatePause: DW &B0000000010



; SCOMP and DualTimer I/O addresses
time: DW 5132
Switches: EQU 000
LEDs: EQU 001
Timer: EQU 002
Hex0: EQU 004
Hex1: EQU 005
B_Remaining: EQU &H74
B_Load: EQU &H75
B_Mode: EQU &H76
B_State: EQU &H77