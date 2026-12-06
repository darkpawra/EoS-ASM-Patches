; -------------------------------------------------------------------------
; Darkpawra 20/10/2026
; Deals damage to the target, with a 100% chance to inflict either Terrified, Petrified or Slow. (equal chance of each outcome) Includes the usual features of Earthquake, like the screen shake and double damage to digging targets.
; Based on the template provided by https://github.com/SkyTemple
; Uses the naming conventions from https://github.com/UsernameFodder/pmdsky-debug
; -------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For US
.definelabel MoveStartAddress, 0x2330134
.definelabel MoveJumpAddress, 0x23326CC
.definelabel DealDamage, 0x2332B20
.definelabel DungeonRandInt, 0x022eaa98
.definelabel TryInflictTerrifiedStatus, 0x02314e60
.definelabel TryInflictPetrifiedStatus, 0x0231346c
.definelabel LowerSpeed, 0x02314954
.definelabel DefenderAbilityIsActive, 0x02322d64
.definelabel DUNGEON_PTR, 0x02353538

; Constants
.definelabel TRUE, 0x1
.definelabel FALSE, 0x0

; File creation
.create "./code_out.bin", 0x02330134
    .org MoveStartAddress
    .area MaxSize
		sub 	r13, r13, #0x4
        ; Usable Variables: 
        ; r6 = Move ID
        ; r9 = User Monster Structure Pointer
        ; r4 = Target Monster Structure Pointer
        ; r8 = Move Data Structure Pointer (8 bytes: flags [4 bytes], move_id [2 bytes], pp_left [1 byte], boosts [1 byte])
        ; r7 = ID of the item that called this move (0 if the move effect isn't from an item)
        ; Returns: 
        ; r10 (bool) = ???
        ; Registers r4 to r9, r11 and r13 must remain unchanged after the execution of that code
	
	
		; Setup and possibly screen shake?
		ldr     r1,=DUNGEON_PTR
		ldr     r2,[r4,#0xb4]              	; Load defender's monster data structure.
		ldr     r12,[r1,#0x0]
		mov     r0,#0xC
		add     r12,r12,#0x1A000
		str     r0,[r12,#0x234]           	; Store 12 at DUNGEON_PTR+0x1A234.

		ldr     r12,[r1,#0x0]
		mov     r1,#0x0
		add     r12,r12,#0x1A000
		str     r1,[r12,#0x238]            	; Store 0 at DUNGEON_PTR+0x1A238.

		; Checking defender for dig charging turn
		ldrb    r12,[r2,#0xd2]
		mov     r10,#0x1                    ; Default damage multiplier / parameter = 1.
		cmp     r12,#0xA                   	; Check whether defender's value is 10.
		moveq   r10,#0x2                    ; If equal, change parameter to 2.	
		
	
	Damage:
	    ; Damage the target.
        str 	r7,[r13,#0x0]
        mov 	r0,r9
        mov 	r1,r4
        mov 	r2,r8
		mov     r3,r10,lsl #0x8             ; Shift parameter left 8 bits (0x100 or 0x200).
        bl  	DealDamage
		cmp 	r0,#0
		beq 	Return
		
		; Check Shield Dust on target
		mov		r0,r9
		mov 	r1,r4
		mov 	r2,#0x4C
		mov 	r3,#1
		bl  	DefenderAbilityIsActive

		cmp 	r0,#0
		bne 	Success

		; Equal chance for each effect
		mov 	r0,#0x3
		bl  	DungeonRandInt

		cmp		r0,#0x0
		beq		InflictTerrified

        cmp     r0,#1
        beq     InflictPetrified

        b       InflictLowerSpeed

	InflictTerrified:
        mov     r0,r9
        mov     r1,r4
        bl      TryInflictTerrifiedStatus
        b       Success

	InflictPetrified:
        mov     r0,r9
        mov     r1,r4
        bl      TryInflictPetrifiedStatus
        b       Success

	InflictLowerSpeed:
        mov     r0,r9
        mov     r1,r4
        mov     r2,#0x1
        mov     r3,#0x1
        bl      LowerSpeed
        b       Success

	Success:
		mov		r0,#0x1
		
	Return:
		mov		r10,r0
		add		r13, r13, #0x4
        b		MoveJumpAddress
        .pool
    .endarea
.close

; Note 1: The game uses the 8 bits at the end as a kind of fraction/decimal
; where the denominator is 256. So in this context, 0x100 means
; (256/256) = 1