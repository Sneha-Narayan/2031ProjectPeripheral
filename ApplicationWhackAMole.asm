
;whack a mole game
;ECE 2031 DualTimer Project
;15 second game with 3 rounds
;each round is 5 seconds with a max of 10 moles
;switches 0-3 are used to answer
;switch 8 is used to pause
;switch 9 is used to start
;HEX5-4 shows the round number
;HEX3-2 shows the total score
;HEX1-0 shows the time left in the round

ORG 0

;setup

Start:
    ;clear the score and displays
    LOADI 0
    STORE Ones
    STORE Tens
    STORE MolesHit
    OUT LEDs
    OUT RoundDisplay
    OUT GameDisplay

     ;timer A is in one shot mode
    OUT A_Mode

    ;timer B is in loop mode
    LOADI 1
    OUT B_Mode

    ;we start at round 1
    LOADI 1
    STORE RoundNum

;make sure the switches are down before starting

ResetWait:
    IN Switches
    AND StartInputs
    JNZ ResetWait

StartWait:
    ;wait for the player to raise switch 9
    IN Switches
    AND StartInputs
    SUB StartBit
    JNZ StartWait

    ;force the display to update when the game starts
    LOADI -1
    STORE LastSec

    ;load timer A with 15 seconds
    LOAD GameTime
    OUT A_Load

    ;load timer B with 5 seconds
    ;we only load it once since its in loop mode
    LOAD RoundTime
    OUT B_Load

    ;get the starting value of timer B
    IN B_Remaining
    STORE OldB

    CALL ShowRound
    CALL ShowTime

    JUMP NewMole

;start the next round

NewRound:
    ;check if the entire game is over
    IN A_State
    SUB DoneState
    JZERO GameOver

    ;dont go past round 3
    LOAD RoundNum
    SUB MaxRounds
    JZERO GameOver

    ;increase the round number
    LOAD RoundNum
    ADDI 1
    STORE RoundNum

    ;reset the number of moles hit for this round
    ;we dont reset the total score
    LOADI 0
    STORE MolesHit
    STORE Ready
    STORE Active
    OUT LEDs

    CALL ShowRound
    CALL ShowTime

    JUMP NewMole

;choose the next mole

NewMole:
    ;check if timer A is done
    IN A_State
    SUB DoneState
    JZERO GameOver

    ;check if timer B started another round
    CALL CheckB
    JNZ NewRound

    ;check if the player already hit 10 moles
    LOAD MolesHit
    SUB MaxMoles
    JZERO RoundWait

    ;we use bits 6 and 7 of elapsed to choose an LED
    ;shift right by 6 and isolate the last two bits
    IN Elapsed
    SHIFT -6
    AND LEDMask

    ;choose between the 4 LEDs depending on the value
    JZERO LED0
    ADDI -1
    JZERO LED1
    ADDI -1
    JZERO LED2

LED3:
    LOADI 8
    JUMP SetLED

LED2:
    LOADI 4
    JUMP SetLED

LED1:
    LOADI 2
    JUMP SetLED

LED0:
    LOADI 1

SetLED:
    ;store the LED value so we know the correct answer
    STORE Target
    OUT LEDs

;the mole is now active
    LOADI 1
    STORE Active

    ;player has to lower their switches before answering
    LOADI 0
    STORE Ready

;main part of the game

Play:
    ;check if the player wants to pause
    CALL PauseGame

     ;check if the 15 seconds are up
    IN A_State
    SUB DoneState
    JZERO GameOver

     ;check if the 5 second round ended
    CALL CheckB
    JNZ NewRound

    ;display the remaining time in this round
    CALL ShowTime

    ;only look at switches 0-3
    IN Switches
    AND SwitchMask
    JZERO SwitchDown

;store the players answer
    STORE Guess

    ;make sure the player lowered their switches first
    LOAD Ready
    JZERO Play

      ;dont allow another answer until the switches are down
    LOADI 0
    STORE Ready

    ;check if the player hit the right mole
    LOAD Guess
    SUB Target
    JZERO Correct

    ;if they got it wrong they can try again
    ;the same mole stays on until they get it right
    JUMP Play

SwitchDown:
    ;allow the player to answer again
    LOAD Active
    STORE Ready
    JUMP Play

;scoring

Correct:
    ;check timer A again before giving a point
    IN A_State
    SUB DoneState
    JZERO GameOver

     ;make sure the round didnt end while answering
    CALL CheckB
    JNZ NewRound

        ;turn off the current mole
    LOADI 0
    STORE Active
    STORE Ready
    OUT LEDs

     ;increase the number of moles hit in this round
    LOAD MolesHit
    ADDI 1
    STORE MolesHit

      ;increase the total score
    LOAD Ones
    ADDI 1
    STORE Ones

     ;carry over if the ones place reaches 10
    SUB Ten
    JNZ UpdateScore
     ;reset the ones place
    LOADI 0
    STORE Ones

      ;increase the tens place
    LOAD Tens
    ADDI 1
    STORE Tens

UpdateScore:
    ;force the display to update since the score changed
    ;even if the remaining time is still the same
    LOADI -1
    STORE LastSec

    CALL ShowTime

    ;check if the player hit all 10 moles
    LOAD MolesHit
    SUB MaxMoles
    JZERO RoundWait

    ;if theres still moles left we show another one
    JUMP NewMole

;player got all 10 moles before the round ended

