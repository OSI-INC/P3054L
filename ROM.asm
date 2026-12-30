; P3054L Long-Life Intraperitoneal Transmitter Main Program.
;
; This program is written for the RMC5 (RISC Microcontroller, 
; Five-Bit Opcodes) configured with a ten-bit address. 
; Addresses 0x000 to 0x0FF provide the constants 0x00 to 0xFF. 
; A read from any location in this range returns an eight-bit 
; constant equal to the lower eight bits of the address. 
; Addresses 0x300 to 0x3FF are occupied by the process RAM. 
; In this region, we can read and write using the RMC5's index 
; register, IX, by loading IX with an offset from address 0x300.
; We use the upper 128 bytes for process data, leaving
; 960 words available for instructions. We have also worked hard
; to reduce the code size, including using tail calls whenever
; we can, so if you see a jump where you expect a return, it's
; a tail call.

; -----------------------------------------------
; Version Numbers
; -----------------------------------------------

const device_fv       2

; -----------------------------------------------
; Default Calibration Values
; -----------------------------------------------

const def_idh      0xAA
const def_idl      0x55
const def_fck      0x10
const def_rf       0x05

; -----------------------------------------------
; Control Register Locations
; -----------------------------------------------

const mmu_drq    0x0201
const mmu_sr     0x0202
const mmu_i2cin  0x0203
const mmu_dack   0x0211
const mmu_sacc   0x0212
const mmu_cmp    0x0214
const mmu_saddr  0x0218
const mmu_sx1x2  0x0221
const mmu_xch    0x0222
const mmu_rfc    0x0224
const mmu_fck    0x0228
const mmu_srlb   0x0241
const mmu_rst    0x0242
const mmu_sx3x4  0x0244
const mmu_led    0x0248
const mmu_i2c00  0x0280
const mmu_i2c01  0x0281
const mmu_i2cA0  0x0282
const mmu_i2cA1  0x0283
const mmu_i2cZ0  0x0284
const mmu_i2cZ1  0x0285

; -----------------------------------------------
; Working Registers and Scratch Variables
; -----------------------------------------------

const reg_B      0x03BA
const reg_B_ptr    0xBA
const reg_C      0x038A
const reg_D      0x03BC
const reg_E      0x03BB
const reg_H      0x038B
const reg_L      0x038C
const scr_0      0x038D
const scr_0_ptr    0x8D
const scr_1      0x038E
const scr_1_ptr    0x8E

; The calibration read fills this byte at boot with interrupts
; disabled. During operation it belongs to the interrupt handler.

const saved_sr   0x03BE ; Status register at interrupt entry

; -----------------------------------------------
; Command Interpreter Variables
; -----------------------------------------------

const cmd_max_len    32
const cmd_chsm_len    2
const cmd_cnt    0x03B6
const cmd_end    0x03B7
const cmd_opcode 0x03B8
const cmd_buff   0x0390
const cmd_buff_ptr 0x90

; -----------------------------------------------
; Miscellaneous Permanent Variables
; -----------------------------------------------

const sx3x4_copy 0x038F ; Shadow of mmu_sx3x4 control register
const rand_state 0x03B9 ; Random number register

; -----------------------------------------------
; Run-Time Counter
; -----------------------------------------------

; The volatile portion of the run-time counter occupies
; three bytes in reserved configuration RAM. The NVM record
; occupies 0x0380-0x038F, with ten significant bytes: the
; run-time counter and its complements in little-endian order,
; followed by the charge counter and its complements in
; big-endian order. The NVM read buffer is 0x03F5-0x03FE.

const rt_ptr       0x80 ; NVM write record pointer
const rt_l       0x0380 ; Run-time counter, LO
const rt_h       0x0381 ; Run-time counter, HI
const rt_nl      0x0382 ; Complement of LO
const rt_nh      0x0383 ; Complement of HI

const charge_h   0x0384 ; Charge counter, HI
const charge_m   0x0385 ; Charge counter, MID
const charge_l   0x0386 ; Charge counter, LO
const charge_nh  0x0387 ; Complement of HI
const charge_nm  0x0388 ; Complement of MID
const charge_nl  0x0389 ; Complement of LO

const rt_0       0x03C2 ; Volatile counter, LO
const rt_1       0x03C3 ; Volatile counter, MID
const rt_2       0x03C4 ; Volatile counter, HI

const rt_page_a    0x10 ; NVM page, even counter values
const rt_page_b    0x20 ; NVM page, odd counter values
const rt_rd_ptr    0xF5 ; NVM read record pointer

const rt_rd_l      0x03F5
const rt_rd_h      0x03F6
const rt_rd_nl     0x03F7
const rt_rd_nh     0x03F8
const charge_rd_h  0x03F9
const charge_rd_m  0x03FA
const charge_rd_l  0x03FB
const charge_rd_nh 0x03FC
const charge_rd_nm 0x03FD
const charge_rd_nl 0x03FE

const rt_record_len  10 ; Significant bytes in record
const rt_2_max        8 ; Save period in units of 64 s

; -----------------------------------------------
; Calibration Block
; -----------------------------------------------

; The calibration block is 16 bytes that define the
; sensor's identifier, fast clock calibration, and
; radio frequency oscillator calibration. On boot,
; we read the block from NVM and check the first
; two bytes. These must match the calibration keys
; or else we replace the calibration parameters in
; Process RAM with default values.

; The block length and keys.

const calib_len      16
const key_calh     0x12
const key_call     0x34

; The block locations and block pointer.

const calib_ptr    0xB0
const calib_keyh 0x03B0
const calib_keyl 0x03B1
const calib_idh  0x03B2
const calib_idl  0x03B3
const calib_fck  0x03B4
const calib_rf   0x03B5

; -----------------------------------------------
; Configuration Block
; -----------------------------------------------

; The configuration block is 64 bytes that define the sensor's
; telemetry protocol. These locations will either be filled by
; default values or by values read from NVM (Non-Volatile
; Memory).

; The block length and keys.

const conf_len       64
const key_confh    0x87
const key_confl    0x65

; The key locations and block pointer. 

const conf_ptr     0xC0 
const conf_keyh  0x03C0 ; Configuration Key, HI byte
const conf_keyl  0x03C1 ; Configuration Key, LO byte

; Locations 0x03C2-0x03C4 are used by the volatile run-time
; counter after configuration readout. The following bytes
; remain reserved. The configuration generator should set
; all six bytes to zero.

const conf_r05   0x03C5 
const conf_r06   0x03C6 
const conf_r07   0x03C7 

; For each sensor signal, we have a telemetry channel
; number, a period in units of MCK periods = 1/1024 s, 
; and a sampling index. The index will be counted down to 
; zero and then reset to the period. By assigning different 
; values to the index during boot, the configuration generator 
; can control the distribution of sampling and transmission
; across multiple MCK periods. An enabled index is in the range
; 1 through the period. A disabled period and index are both zero.

