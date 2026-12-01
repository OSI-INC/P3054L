; P3054L Long-Life Intraperitoneal Transmitter Main Program.
;
; This program is written for the RMC5 Reduced Instruction
; Set Microcontroller, Five-Bit Opcodes configured with a
; ten-bit address. Addresses 0x000 to 0x0FF provide the
; constants 0x00 to 0xFF. A read from any location in this
; range returns an eight-bit constant equal to the lower 
; eight bits of the address. Addresses 0x300 to 0x3FF are
; occupied by the process RAM. In this region, we can 
; read and write using the RMC5's index register, IX, by
; loading IX with an offset from address 0x300.

; -----------------------------------------------
; Constant Declarations.
; -----------------------------------------------

; Control Register Locations.

const mmu_drq   0x0201
const mmu_sr    0x0202
const mmu_i2cin 0x0203
const mmu_dack  0x0211
const mmu_sacc  0x0212
const mmu_cmp   0x0214
const mmu_saddr 0x0218
const mmu_shift 0x0221
const mmu_xch   0x0222
const mmu_rfc   0x0224
const mmu_fck   0x0228
const mmu_dfr   0x0241
const mmu_rst   0x0242
const mmu_acfg  0x0244
const mmu_led   0x0248
const mmu_i2c00 0x0280
const mmu_i2c01 0x0281
const mmu_i2cA0 0x0282
const mmu_i2cA1 0x0283
const mmu_i2cZ0 0x0284
const mmu_i2cZ1 0x0285

; Variables in RAM. These include scratchpad registers
; that we use in place of CPU-resident registers. 

const reg_B     0x0300 
const reg_C     0x0301
const reg_D     0x0302
const reg_E     0x0303
const reg_H     0x0304
const reg_L     0x0305
const scr_0     0x0306
const scr_1     0x0307
const cmd_cnt   0x0308
const cmd_buff  0x0310

; Pointers to RAM. These are offsets from the base of
; the RAM space. When loaded into IX the RMC5 will add
; 0x300 to obtain the address of location in RAM. These
; pointers are eight-bit constants. When we load them
; into IX, we start by loading A with the contents of
; the absolute address of the pointer, which will load
; its eight-bit value from the constant space. Now we
; push A, pop IX and we have the eight-bit offset 
; pointer in IX ready for ld A,(IX) and ld (IX),A.

const scr_0_ptr      0x06
const scr_1_ptr      0x07
const cmd_buff_ptr   0x10

; -----------------------------------------------
; Boot and Interrupt Vectors.
; -----------------------------------------------

start_sp:
	jp boot
	
interrupt_sp:
	jp interrupt

; -----------------------------------------------
; Include Files.
; -----------------------------------------------

include "I2C.asm"

; -----------------------------------------------
; Sample Register Write Routines
; -----------------------------------------------

; Load a sixteen-bit sample from B:C into the eighteen-bit
; Sample Register, left justified.

sample_load16:
    ld A,(8)
    ld (reg_E),A
    ld A,(reg_B)
    call sample_shift

    ld A,(8)
    ld (reg_E),A
    ld A,(reg_C)
    call sample_shift

    ld A,(0x04)
    ld (mmu_sacc),A
    ld (mmu_sacc),A
    ret

; Load a twelve-bit sample from B:C into the eighteen-bit
; Sample Register, left justified. Ignore upper nibble of B.

sample_load12:
    ld A,(4)
    ld (reg_E),A
    ld A,(reg_B)
    rl A
    rl A
    rl A
    rl A
    call sample_shift

    ld A,(8)
    ld (reg_E),A
    ld A,(reg_C)
    call sample_shift

    ld A,(0x04)
    ld (mmu_sacc),A
    ld (mmu_sacc),A
    ld (mmu_sacc),A
    ld (mmu_sacc),A
    ld (mmu_sacc),A
    ld (mmu_sacc),A
    ret