RoundWait:
    ;turn off the LEDs since theres no more moles this round
    LOADI 0
    OUT LEDs
    STORE Ready
    STORE Active

WaitNext:
    ;player can still pause while waiting for the next round
    CALL PauseGame

    ;check if the entire game ended
    IN A_State
    SUB DoneState
    JZERO GameOver

    ;wait for timer B to loop on its own
    CALL CheckB
    JNZ NewRound

    ;keep showing the remaining time while waiting
    CALL ShowTime

    JUMP WaitNext

;end of the game

GameOver:
    ;turn off the LEDs
    LOADI 0
    OUT LEDs

    ;stop timer B so it doesnt keep looping
    OUT B_State

    ;set the remaining round time to 0
    LOADI 0
    STORE Sec

    ;keep the final round number and score displayed
    CALL ShowRound
    CALL ShowDisplay

End:
    ;stay here until the board is reset
    JUMP End

;function to check if timer B has looped

CheckB:
    ;read the current value of timer B
    IN B_Remaining
    STORE NewB

    ;compare the new value to the previous value
    ;normally the new value should be smaller
    SUB OldB

    ;if the new value is bigger then B looped back up
    JPOS BReset

    ;save the current value for the next time we check
    LOAD NewB
    STORE OldB

    ;return 0 if B hasnt looped yet
    LOADI 0
    RETURN

BReset:
    ;store the new value after B looped
    LOAD NewB
    STORE OldB

    ;return 1 so we know the round ended
    LOADI 1
    RETURN

;pause functionality

PauseGame:
    ;isolate switch 8
    IN Switches
    AND PauseBit
    JZERO PauseEnd

    ;writing 1 pauses both timers
    LOADI 1
    OUT A_State
    OUT B_State

PauseWait:
    ;wait until switch 8 is lowered
    ;we dont need to keep writing to the timers
    IN Switches
    AND PauseBit
    JNZ PauseWait

    ;writing 2 resumes both timers
    LOADI 2
    OUT A_State
    OUT B_State

PauseEnd:
    RETURN

;display the current round on HEX5-4

ShowRound:
    LOAD RoundNum
    OUT RoundDisplay
    RETURN

;get the remaining time in the current round

ShowTime:
    ;we read timer B instead of A since we want round time
    IN B_Remaining
    STORE Temp

    ;start seconds at 0
    LOADI 0
    STORE Sec

;convert milliseconds to seconds

TimeLoop:
    LOAD Temp

    ;stop once we reach 0 or a negative number
    JZERO TimeDone
    JNEG TimeDone

    ;subtract 1000 ms at a time
    SUB Thousand
    STORE Temp

    ;add one second every time we subtract 1000
    LOAD Sec
    ADDI 1
    STORE Sec

    JUMP TimeLoop

TimeDone:
    ;compare the seconds to what was last displayed
    ;if the seconds are the same we dont need to update
    LOAD Sec
    SUB LastSec
    JZERO TimeSkip

    ;store the new seconds value
    LOAD Sec
    STORE LastSec

    ;update the display since the time changed
    JUMP ShowDisplay

TimeSkip:
    ;return without writing to the display
    RETURN

;display the score and remaining round time together

ShowDisplay:
    ;put the tens digit of the score in HEX3
    LOAD Tens
    SHIFT 12
    STORE DisplayVal

    ;put the ones digit of the score in HEX2
    LOAD Ones
    SHIFT 8
    ADD DisplayVal
    STORE DisplayVal

    ;put the remaining seconds in HEX0
    ;HEX1 stays at 0 since the round is only 5 seconds
    LOAD Sec
    ADD DisplayVal

    ;send all 4 digits to HEX3-0
    OUT GameDisplay
    RETURN

;time values in milliseconds
;timer A runs once for 15 seconds
;timer B loops every 5 seconds

GameTime:    DW 15000
RoundTime:   DW 5000

;variables

Ones:        DW 0
Tens:        DW 0
RoundNum:    DW 0
MolesHit:    DW 0
Target:      DW 0
Guess:       DW 0
Temp:        DW 0
Sec:         DW 0
LastSec:     DW 0
OldB:        DW 0
NewB:        DW 0
Ready:       DW 0
Active:      DW 0
DisplayVal:  DW 0

;constants

MaxMoles:    DW 10 ;max number of moles per round
MaxRounds:   DW 3   ;total number of rounds
SwitchMask:  DW 15  ;isolates switches 0-3
LEDMask:     DW 3    ;isolates the last two bits
DoneState:   DW 3 ;state when the timer is done
Ten:         DW 10
Thousand:    DW 1000 ;used to convert ms to seconds
StartInputs: DW &H030F ;checks switches 0-3, 8 and 9
StartBit:    DW &H0200  ;switch 9

;programmer can choose which switch pauses the game
;we chose switch 8

PauseBit:    DW &B0100000000

;STANDARD SCOMP I/O

Switches:     EQU &H00
LEDs:         EQU &H01
GameDisplay:  EQU &H04
RoundDisplay: EQU &H05

;DUALTIMER I/O

;timer A controls the entire game

A_Remaining: EQU &H70
A_Load:      EQU &H71
A_Mode:      EQU &H72
A_State:     EQU &H73

;timer B controls each round

B_Remaining: EQU &H74
B_Load:      EQU &H75
B_Mode:      EQU &H76
B_State:     EQU &H77

;used to choose which LED turns on

Elapsed:     EQU &H78