const x1_xch     0x03C8 ; X1 Transmit Channel Number
const x1_xpd     0x03C9 ; X1 Transmit Period
const x1_idx     0x03CA ; X1 Transmit Index
const x2_xch     0x03CB ; X2 Transmit Channel Number
const x2_xpd     0x03CC ; X2 Transmit Period
const x2_idx     0x03CD ; X2 Transmit Index
const x3_xch     0x03CE ; X3 Transmit Channel Number
const x3_xpd     0x03CF ; X3 Transmit Period
const x3_idx     0x03D0 ; X3 Transmit Index
const x4_xch     0x03D1 ; X4 Transmit Channel Number
const x4_xpd     0x03D2 ; X4 Transmit Period
const x4_idx     0x03D3 ; X4 Transmit Index
const xacc_xch   0x03D4 ; X Acc Channel
const xacc_xpd   0x03D5 ; X Acc Transmit Period
const xacc_idx   0x03D6 ; X Acc Transmit Index
const xacc_idx_ptr 0xD6 ; X Acc Transmit Index Pointer
const yacc_xch   0x03D7 ; Y Acc Channel
const yacc_xpd   0x03D8 ; Y Acc Transmit Period
const yacc_idx   0x03D9 ; Y Acc Transmit Index
const zacc_xch   0x03DA ; Z Acc Channel
const zacc_xpd   0x03DB ; Z Acc Transmit Period
const zacc_idx   0x03DC ; Z Acc Transmit Index
const temp_xch   0x03DD ; Temperature Transmit Channel 
const temp_xpd   0x03DE ; Temperature Transmit Period
const temp_idx   0x03DF ; Temperature Transmit Index
const temp_idx_ptr 0xDF ; Temperature Transmit Index Pointer
const p_xch      0x03E0 ; Pressure Transmit Channel 
const p_xpd      0x03E1 ; Pressure Transmit Period
const p_idx      0x03E2 ; Pressure Transmit Index

; Configuration of X1-X4 input sampling. The configuration
; generator packs the ADC shift values and coupling selection
; into two bytes that we copy directly into firmware registers.
; A shift value of seven disables acquisition. In register
; SX1X2 we have bits 0-2 specifying the X1 pre-storage left-shift
; and bits 3-5 specifying the X2 pre-storage left-shift. In 
; SX3X4 we use bits 0-2 for the X3 left-shift and bits 3-5 
; for the X4 left-shift. We use SX3X4 bit 6 to select DC
; coupling for X1-X3. This is the "DC" bit. We use SX3X4 bit
; 7 to enable impedance measurement, which we also call 
; "Zon". The Zon bit must be zero in the configuration block.
; We provide default values for these packed registers that
; the configuration read routine will fall back on if the
; configuration block in NVM is invalid.

const sx1x2_conf 0x03E3 ; Packed SX1X2 control register
const sx1x2_def    0x12 ; Default value of SX1X2
const sx3x4_conf 0x03E4 ; Packed SX3X4 control register
const sx3x4_def    0x52 ; Default value of SX3X4

; We use the next two configuration bytes for a current
; consumption value provided by the configuration block
; in units of microamp.

const current_h  0x03E5 ; Current HI
const current_l  0x03E6 ; Current LO
const current_def   150 ; Default current, microamp
const conf_r39   0x03E7 ; Reserved

; Scheduled Impedance Measurement

const z_mask     0x03E8 ; Scheduled Measurement Period Mask
const z_disable    0x80 ; Disable Scheduled Measurement
const z_state    0x03E9 ; Scheduled Measurement State
const z_duration     16 ; Measurement Duration, x250 ms

; Configuration of the Temperature Sensor. The measurement
; period is in multiples of 250 ms. We have a two-byte timer
; that is incremented by the Sensor Reader, nominally 1024
; times per second. When its HI byte equals the measurement
; period, we clear the timer, read the sensor, and initiate
; another conversion.

const temp_mpd   0x03EA ; Measurement Period, x250 ms
const temp_mth   0x03EB ; Measurement Timer, HI
const temp_mtl   0x03EC ; Measurement Timer, LO

; Configuration of the Accelerometer. The three coordinates
; have independent transmit channels, periods, and indices
; in the telemetry signal table. We configure the BMA400
; sensor with three bytes specifying its power mode,
; dynamic range, oversampling, and output data filter.

const acc_state  0x03ED ; CONFIG0, Power Mode.
const acc_range  0x03EE ; CONFIG1, Dynamic Range.
const acc_rate   0x03EF ; CONFIG2, Filters and Rates.

; Configuration of the Pressure Sensor.

const p_ctrl1    0x03F0 ; CTRL_REG1
const p_ctrl1_ptr  0xF0 ; CTRL_REG1 Pointer
const p_ctrl2    0x03F1 ; CTRL_REG2
const p_ctrl2_ptr  0xF1 ; CTRL_REG2 Pointer
const p_buff_ptr   0xF2 ; Pressure Buffer Pointer
const p_buff_xl  0x03F2 ; Pressure Buffer XL
const p_buff_l   0x03F3 ; Pressure Buffer L
const p_buff_h   0x03F4 ; Pressure Buffer H

; -----------------------------------------------
; Auxiliary Message Types
; -----------------------------------------------

const at_id           1 ; Identification
const at_ack          2 ; Acknowledgement
const at_batt         3 ; Battery Level
const at_conf         4 ; Confirmation with Identity
const at_ver          5 ; Version Number
const at_runtime_h    6 ; Accumulated Run Time, HI
const at_runtime_l    7 ; Accumulated Run Time, LO
const at_charge_h     8 ; Accumulated Charge, HI
const at_charge_m     9 ; Accumulated Charge, MID

; -----------------------------------------------
; Telemetry Command Operation Codes
; -----------------------------------------------

; A complete list of defined operation codes and indicate which 
; we support in this program.

const op_stop         0 ; Stop Stimulus, Unsupported
const op_start        1 ; Start Stimulus, Unsupported
const op_xon          2 ; Transmit On, Specify Channel, Unsupported
const op_xoff         3 ; Transmit Off, Cancels Xon, Unsupported
const op_batt         4 ; Request Battery Voltage, Unsupported
const op_id           5 ; Request Identifier, Supported
const op_pgld         6 ; Program Load, Unsupported
const op_pgon         7 ; Program On, Unsupported
const op_pgoff        8 ; Program Off, Unsupported
const op_pgrst        9 ; Program Reset, Unsupported
const op_shdn        10 ; Shutdown Device, Unsupported
const op_ver         11 ; Request Version, supported
const op_ton         12 ; Telemetry Protocol On, Unsupported
const op_toff        13 ; Telemetry Protocol Off, Unsupported
const op_zon         14 ; Impedance Measurement On, Supported
const op_zoff        15 ; Impedance Measurement Off, Supported
const op_nvmwr       16 ; Non-Volatile Memory Write, Supported
const op_flash       17 ; Lamp Flash, Supported
const op_reset       18 ; Reset, Supported
const op_runtime     19 ; Request Operating Time, Supported

; -----------------------------------------------
; Non-Volatile Memory Constants
; -----------------------------------------------

; The M24C16 EEPROM provides 2K x 8 of NVM with an I2C interface. 
; We can read 1-2048 bytes in one read cycle. We can write 16 bytes 
; in one write cycle. The device address consists only of four bits, 
; the lower three bits of the seven-bit I2C address are used to 
; select one of eight 256-byte blocks within the EEPROM. 

const nvm_addr     0x50 ; Device address.
const nvm_amask    0x07 ; Mask for bottom three bits.
const nvm_delay_ms    6 ; Write complete delay milliseconds
const nvm_page_len   16 ; The page length in bytes.

; -----------------------------------------------
; Temperature Sensor Constants
; -----------------------------------------------

