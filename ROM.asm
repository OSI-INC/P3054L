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

; Control Register Locations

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
const mmu_srlb  0x0241
const mmu_rst   0x0242
const mmu_acfg  0x0244
const mmu_led   0x0248
const mmu_i2c00 0x0280
const mmu_i2c01 0x0281
const mmu_i2cA0 0x0282
const mmu_i2cA1 0x0283
const mmu_i2cZ0 0x0284
const mmu_i2cZ1 0x0285

; Working Registers

const reg_B     0x0300 
const reg_C     0x0301
const reg_D     0x0302
const reg_E     0x0303
const reg_H     0x0304
const reg_L     0x0305

; Scratch Variables

const scr_0     0x0306
const scr_1     0x0307

; Buffers and counters

const cmd_cnt   0x0308
const tmp_mth   0x0309
const tmp_mtl   0x030A
const cmd_buff  0x0320

; Pointers For Use With IX

const reg_B_ptr      0x00
const scr_0_ptr      0x06
const scr_1_ptr      0x07
const cmd_buff_ptr   0x10

; Bit Masks for Control Registers.

const sdrstacc_mask  0x01
const sdwrsm_mask    0x02
const sdadd_mask     0x04
const td_mask        0x01
const cmd_mask       0x02
const sr_mask        0x04
const adc_mask       0x08
const tx_mask        0x10
const irqrst_mask    0x80
const cmf_mask       0x01
const adccal_mask    0x80
const boot_mask      0x01
const tp_mask        0x02
const dc_mask        0x01
const msr_mask       0x02
const led_mask       0x01
const mck_mask       0x01
const rck_mask       0x02
const cmwr_mask      0x04
const cmrst_mask     0x08

; Command Interpreter Constants

const cmd_max_len      16

; Analog to Digital Converter Constants

const num_adcs          4

; Temperature Sensor Constants.

const tmp_addr       0x49 ; I2C address
const tmp_treg       0x00 ; Temperature register
const tmp_creg       0x01 ; Configuration register
const tmp_oneh       0x0C ; One-shot measurement, MSB
const tmp_onel       0x00 ; One-shot measurement, LSB
const tmp_fasth      0x00 ; Fast measurement, MSB
const tmp_fastl      0x00 ; Fast measurement, LSB
const tmp_mpd        0x04 ; Measurement Period, x250 ms

; Mathematical Constants

const off_16bs       0x80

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

; The four routines below are one routine with four
; entry points. Assume that they modify A, F, reg_B,
; reg_C, and reg_E. The routines assume that the 
; sample memory address has been assigned correctly.

; Receive a signed 12-bit measurement in reg_B:reg_C.
; Convert to offset binary, load into the top 12 bits 
; of the 18-bit Sample Register, and set the bottom 
; 6 bits of the Sample Register to zero.

sample_load12:
    ld A,(4)
    ld (reg_E),A
sample_align12:
    clrf
    ld A,(reg_C)
    rl A
    ld (reg_C),A
    ld A,(reg_B)
    rl A
    ld (reg_B),A
    ld A,(reg_E)
    sub A,(1)
    ld (reg_E),A
    jp nz,sample_align12

; Receive a signed 16-bit measurement in reg_B:reg_C.
; Convert to offset binary, load into the top 16 bits
; of the 18-bit sample register, and set the bottom 
; two bits to zero.

sample_load16:
    ld A,(reg_B)
    xor A,(off_16bs)
    ld (mmu_srlb),A
    ld A,(reg_C)
    ld (mmu_srlb),A
    
; Replace the selected Sample Memory location with
; the contents of the Sample Register.

sample_store:
    ld A,(sdrstacc_mask)
    ld (mmu_sacc),A
    ld A,(sdwrsm_mask)
    ld (mmu_sacc),A

; Add the Sample Register to the selected Sample
; Memory location and store the sum.

sample_accumulate:
    ld A,(sdadd_mask)
    ld (mmu_sacc),A
    ld A,(sdwrsm_mask)
    ld (mmu_sacc),A
    ret

; -----------------------------------------------
; TMP117 Read and Write Routines
; -----------------------------------------------

; Read one sixteen-bit temperature measurement from
; the temperature sensor. Leave the HI byte in reg_B
; and the LO byte in rec_C.

tmp_read:
    ld A,(tmp_addr)
    ld (reg_H),A
    ld A,(tmp_treg)
    ld (reg_L),A
    ld A,(2)
    ld (reg_C),A
    ld A,(scr_0_ptr)
    push A
    pop IX
    call i2c_rd
    ld A,(scr_0)
    ld (reg_B),A
    ld A,(scr_1)
    ld (reg_C),A
    ret
    