; Shift reg_E bits from A into the Sample Register,
; most significant bit first.

sample_shift:
    rl A
    ld (reg_D),A
    ld A,(0x04)
    jp nc,sample_shift_bit
    or A,(0x10)
sample_shift_bit:
    ld (mmu_sacc),A
    ld A,(reg_E)
    sub A,(1)
    ld (reg_E),A
    ld A,(reg_D)
    jp nz,sample_shift
    ret
    
; Copy the Sample Register into the selected Sample Memory
; location, replacing the previous contents. Modifies A, 
; preserves F.

sample_store:
    ld A,(0x01)
    ld (mmu_sacc),A
    ld A,(0x02)
    ld (mmu_sacc),A

; Add the Sample Register to the selected Sample Memory
; location and store the sum. Modifies A, preserves F.

sample_accumulate:
    ld A,(0x08)
    ld (mmu_sacc),A
    ld A,(0x02)
    ld (mmu_sacc),A
    ret
    
; -----------------------------------------------
; Interrupt Service Routine.
; -----------------------------------------------

; The interrupt routine manages incoming command bytes
; from the crystal radio or programming fixture.

interrupt:
	push F
	push A
	push IX

; Read the status register and push it onto the stack. 

	ld A,(mmu_sr)
	push A

; Acknowledge the interrupt. This clears IRQ but we will
; keep running because FCK runs off IRQ or ISRV.

	ld A,(0x80)
	ld (mmu_dack),A

; Pop the status register and check the Command Memory Write 
; (CMWR). If not set, go on to check the reset bit.

int_cmwr:
	pop A
	push A
	and A,(0x04)
	jp z,int_cmrst

; The CMWR bit is set. Check if our buffer is full. If so, 
; set the Command Memory Full (CMF) bit. 

	ld A,(cmd_cnt)
	sub A,(16)
	jp c,int_write
	ld A,(0x01)
	ld (mmu_cmp),A
	jp int_done

; The CMWR bit is set and our buffer is not full. Read a byte
; from the commmand memory portal and store in our buffer.

int_write:
	ld A,(cmd_buff_ptr)
	add A,(cmd_cnt)
	push A
	pop IX
	ld A,(mmu_cmp)
	ld (IX),A
	ld A,(cmd_cnt)
	add A,(1)
	ld (cmd_cnt),A
	jp int_done

; Load the status register and check the CMRST bit. If 
; set, clear Command Memory Full and restore the set
; the byte counter to zero.

int_cmrst:
	pop A
	push A
	and A,(0x08)
	jp z,int_done
	ld A,(0)
	ld (mmu_cmp),A
	ld (cmd_cnt),A

; Pop the status register to restore the stack. Restore
; resgisters and return from interrupt.

int_done:
	pop A
	pop IX
	pop A
	pop F
	rti

; -----------------------------------------------
; Boot Program.
; -----------------------------------------------

; We run this program when we power up and after a
; reset. We can generate a reset from the program
; itself by writing to the BOOT control register.

boot:

; Disable interrupts while we are booting up and turn
; on the LED to make our boot flash.

	seti
	ld A,(0x04)
	ld (mmu_led),A

; Clear the command buffer pointer in anticipation of the
; first interrupt.

	ld A,(0)
	ld (cmd_cnt),A

; Calibrate all four ADCs. We set the calibration flag and
; perform a calibration acquisition from all of them. This 
; calibration will be effective only the first time it is
; performed after power-up. Subsequent attempts to calibrate
; without power cycling will, however, do no harm to the
; existing calibration.

	ld A,(0)
	ld (reg_B),A
adc_calib_loop:
	ld A,(reg_B)
	ld (mmu_saddr),A
	ld A,(0x84)
	ld (mmu_shift),A
	ld A,(0x10)
	ld (mmu_dack),A
adc_calib_wait:
	ld A,(mmu_drq)
	and A,(0x10)
	jp nz,adc_calib_wait
	ld A,(reg_B)
	add A,(1)
	ld (reg_B),A
	sub A,(4)
	jp nz,adc_calib_loop