; The TMP117 provides sixteen-bit read and write registers 
; to the I2C bus.

const tmp_addr     0x49 ; I2C address
const tmp_treg     0x00 ; Temperature register
const tmp_creg     0x01 ; Configuration register
const tmp_oneh     0x0C ; One-shot measurement, MSB
const tmp_onel     0x00 ; One-shot measurement, LSB

; -----------------------------------------------
; Accelerometer Constants
; -----------------------------------------------

; The BMA400 requires that we configure its operating mode and 
; dynamic range. We give the internal addresses of registers. 
; When the address is always for a two-byte read, we say so.

const bma_addr     0x14 ; I2C address
const bma_id       0x00 ; Identifier register
const bma_status   0x03 ; INTERNAL_STATUS register
const bma_x        0x04 ; ACC_X register, two bytes, little-endian
const bma_y        0x06 ; ACC_Y register, two bytes, little-endian
const bma_z        0x08 ; ACC_Z register, two bytes, little-endian
const bma_time0    0x0A ; SENSOR_TIME_0 register
const bma_time1    0x0B ; SENSOR_TIME_1 register
const bma_time2    0x0C ; SENSOR_TIME_2 register
const bma_temp     0x11 ; TEMPERATURE register
const bma_aconf0   0x19 ; ACC_CONFIG0 register
const bma_aconf1   0x1A ; ACC_CONFIG1 register
const bma_aconf2   0x1B ; ACC_CONFIG2 register
const bma_cmd      0x7E ; CMD register
const bma_reset    0xB6 ; For CMD, soft reset, starts reconfiguration
const bma_sdly       10 ; Startup delay in milliseconds
const bma_sleep    0x00 ; Sleep mode, for CONFIG0
const bma_lpm      0x01 ; Low-Power mode, for CONFIG0
const bma_lpm3     0x61 ; Low-power mode, OSR 3, for CONFIG0
const bma_nm       0x02 ; Normal mode, for CONFIG0
const bma_pm_mask  0x03 ; Power mode bits in CONFIG0
const bma_r2g      0x06 ; Range +-2g, for CONFIG1
const bma_r16g     0xC6 ; Range +-16g, for CONFIG1
const bma_f1       0x00 ; Filter one, for CONFIG2

; -----------------------------------------------
; Pressure Sensor Constants
; -----------------------------------------------

const lps_addr     0x5C ; I2C address, SA0 low
const lps_creg1    0x10 ; CTRL_REG1
const lps_creg2    0x11 ; CTRL_REG2
const lps_creg3    0x12 ; CTRL_REG3
const lps_outxl    0x28 ; Pressure output, lowest byte
const lps_outl     0x29 ; Pressure output, middle byte
const lps_outh     0x2A ; Pressure output, highest byte
const lps_sleep    0x00 ; Power-down, for CTRL_REG1
const lps_1shot    0x00 ; Configure sensor for one-shot.
const lps_req      0x49 ; Request a new measurement.

; -----------------------------------------------
; Sample Memory Locations
; -----------------------------------------------

; The Sample Memory provides sixteen locations into which we can
; store or accumulate samples, and out of which we can transmit
; the top sixteen bits of the eighteen-bit sample value as the
; sample value of a telemetry message.

const sm_x1        0x00 ; X1 Sample Memory Location
const sm_x2        0x01 ; X2 Sample Memory Location
const sm_x3        0x02 ; X3 Sample Memory Location
const sm_x4        0x03 ; X4 Sample Memory Location
const sm_accx      0x04 ; Accelerometer X-Coordinate
const sm_accy      0x05 ; Accelerometer Y-Coordinate
const sm_accz      0x06 ; Accelerometer Z-Coordinate
const sm_temp      0x07 ; Temperature
const sm_p         0x08 ; Pressure
const sm_payload   0x0E ; Announcement Payload Message
const sm_identity  0x0F ; Announcement Identity Message
const sm_end       0x09 ; First empty sample location

; -----------------------------------------------
; Bit Masks and Bit Clears for Control Registers.
; -----------------------------------------------

const sdrstacc_mask  0x01
const sdwrsm_mask    0x02
const sdadd_mask     0x04
const td_mask        0x01
const cmd_mask       0x02
const sr_mask        0x04
const tx_mask        0x10
const irqrst_mask    0x80
const cmf_mask       0x01
const boot_mask      0x01
const booting_mask   0x02
const tp_mask        0x80
const msr_mask       0x80
const msr_clr        0x7F
const led_mask       0x01
const mck_mask       0x01
const rck_mask       0x02
const cmwr_mask      0x04
const cmrst_mask     0x08

; -----------------------------------------------
; Miscellaneous Constants                        
; -----------------------------------------------

const off_16bs       0x80 ; Convert to offset binary
const flash_ms         20 ; Lamp flash in milliseconds
const align12_shifts    4 ; Left shifts to align 12-bit sample in 16-bit word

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
; Telemetry Tick Delay Routine
; -----------------------------------------------

; Delay for A cycles of the Reference Clock (RCK),
; which we call the telemetry "tick" period. A value
; of zero gives a delay of 256 cycles. Modifies A, F, 
; and reg_B. Preserves IX.

delay_rck:
	ld (reg_B),A
delay_rck_lo:
	ld A,(mmu_sr)
	and A,(rck_mask)
	jp nz,delay_rck_lo
delay_rck_hi:
	ld A,(mmu_sr)
	and A,(rck_mask)
	jp z,delay_rck_hi
	ld A,(reg_B)
	sub A,(1)
	ld (reg_B),A
	jp nz,delay_rck_lo
	ret
	
; -----------------------------------------------
; Millisecond Delay Routine
; -----------------------------------------------

; Delay for at least A periods of the 1024-Hz Millisecond
; Clock. We synchronize to a falling edge before counting
; complete periods. Modifies A, F, and reg_B. A zero delay
; returns immediately.

delay_ms:
	sub A,(0)
	jp z,delay_ms_done
	ld (reg_B),A

; Synchronize to a falling edge of MCK.

delay_ms_sync:
	ld A,(mmu_sr)
	and A,(mck_mask)
	jp z,delay_ms_sync

delay_ms_fall:
	ld A,(mmu_sr)
	and A,(mck_mask)
	jp nz,delay_ms_fall

; Count complete periods of MCK.

delay_ms_lo:
	ld A,(mmu_sr)
	and A,(mck_mask)
	jp z,delay_ms_lo

delay_ms_hi:
	ld A,(mmu_sr)
	and A,(mck_mask)
	jp nz,delay_ms_hi

	ld A,(reg_B)
	sub A,(1)
	ld (reg_B),A
	jp nz,delay_ms_lo

delay_ms_done:
	ret
	
; -----------------------------------------------
; Pseudo-Random Number Generator
; -----------------------------------------------	

; Advance the eight-bit Galois linear feedback shift
; register with feedback mask 0xB8. Return the new
; pseudo-random number in A. The sequence repeats
; after 255 iterations. The initial state must be
; non-zero. Modifies A and F.

random_byte:
	ld A,(rand_state)
	clrf
	rr A
	jp nc,random_save
	xor A,(0xB8)
random_save:
	ld (rand_state),A
	ret
	
; -----------------------------------------------
; Impedance Measurement Routines
; -----------------------------------------------

; Announce Zon immediately before enabling impedance
; measurement. Preserve the existing AC or DC coupling
; and ADC shift values.