; Configure the TMP117 for one-shot measurement. After one 
; conversion, the sensor enters shutdown.

tmp_measure:
	ld A,(tmp_addr)
	ld (reg_H),A
	ld A,(tmp_creg)
	ld (reg_L),A
	ld A,(tmp_oneh)
	ld (scr_0),A
	ld A,(tmp_onel)
	ld (scr_1),A
	ld A,(2)
	ld (reg_C),A
	ld A,(scr_0_ptr)
	push A
	pop IX
	call i2c_wr
	ld A,(0)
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

	ld A,(irqrst_mask)
	ld (mmu_dack),A

; Pop the status register and check the Command Memory Write 
; (CMWR). If not set, go on to check the reset bit.

int_cmwr:
	pop A
	push A
	and A,(cmwr_mask)
	jp z,int_cmrst

; The CMWR bit is set. Check if our buffer is full. If so, 
; set the Command Memory Full (CMF) bit. 

	ld A,(cmd_cnt)
	sub A,(cmd_max_len)
	jp c,int_write
	ld A,(cmf_mask)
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
	and A,(cmrst_mask)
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
; itself by writing to the mmu_rst control register.

boot:

; Disable interrupts while we are booting up and turn
; on the LED to make our boot flash.

	seti
	ld A,(led_mask)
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
	ld A,(adccal_mask)
	ld (mmu_shift),A
	ld A,(adc_mask)
	ld (mmu_dack),A
adc_calib_wait:
	ld A,(mmu_drq)
	and A,(adc_mask)
	jp nz,adc_calib_wait
	ld A,(reg_B)
	add A,(1)
	ld (reg_B),A
	sub A,(num_adcs)
	jp nz,adc_calib_loop

; Configure the accelerometer and temperature sensor.

	call tmp_measure
	ld A,(tmp_mpd)
	ld (tmp_mth),A
	ld A,(0)
	ld (tmp_mtl),A

; Turn off the LED, enable interrupts, and jump to main program.

	ld A,(0x00)
	ld (mmu_led),A
	clri
	jp main
	
; -----------------------------------------------
; Telemetry Dispatcher
; -----------------------------------------------

; The tx_wait routine we use whenever we wait for a telemetry
; message transmission to complete. The routine modifies A
; and F.

tx_wait:
	ld A,(mmu_drq)
	and A,(tx_mask)
	jp nz,tx_wait
	ret

; Select sample memory location zero for X1, set the channel 
; number, and start the transmission.

telemetry_dispatcher:
	ld A,(0x00)
	ld (mmu_saddr),A
	ld A,(1)
	ld (mmu_xch),A
	ld A,(tx_mask)
	ld (mmu_dack),A
	call tx_wait
	
; Reset sample accumulator and write a zero to the
; sample memory location.

	ld A,(sdrstacc_mask)
	ld (mmu_sacc),A
	ld A,(sdwrsm_mask)
	ld (mmu_sacc),A

; Transmit temperature measurement at location five.

	ld A,(0x05)
	ld (mmu_saddr),A
	ld A,(9)
	ld (mmu_xch),A
	ld A,(tx_mask)
	ld (mmu_dack),A
	call tx_wait
		
; Acknowledge the dispatch request and return.
	ld A,(td_mask)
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
	ld A,(cmd_mask)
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
	ld A,(adc_mask)
	ld (mmu_dack),A

; Wait for ADC Reader to complete.

srd_wait:
	ld A,(mmu_drq)
	and A,(adc_mask)
	jp nz,srd_wait
	
; Read the TMP117 and load into sample memory address
; five.
	
	ld A,(tmp_mtl)
	sub A,(1)
	ld (tmp_mtl),A
	ld A,(tmp_mth)
	sbc A,(0)
	ld (tmp_mth),A
	jp nz,tmp_skip
	ld A,(tmp_mpd)
	ld (tmp_mth),A
	ld A,(0x05)
	ld (mmu_saddr),A
	call tmp_read
	call sample_load16
	call tmp_measure
tmp_skip:

; Acknowledge the sensor read request.

	ld A,(sr_mask)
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
	and A,(td_mask)
	jp z,check_srd
	call telemetry_dispatcher

; Check for a sensor read request.

check_srd:
	ld A,(mmu_drq)
	and A,(sr_mask)
	jp z,check_cmd
	call sensor_reader

; Check for a command interpreter request.

check_cmd:
	ld A,(mmu_drq)
	and A,(cmd_mask)
	jp z,main_done
	call command_interpreter

main_done:
	jp main