; Configure the TMP117 for one-shot measurement. After one 
; conversion, the sensor enters shutdown.

	ld A,(0x49)
	ld (reg_H),A
	ld A,(0x01)
	ld (reg_L),A
	ld A,(0x0C)
	ld (scr_0),A
	ld A,(0x00)
	ld (scr_1),A
	ld A,(2)
	ld (reg_C),A
	ld A,(scr_0_ptr)
	push A
	pop IX
	call i2c_wr

; Acknowledge the boot request. When we do this, the processor 
; clock will stop unless there is a pending dispatch.

	ld A,(0x04)
	ld (mmu_dack),A

; Turn off the LED, enable interrupts, and jump to main program.

	ld A,(0x00)
	ld (mmu_led),A
	clri
	jp main
	
; -----------------------------------------------
; Telemetry Dispatcher
; -----------------------------------------------

; Select sample memory location zero for X1, 
; set the channel number, and start the 
; transmission.

telemetry_dispatcher:
	ld A,(0x00)
	ld (mmu_saddr),A
	ld A,(1)
	ld (mmu_xch),A
	ld A,(0x20)
	ld (mmu_dack),A

; Wait for transmission to complete.

tx_wait:
	ld A,(mmu_drq)
	and A,(0x20)
	jp nz,tx_wait

; Reset sample accumulator and write a zero to the
; sample memory location. Acknowledge the dispatch 
; request and return.

	ld A,(0x01)
	ld (mmu_sacc),A
	ld A,(0x02)
	ld (mmu_sacc),A
	ld A,(0x01)
	ld (mmu_dack),A
	ret

; -----------------------------------------------
; Command Interpreter
; -----------------------------------------------

; Load IX with a pointer to the first byte in 
; the command memory. 

command_interpreter:
	ld A,(cmd_buff_ptr)
	push A
	pop IX

; Check the high byte of the target identifier.

	ld A,(IX)
	inc IX
	sub A,(0xAA)
	jp nz,cmd_done

; Check the low byte of the target identifier.

	ld A,(IX)
	inc IX
	sub A,(0x55)
	jp nz,cmd_done

; Check for instruction 65, Set Fast Clock Mask.

	ld A,(IX)
	inc IX
	sub A,(65)
	jp nz,cmd_done

; Read the instruction parameter and set the mask.

	ld A,(IX)
	inc IX
	ld (mmu_fck),A

; Acknowledge the command processing request and
; return.

cmd_done:
	ld A,(0)
	ld (cmd_cnt),A
	ld A,(0x02)
	ld (mmu_dack),A
	ret
	
; -----------------------------------------------
; Sensor Reader
; -----------------------------------------------

; Set sample address to zero for X1, set the shift 
; count, initiate conversion.

sensor_reader:
	ld A,(0)
	ld (mmu_saddr),A
	ld A,(4)
	ld (mmu_shift),A
	ld A,(0x10)
	ld (mmu_dack),A

; Wait for conversion and storage to complete.

srd_wait:
	ld A,(mmu_drq)
	and A,(0x10)
	jp nz,srd_wait

; Acknowledge the sensor read request.

	ld A,(0x08)
	ld (mmu_dack),A
	ret
	
; -----------------------------------------------
; Main Program
; -----------------------------------------------

; The main program operates as a polling loop.

main:

; Check for a telemetry dispatch request.

check_dispatch:
	ld A,(mmu_drq)
	and A,(0x01)
	jp z,check_srd
	call telemetry_dispatcher

; Check for a sensor read request.

check_srd:
	ld A,(mmu_drq)
	and A,(0x08)
	jp z,check_cmd
	call sensor_reader

; Check for a command interpreter request.

check_cmd:
	ld A,(mmu_drq)
	and A,(0x02)
	jp z,main_done
	call command_interpreter

main_done:
	jp main