impedance_on:
	ld A,(op_zon)
	ld (reg_C),A
	ld A,(at_ack)
	call annc_transmit
	ld A,(sx3x4_copy)
	or A,(msr_mask)
	ld (sx3x4_copy),A
	ld (mmu_sx3x4),A
	ret

; Announce Zoff immediately before disabling impedance
; measurement. Preserve the existing AC or DC coupling
; and ADC shift values.

impedance_off:
	ld A,(op_zoff)
	ld (reg_C),A
	ld A,(at_ack)
	call annc_transmit
	ld A,(sx3x4_copy)
	and A,(msr_clr)
	ld (sx3x4_copy),A
	ld (mmu_sx3x4),A
	ret
	
; -----------------------------------------------
; Non-Volatile Memory Write Routine
; -----------------------------------------------

; Write A sixteen-byte pages to NVM, starting at
; address H:L. IX points to the data in Process RAM.
; We force the NVM address onto a page boundary.
; On return, IX points to the byte following the
; last byte written.
;
; Modifies A, F, B, C, D, H, L, and IX.

nvm_wr16:
	sub A,(0)
	jp z,nvm_wr16_done
	ld (reg_D),A

; Set the number of bytes per I2C transaction.

	ld A,(16)
	ld (reg_C),A

; Convert the upper address byte into the I2C
; device address.

	ld A,(reg_H)
	and A,(nvm_amask)
	or A,(nvm_addr)
	ld (reg_H),A

; Force the lower address onto a page boundary.

	ld A,(reg_L)
	and A,(0xF0)
	ld (reg_L),A

; Write one page and wait for the EEPROM to finish.

nvm_wr16_loop:
	call i2c_wr
	ld A,(nvm_delay_ms)
	call delay_ms

; Advance the NVM address by one page length.

	ld A,(reg_L)
	add A,(nvm_page_len)
	ld (reg_L),A
	ld A,(reg_H)
	adc A,(0)
	and A,(nvm_amask)
	or A,(nvm_addr)
	ld (reg_H),A

; Decrement the page counter and repeat if not zero.

	ld A,(reg_D)
	sub A,(1)
	ld (reg_D),A
	jp nz,nvm_wr16_loop

nvm_wr16_done:
	ret
	
; -----------------------------------------------
; Sample Register Write Routines
; -----------------------------------------------

; The five routines below are one routine with five
; entry points. The routines modify A, F, reg_B,
; reg_C, and reg_E. The routines assume that the
; sample memory address has been assigned correctly.

; Receive a signed 12-bit measurement in reg_B:reg_C.
; Convert to offset binary, load into the top 12 bits 
; of the 18-bit Sample Register, and set the bottom 
; 6 bits of the Sample Register to zero.

sample_load12:
    ld A,(align12_shifts)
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
; First, convert to offset binary.

sample_load16:
	ld A,(reg_B)
	xor A,(off_16bs)
	ld (reg_B),A

; Receive an unsigned 16-bit measurement in reg_B:reg_c.
; Load into the top 16 bits of the 18-bit sample register, 
; and set the bottom two bits to zero.

sample_load16_raw:
	ld A,(reg_B)
	ld (mmu_srlb),A
	ld A,(reg_C)
	ld (mmu_srlb),A    
    
; Replace the selected Sample Memory location with
; the contents of the Sample Register. First clear
; the memory location, then fall through into the
; sample accumulation routine.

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
; TMP117 Configuration, Read, and Write Routines
; -----------------------------------------------

; Read one sixteen-bit temperature measurement from
; the temperature sensor. Leave the HI byte in reg_B
; and the LO byte in reg_C.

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
; conversion, the sensor enters shutdown. We call the 
; i2c_wr at the end of this routine, but we do so with 
; a tail call, which is just a jump to the new routine.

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
	jp i2c_wr
	
; -----------------------------------------------
; BMA400 Configuration Routine
; -----------------------------------------------

; Configure the BMA400 accelerometer using the
; values in the configuration block. Perform a
; soft reset before applying the configuration.
; Modifies A, F, B, C, H, L, IX, and scr_0.

bma_config:
	ld A,(bma_addr)
	ld (reg_H),A
	ld A,(1)
	ld (reg_C),A

; Perform a soft reset.

	ld A,(bma_cmd)
	ld (reg_L),A
	ld A,(bma_reset)
	call bma_wr_delay

; Configure dynamic range and oversampling.

	ld A,(bma_aconf1)
	ld (reg_L),A
	ld A,(acc_range)
	call bma_wr_delay

; Configure the output data filter.

	ld A,(bma_aconf2)
	ld (reg_L),A
	ld A,(acc_rate)
	call bma_wr_delay

; Configure the power mode.

	ld A,(bma_aconf0)
	ld (reg_L),A
	ld A,(acc_state)
	jp bma_wr

; Write one byte and wait for completion.

bma_wr_delay:
	call bma_wr
	ld A,(bma_sdly)
	jp delay_ms

; Write A to the BMA400 register specified by L.
; Assumes H contains the device address and C
; contains one.

bma_wr:
	ld (scr_0),A
	ld A,(scr_0_ptr)
	push A
	pop IX
	jp i2c_wr
	
; -----------------------------------------------
; Pressure Sensor Configuration Routine
; -----------------------------------------------

; Configure the LPS28DFW pressure sensor by writing
; two consecutive bytes from the configuration block.
; Modifies A, F, C, H, L, and IX.

lps_config:
    ld A,(lps_addr)
    ld (reg_H),A
    ld A,(lps_creg1)
    ld (reg_L),A
    ld A,(2)
    ld (reg_C),A
    ld A,(p_ctrl1_ptr)
    push A
    pop IX
    jp i2c_wr
    
; -----------------------------------------------
; Run-Time Counter Routines
; -----------------------------------------------

; The run-time counter increments in RAM but is 
; saved in NVM. Upon boot, we read the counter from
; NVM. During operation, we save the counter 
; regularly to NVM using ping-pong buffering to protect 
; the NVM copy of the counter from being corrupted by 
; a power failure during a write to NVM. When reading 
; The counter, we always have two values to choose from
; and one of them is should remain valid following
; an interrupted write. The sixteen-bit counter we 
; increment every 512 s, and we store it every time we 
; increment it.

; Announce both bytes of the sixteen-bit non-volatile
; run-time counter and the top two bytes of the
; twenty-four bit non-volatile charge-consumption
; counter.

runtime_announce:
	ld A,(rt_h)
	ld (reg_C),A
	ld A,(at_runtime_h)
	call annc_transmit
	ld A,(rt_l)
	ld (reg_C),A
	ld A,(at_runtime_l)
	call annc_transmit
    ld A,(charge_h)
    ld (reg_C),A
    ld A,(at_charge_h)
    call annc_transmit
    ld A,(charge_m)
    ld (reg_C),A
    ld A,(at_charge_m)
    jp annc_transmit
    		
; Calculate the complements of the two run-time
; counter bytes and the three charge counter 
; bytes. Write the sixteen-byte record to
; one of two alternating NVM pages, according to
; the least significant bit of the counter. We 
; negate the low byte of the run-time counter last
; so that it is in A to perform the NVM page 
; selection.

runtime_save:
    ld A,(charge_h)
    xor A,(0xFF)
    ld (charge_nh),A
    ld A,(charge_m)
    xor A,(0xFF)
    ld (charge_nm),A
    ld A,(charge_l)
    xor A,(0xFF)
    ld (charge_nl),A
	ld A,(rt_h)
	xor A,(0xFF)
	ld (rt_nh),A
	ld A,(rt_l)
	xor A,(0xFF)
	ld (rt_nl),A
    
; Select the NVM page using the complemented parity.

	and A,(1)
	ld A,(rt_page_b)
	jp z,rt_save_page
	ld A,(rt_page_a)
rt_save_page:
	ld (reg_L),A
	ld A,(0)
	ld (reg_H),A
	
; Write one sixteen-byte page from Process RAM. We
; use a tail call to go to the write routine.

	ld A,(rt_ptr)
	push A
	pop IX
	ld A,(1)
	jp nvm_wr16

; Initialize the run-time and charge-consumption 
; counters to zero. Read both NVM records, retaining 
; the larger valid counter. We do not accommodate 
; rollover of the sixteen-bit run-time counter, 
; which occurs after approximately 388 days, nor
; the rollover of the twenty-four bit charge-consumption
; counter.

runtime_read:
    ld A,(0)
    ld (rt_l),A
    ld (rt_h),A
    ld (charge_h),A
    ld (charge_m),A
    ld (charge_l),A
    ld A,(rt_page_a)
    call runtime_read_page
    ld A,(rt_page_b)
    
; Fall through into runtime_read_page for the second
; read. Its return takes us directly back to the
; caller of runtime_read. The page read routine reads
; and validates one run-time record. It receives the
; NVM page address in A.

runtime_read_page:
	ld (reg_L),A
	ld A,(nvm_addr)
	ld (reg_H),A
	ld A,(rt_record_len)
	ld (reg_C),A
	ld A,(rt_rd_ptr)
	push A
	pop IX
	call i2c_rd

; Check both complementary bytes of the run-time
; counter and all three complementary bytes of the 
; charge counter.

	ld A,(rt_rd_l)
	xor A,(rt_rd_nl)
	sub A,(0xFF)
	jp nz,runtime_read_done
	ld A,(rt_rd_h)
	xor A,(rt_rd_nh)
	sub A,(0xFF)
    jp nz,runtime_read_done
    ld A,(charge_rd_h)
    xor A,(charge_rd_nh)
    sub A,(0xFF)
    jp nz,runtime_read_done
    ld A,(charge_rd_m)
    xor A,(charge_rd_nm)
    sub A,(0xFF)
    jp nz,runtime_read_done
    ld A,(charge_rd_l)
    xor A,(charge_rd_nl)
    sub A,(0xFF)
    jp nz,runtime_read_done

; Compare the candidate counter with the existing
; counter using sixteen-bit subtraction.

	ld A,(rt_rd_l)
	sub A,(rt_l)
	ld A,(rt_rd_h)
	sbc A,(rt_h)
	jp c,runtime_read_done

; Adopt the candidate run-time counter and
; charge counter.

	ld A,(rt_rd_l)
	ld (rt_l),A
	ld A,(rt_rd_h)
	ld (rt_h),A
    ld A,(charge_rd_h)
    ld (charge_h),A
    ld A,(charge_rd_m)
    ld (charge_m),A
    ld A,(charge_rd_l)
    ld (charge_l),A
    
runtime_read_done:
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

; Save the status register before acknowledging IRQ.

	ld A,(mmu_sr)
	ld (saved_sr),A

; Acknowledge the interrupt. This clears IRQ but we will
; keep running because FCK runs off IRQ or ISRV.

	ld A,(irqrst_mask)
	ld (mmu_dack),A

; Read the saved status and check the Command Memory Write
; (CMWR). If not set, go on to check the reset bit.

int_cmwr:
	ld A,(saved_sr)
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
; from the command memory portal and store in our buffer.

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

; Read the saved status and check the CMRST bit. If
; set, clear Command Memory Full and reset the byte counter 
; to zero.

int_cmrst:
	ld A,(saved_sr)
	and A,(cmrst_mask)
	jp z,int_done
	ld A,(0)
	ld (mmu_cmp),A
	ld (cmd_cnt),A

; Restore registers and return from interrupt.

int_done:
	pop IX
	pop A
	pop F
	rti

; -----------------------------------------------
; Calibration Reader
; -----------------------------------------------

; Read sixteen bytes from NVM address zero into
; the calibration block in Process RAM.

calibration_reader:
    ld A,(nvm_addr)
    ld (reg_H),A
    ld A,(0)
    ld (reg_L),A
    ld A,(calib_len)
    ld (reg_C),A
    ld A,(calib_ptr)
    push A
    pop IX
    call i2c_rd

; Check the two bytes of the calibration key.

    ld A,(calib_keyh)
    sub A,(key_calh)
    jp nz,calib_default
    ld A,(calib_keyl)
    sub A,(key_call)
    jp nz,calib_default

; Check the device identifier. Its bottom nibble
; must be neither zero nor fifteen.

calib_check_id:
    ld A,(calib_idl)
    and A,(0x0F)
    jp z,calib_default_id
    sub A,(0x0F)
    jp nz,calib_check_fck

calib_default_id:
    ld A,(def_idh)
    ld (calib_idh),A
    ld A,(def_idl)
    ld (calib_idl),A

; Check the fast clock mask. It must be nonzero
; and contain exactly one set bit. For a nonzero
; integer X, this is true if X AND (X-1) is zero.

calib_check_fck:
    ld A,(calib_fck)
    sub A,(1)
    jp c,calib_default_fck
    and A,(calib_fck)
    jp z,calib_check_rf

calib_default_fck:
    ld A,(def_fck)
    ld (calib_fck),A

; Check the radio frequency calibration. It must
; fit in the five-bit radio frequency register.

calib_check_rf:
    ld A,(calib_rf)
    and A,(0xE0)
    jp z,calib_done
    ld A,(def_rf)
    ld (calib_rf),A
    jp calib_done

; Invalid calibration key. Replace all four
; calibration parameters with default values.

calib_default:
    ld A,(def_idh)
    ld (calib_idh),A
    ld A,(def_idl)
    ld (calib_idl),A
    ld A,(def_fck)
    ld (calib_fck),A
    ld A,(def_rf)
    ld (calib_rf),A

; Return to boot program, where we will apply the
; calibration values read into memory.

calib_done:
    ret
    
; -----------------------------------------------
; Configuration Reader
; -----------------------------------------------

; Read the configuration block from NVM into
; Process RAM. If the configuration key is
; invalid, establish the default configuration.
;
; Modifies A, F, C, H, L, IX, and configuration RAM.

configuration_reader:
	ld A,(0x51)
	ld (reg_H),A
	ld A,(0)
	ld (reg_L),A
	ld A,(conf_len)
	ld (reg_C),A
	ld A,(conf_ptr)
	push A
	pop IX
	call i2c_rd

; Check the two bytes of the configuration key.

	ld A,(conf_keyh)
	sub A,(key_confh)
	jp nz,conf_default
	ld A,(conf_keyl)
	sub A,(key_confl)
	jp z,conf_done

; Invalid configuration key. Establish default values in
; Process RAM. X1-X4 transmit at 256 SPS with successive
; phases. The accelerometer and temperature signals transmit
; at 32 SPS. Pressure acquisition and transmission are disabled.
; Spread the transmission phases and align temperature
; transmission with its first scheduled read at tick 2048.

conf_default:
	ld A,(0)
	ld (p_xpd),A       ; disable pressure readout
	ld (p_idx),A       ; and transmission
    ld (p_ctrl1),A     ; put pressure sensor in
	ld (p_ctrl2),A     ; power-down mode
    ld (temp_mth),A    ; zero measurement timer HI
	ld (temp_mtl),A    ; zero measurement timer LO
	ld (z_state),A     ; no startup impedance check
    ld (current_h),A   ; top byte of current is zero	

	ld A,(1)
	ld (x1_xch),A      ; X1 on channel 1
	ld (x1_idx),A      ; transmit on first dispatch

	ld A,(2)
	ld (x2_xch),A      ; X2 on channel 2
	ld (x2_idx),A      ; transmit on second dispatch

	ld A,(3)
	ld (x3_xch),A      ; X3 on channel 3
	ld (x3_idx),A      ; transmit on third dispatch

	ld A,(4)
	ld (x4_xch),A      ; X4 on channel 4
	ld (x4_idx),A      ; transmit on fourth dispatch
	ld (x1_xpd),A      ; ADC transmit periods in MCK cycles
	ld (x2_xpd),A      ; apply to x1-x4
	ld (x3_xpd),A
	ld (x4_xpd),A

	ld A,(5)
	ld (xacc_xch),A    ; X acceleration on channel 5
	ld (xacc_idx),A    ; transmit on fifth dispatch
	ld A,(6)
	ld (yacc_xch),A    ; Y acceleration on channel 6
	ld A,(14)
	ld (yacc_idx),A    ; transmit on fourteenth dispatch
	ld A,(7)
	ld (zacc_xch),A    ; Z acceleration on channel 7
	ld A,(23)
	ld (zacc_idx),A    ; transmit on twenty-third dispatch

	ld A,(8)
	ld (temp_xch),A    ; temperature on channel 8
	ld (temp_mpd),A    ; temperature measurement period 8 * 250 ms

	ld A,(32)
	ld (xacc_xpd),A    ; I2C sensor transmit periods in MCK cycles
	ld (yacc_xpd),A 
	ld (zacc_xpd),A
	ld (temp_xpd),A
	ld (temp_idx),A    ; transmit on thirty-second dispatch

	ld A,(bma_f1)
	ld (acc_rate),A    ; set filter to filter one
	ld A,(bma_r2g)
	ld (acc_range),A   ; set accelerometer range to +-2g
	ld A,(bma_lpm3)
	ld (acc_state),A   ; set mode to low-power and OSR=3

	ld A,(z_disable)
	ld (z_mask),A      ; disable impedance scheduling

    ld A,(sx1x2_def)   ; set up the default shift
    ld (sx1x2_conf),A  ; and coupling for the
    ld A,(sx3x4_def)   ; analog inputs.
    ld (sx3x4_conf),A 

    ld A,(current_def) ; assign default current
    ld (current_l),A   ; value.
        
conf_done:
	ret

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

; Load calibration block and apply the loaded values 
; to firmware registers as needed.

    call calibration_reader
    ld A,(calib_rf)
    ld (mmu_rfc),A
    ld A,(calib_fck)
    ld (mmu_fck),A

; Load the configuration block and apply the loaded values
; to firmware registers and the TMP117, BMA400, and LPS28DFW
; sensors as needed.

	call configuration_reader
	
; Apply the packed ADC configuration bytes directly to
; the firmware control registers. Retain a copy of SX3X4
; for use by the impedance measurement routines.

    ld A,(sx1x2_conf)
    ld (mmu_sx1x2),A
    ld A,(sx3x4_conf)
    ld (sx3x4_copy),A
    ld (mmu_sx3x4),A
    		
; Configure the TMP117 for one-shot operation even
; when temperature transmission is disabled. After
; the first conversion, the TMP117 enters shutdown.

    call tmp_measure
    call bma_config
    call lps_config

; Initialize the random number generator with the bottom
; byte of the sensor identifier.

	ld A,(calib_idl)
	ld (rand_state),A
		
; Initialize the volatile run-time counters, recover the 
; non-volatile run-time and charge consumption counters 
; from NVM, and announce the accumulated operating time.

	ld A,(0)
	ld (rt_0),A
	ld (rt_1),A
	ld (rt_2),A
	call runtime_read
	call runtime_announce
   
; Turn off the LED, enable interrupts, release the boot
; clock enable, and jump to main program.

	ld A,(0)
	ld (cmd_cnt),A
	ld (mmu_led),A
	clri
	ld A,(tp_mask)
	ld (mmu_rst),A
	jp main
    	
; -----------------------------------------------
; Telemetry Dispatcher
; -----------------------------------------------

; Visit the nine indices in sample memory order. Subtracting one
; from a zero index sets carry, so skip the store. For an enabled
; signal, store the decremented index and transmit when it is zero.

telemetry_dispatcher:
td_x1:
	ld A,(x1_idx)
	sub A,(1)
	jp c,td_x2
	ld (x1_idx),A
	jp nz,td_x2
	ld A,(x1_xpd)
	ld (x1_idx),A
	ld A,(sm_x1)
	ld (mmu_saddr),A
	ld A,(x1_xch)
	call td_adc

td_x2:
	ld A,(x2_idx)
	sub A,(1)
	jp c,td_x3
	ld (x2_idx),A
	jp nz,td_x3
	ld A,(x2_xpd)
	ld (x2_idx),A
	ld A,(sm_x2)
	ld (mmu_saddr),A
	ld A,(x2_xch)
	call td_adc

td_x3:
	ld A,(x3_idx)
	sub A,(1)
	jp c,td_x4
	ld (x3_idx),A
	jp nz,td_x4
	ld A,(x3_xpd)
	ld (x3_idx),A
	ld A,(sm_x3)
	ld (mmu_saddr),A
	ld A,(x3_xch)
	call td_adc

td_x4:
	ld A,(x4_idx)
	sub A,(1)
	jp c,td_xacc
	ld (x4_idx),A
	jp nz,td_xacc
	ld A,(x4_xpd)
	ld (x4_idx),A
	ld A,(sm_x4)
	ld (mmu_saddr),A
	ld A,(x4_xch)
	call td_adc

; Dispatch the digital sensor signals using a common loop.
; When the accelerometer is asleep, start with temperature.
; Otherwise, start with the X acceleration coordinate.
; IX points to the transmit index and reg_B contains the
; corresponding Sample Memory address.

td_xacc:
    ld A,(acc_state)
    and A,(bma_pm_mask)
    jp z,td_digital_sleep

    ld A,(sm_accx)
    ld (reg_B),A
    ld A,(xacc_idx_ptr)
    jp td_digital_start

td_digital_sleep:
    ld A,(sm_temp)
    ld (reg_B),A
    ld A,(temp_idx_ptr)

td_digital_start:
    push A
    pop IX

; Decrement the index unless it is zero. Transmit when
; the decremented index is zero, reloading the period.

td_digital_loop:
    ld A,(IX)
    sub A,(1)
    jp c,td_digital_next
    ld (IX),A
    jp nz,td_digital_next

    dec IX
    ld A,(IX)
    inc IX
    ld (IX),A

    ld A,(reg_B)
    ld (mmu_saddr),A

    dec IX
    dec IX
    ld A,(IX)
    call td_transmit
    inc IX
    inc IX

; Advance to the next configuration record and Sample
; Memory address. Terminate after the pressure sensor.

td_digital_next:
    inc IX
    inc IX
    inc IX

    ld A,(reg_B)
    add A,(1)
    ld (reg_B),A
    sub A,(sm_end)
    jp nz,td_digital_loop
    
; Done with dispatch.

td_done:
    ld A,(td_mask)
    ld (mmu_dack),A
    ret

; Transmit the selected sample on channel A. Hardware suspends
; the processor clock until transmission completes. Only an ADC
; transmission clears the selected accumulator.

td_adc:
	call td_transmit
	ld A,(sdrstacc_mask)
	ld (mmu_sacc),A
	ld A,(sdwrsm_mask)
	ld (mmu_sacc),A
	ret

td_transmit:
	ld (mmu_xch),A
	ld A,(tx_mask)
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

; Put the target identifier in B:C.

	ld A,(IX)
	ld (reg_B),A
	inc IX
	ld A,(IX)
	ld (reg_C),A
	inc IX

; Compare the target identifier to the device
; identifier.

	ld A,(reg_B)
	sub A,(calib_idh)
	jp nz,cmd_wildcard
	ld A,(reg_C)
	sub A,(calib_idl)
	jp z,cmd_id_match

; Compare the target identifier to the wildcard
; identifier.

cmd_wildcard:
	ld A,(reg_B)
	and A,(reg_C)
	sub A,(0xFF)
	jp nz,cmd_done

; Calculate the pointer to the first checksum byte. We 
; exclude the checksum bytes from interpretation.

cmd_id_match:
	ld A,(cmd_cnt)
	sub A,(cmd_chsm_len)
	add A,(cmd_buff_ptr)
	ld (cmd_end),A
	
; Check if we have reached or passed the end of
; the command. If not, read and save the opcode.

cmd_loop:
	 push IX
	 pop A
	 sub A,(cmd_end)
	 jp nc,cmd_done
	 ld A,(IX)
	 inc IX
	 ld (cmd_opcode),A

; Begin electrode impedance measurement.

check_zon:
	ld A,(cmd_opcode)
	sub A,(op_zon)
	jp nz,check_zon_end
	call impedance_on
	jp cmd_loop
check_zon_end:

; End electrode impedance measurement.

check_zoff:
	ld A,(cmd_opcode)
	sub A,(op_zoff)
	jp nz,check_zoff_end
	call impedance_off
	jp cmd_loop
check_zoff_end:

; Write one sixteen-byte page to NVM. Reject the
; command if the specified byte count is not sixteen.
; Read the NVM address into reg_H:reg_L. By this time,
; IX points to the first data byte in the command
; buffer. Write one page, acknowledge the command,
; and return to the command interpreter loop.

check_nvmwr:
	ld A,(cmd_opcode)
	sub A,(op_nvmwr)
	jp nz,check_nvmwr_end
	ld A,(IX)
	inc IX
	sub A,(nvm_page_len)
	jp nz,cmd_done
	ld A,(IX)
	inc IX
	ld (reg_H),A
	ld A,(IX)
	inc IX
	ld (reg_L),A
	ld A,(1)
	call nvm_wr16
	call annc_ack
	jp cmd_loop
check_nvmwr_end:

; Reset the device. Assert BOOT and suspend all
; further command interpretation until RESET.

check_reset:
	ld A,(cmd_opcode)
	sub A,(op_reset)
	jp nz,check_reset_end
	call annc_ack
	ld A,(boot_mask)
	ld (mmu_rst),A
cmd_reset_wait:
	jp cmd_reset_wait
check_reset_end:

; The flash instruction. Turn on the indicator lamp
; for flash_ms periods of the Millisecond Clock.

check_flash:
	ld A,(cmd_opcode)
	sub A,(op_flash)
	jp nz,check_flash_end
	ld A,(led_mask)
	ld (mmu_led),A
	ld A,(flash_ms)
	call delay_ms
	ld A,(0)
	ld (mmu_led),A
	call annc_ack
	jp cmd_loop
check_flash_end:

; The identify instruction. Wait for a pseudo-random
; number of RCK periods, then announce our identity.

check_identify:
	ld A,(cmd_opcode)
	sub A,(op_id)
	jp nz,check_identify_end
	call random_byte
	call delay_rck
	ld A,(calib_idh)
	ld (reg_C),A
	ld A,(at_id)
	call annc_transmit
	jp cmd_loop
check_identify_end:

; The version instruction. Announce the firmware version
; so the Telemetry Manager can determine which features
; and configuration format the device supports.

check_ver:
	ld A,(cmd_opcode)
	sub A,(op_ver)
	jp nz,check_ver_end
	ld A,(device_fv)
	ld (reg_C),A
	ld A,(at_ver)
	call annc_transmit
	jp cmd_loop
check_ver_end:

; Announce the accumulated operating time and charge
; consumption.

check_runtime:
	ld A,(cmd_opcode)
	sub A,(op_runtime)
	jp nz,check_runtime_end
	call runtime_announce
	jp cmd_loop
check_runtime_end:

; If we pass through here, we have an unrecognized 
; opcode. Terminate interpretation.

; Acknowledge the command processing request and
; return.

cmd_done:
	ld A,(0)
	ld (cmd_cnt),A
	ld A,(cmd_mask)
	ld (mmu_dack),A
	ret
	
; -----------------------------------------------
; Transmit an Announcement
; -----------------------------------------------

; Receive the auxiliary field address in A and the
; metadata byte in reg_C. Modifies A, F, reg_B, and
; reg_C. Preserves IX. We can enter the routine at
; two points. The first, annc_ack, constructs an
; acknowledgement of the current command opcode.
; The second, annc_transmit, transmits an announcement
; using the field address and metadata supplied by
; the calling routine.

; Acknowledge execution of the current command opcode.

annc_ack:
	ld A,(cmd_opcode)
	ld (reg_C),A
	ld A,(at_ack)
	
; Transmit an announcement consisting of a payload message
; followed by an identity message. 

annc_transmit:
	ld (reg_B),A

; Construct the payload message HI byte from the bottom
; nibble of the device identifier and the field address.

	ld A,(calib_idl)
	clrf
	rl A
	rl A
	rl A
	rl A
	and A,(0xF0)
	or A,(reg_B)
	ld (reg_B),A

; Store the payload message.

	ld A,(sm_payload)
	ld (mmu_saddr),A
	call sample_load16_raw

; Replace the field address with the identity field
; address and the metadata byte with the HI byte
; of the device identifier.

	ld A,(reg_B)
	and A,(0xF0)
	or A,(at_conf)
	ld (reg_B),A
	ld A,(calib_idh)
	ld (reg_C),A

; Store the identity message.

	ld A,(sm_identity)
	ld (mmu_saddr),A
	call sample_load16_raw
	
; Warm up the VCO with two transmissions on channel
; zero, which the telemetry receiver will discard.

	ld A,(0)
	ld (mmu_xch),A
	ld A,(tx_mask)
	ld (mmu_dack),A
	ld (mmu_dack),A

; Select the auxiliary telemetry channel associated
; with the device identifier.

	ld A,(calib_idl)
	or A,(0x0F)
	ld (mmu_xch),A

; Transmit the payload message.

	ld A,(sm_payload)
	ld (mmu_saddr),A
	ld A,(tx_mask)
	ld (mmu_dack),A

; Transmit the identity message.

	ld A,(sm_identity)
	ld (mmu_saddr),A
	ld A,(tx_mask)
	ld (mmu_dack),A
	ret
	
; -----------------------------------------------
; Sensor Reader
; -----------------------------------------------

; The Sensor Reader reads the thermometer, the enabled
; accelerometer coordinates, and the pressure sensor as
; required by the telemetry protocol, storing their
; measurements in Sample Memory. It also maintains the 
; run-time counter and the charge-consumption counter,
; periodically saving both to NVM and announcing their
; top sixteen bits. Acquisition and accumulation
; of ADC samples take place autonomously in firmware.
; The Sensor Reader runs nominally 1024 times per second.

sensor_reader:

; Advance the enabled TMP117 measurement timer once per MCK
; period. Its high byte counts 250-ms intervals.

sr_temp:
	ld A,(temp_xpd)
	sub A,(0)
	jp z,sr_temp_done
	ld A,(temp_mtl)
	add A,(1)
	ld (temp_mtl),A
	ld A,(temp_mth)
	adc A,(0)
	ld (temp_mth),A
	sub A,(temp_mpd)
	jp nz,sr_temp_done
	ld A,(0)
	ld (temp_mth),A
	ld (temp_mtl),A
	ld A,(sm_temp)
	ld (mmu_saddr),A
	call tmp_read
	call sample_load16
	call tmp_measure
sr_temp_done:

; Check to see if the accelerometer is awake, which we do by 
; checking its configuration block state byte.

    ld A,(acc_state)
    and A,(bma_pm_mask)
    jp z,sr_p

; Read the BMA400 accelerometer. We read each axis whose index is 
; one. The dispatcher decrements the indices after the Sensor Reader 
; has finished all three checks.
    
sr_accx:
	ld A,(xacc_idx)
	sub A,(1)
	jp nz,sr_accy
	ld A,(sm_accx)
	ld (mmu_saddr),A
	ld A,(bma_x)
	call sr_acc_read

sr_accy:
	ld A,(yacc_idx)
	sub A,(1)
	jp nz,sr_accz
	ld A,(sm_accy)
	ld (mmu_saddr),A
	ld A,(bma_y)
	call sr_acc_read

sr_accz:
	ld A,(zacc_idx)
	sub A,(1)
	jp nz,sr_p
	ld A,(sm_accz)
	ld (mmu_saddr),A
	ld A,(bma_z)
	call sr_acc_read
	
; Read the LPS28DFW pressure sensor, provided its index is one.

sr_p:
    ld A,(p_idx)
    sub A,(1)
    jp nz,sr_runtime
    ld A,(sm_p)
    ld (mmu_saddr),A
    ld A,(lps_outxl)
    ld (reg_L),A
    ld A,(lps_addr)
    ld (reg_H),A
    ld A,(3)
    ld (reg_C),A
    ld A,(p_buff_ptr)
    push A
    pop IX
    call i2c_rd
    ld A,(p_buff_h)
    ld (mmu_srlb),A
    ld A,(p_buff_l)
    ld (mmu_srlb),A
    call sample_store
    ld A,(lps_creg2)
    ld (reg_L),A
    ld A,(1)
    ld (reg_C),A
    ld A,(p_ctrl2_ptr)
    push A
    pop IX
    call i2c_wr    

; Increment the volatile nineteen-bit run-time 
; counter. If we are at a 256 / 1024 Hz = 250 ms 
; boundary, we will do some maintenance, otherwise 
; we are done.

sr_runtime:
	ld A,(rt_0)
	add A,(1)
	ld (rt_0),A
	jp nc,sr_runtime_done
	
; If we are at a 64-s boundary, we have one set of
; things to do, otherwise a different set of things 
; to do. The mid-byte increments every 250 ms and 
; rolls over every 64 s.

	ld A,(rt_1)
	adc A,(0)
	ld (rt_1),A
	jp c,sr_runtime_mid
	
; We are at a 250-ms boundary, but not a 64-s boundary.
; End a scheduled impedance measurement four seconds 
; after its initiation. If there is no such measurement
; taking place, we are done.

	ld A,(rt_1)
	sub A,(z_duration)
	jp nz,sr_runtime_done
	ld A,(z_state)
	sub A,(2)
	jp nz,sr_runtime_done
	ld (z_state),A
	call impedance_off
	jp sr_runtime_done

; Every 64 seconds, increment the upper byte of
; the volatile counter. When it reaches rt_2_max,
; increment and save both non-volatile counters.

sr_runtime_mid:
	ld A,(rt_2)
	add A,(1)
	ld (rt_2),A
	sub A,(rt_2_max)
	jp z,sr_runtime_save
	
; Perform the initial impedance measurement
; approximately 64 seconds after boot.

	ld A,(z_state)
	sub A,(1)
	jp z,sr_zon
	jp sr_runtime_done
    
; Every 512 seconds, increment run-time counter and 
; the charge-consumption counter.

sr_runtime_save:
	ld (rt_2),A
	ld A,(rt_l)
	add A,(1)
	ld (rt_l),A
	ld A,(rt_h)
	adc A,(0)
	ld (rt_h),A
    ld A,(charge_l)
    add A,(current_l)
    ld (charge_l),A
    ld A,(charge_m)
    adc A,(current_h)
    ld (charge_m),A
    ld A,(charge_h)
    adc A,(0)
    ld (charge_h),A
    
; Save the updated values to the non-volatile memory.

	call runtime_save
	
; Announce the new values.

	call runtime_announce

; Check if a periodic impedance measurement is due.

	ld A,(rt_l)
	and A,(z_mask)
	jp nz,sr_runtime_done

; Initiate a scheduled impedance measurement
; unless scheduled measurements are disabled.

sr_zon:
	ld A,(z_mask)
	sub A,(z_disable)
	jp z,sr_runtime_done
	ld A,(2)
	ld (z_state),A
	call impedance_on

sr_runtime_done:

; Acknowledge the sensor read request.

	ld A,(sr_mask)
	ld (mmu_dack),A
	ret
	
; Read two bytes from BMA400 register A into the selected sample
; memory location. Modifies A, F, IX, B, C, E, H, L, scr_0 and scr_1.

sr_acc_read:
	ld (reg_L),A
	ld A,(bma_addr)
	ld (reg_H),A
	ld A,(2)
	ld (reg_C),A
	ld A,(scr_0_ptr)
	push A
	pop IX
	call i2c_rd
	ld A,(scr_1)
	ld (reg_B),A
	ld A,(scr_0)
	ld (reg_C),A
	jp sample_load12

; -----------------------------------------------
; Main Program
; -----------------------------------------------

; The main program operates as a polling loop.

main:

; Check for a sensor read request.

check_srd:
	ld A,(mmu_drq)
	and A,(sr_mask)
	jp z,check_dispatch
	call sensor_reader

; Check for a telemetry dispatch request.

check_dispatch:
	ld A,(mmu_drq)
	and A,(td_mask)
	jp z,check_cmd
	call telemetry_dispatcher

; Check for a command interpreter request.

check_cmd:
	ld A,(mmu_drq)
	and A,(cmd_mask)
	jp z,main_done
	call command_interpreter

main_done:
	jp main

