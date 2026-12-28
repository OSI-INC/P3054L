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
; In order to make more space for instructions, we have
; refrained from using the first 32 bytes of RAM so as to
; make space for 16 more instructions. We have also worked hard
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

const reg_B      0x0387
const reg_B_ptr    0x87
const reg_C      0x0388
const reg_D      0x0389
const reg_E      0x038A
const reg_H      0x038B
const reg_L      0x038C
const scr_0      0x038D
const scr_0_ptr    0x8D
const scr_1      0x038E
const scr_1_ptr    0x8E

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
; three bytes. The non-volatile portion occupies two
; bytes, followed by their complements. We reserve
; locations 0x0350-0x035F for the sixteen-byte NVM
; write record and 0x0360-0x0363 for the four-byte
; NVM read buffer. We use little-endian byte ordering
; for storage of the run-time counter.

const rt_ptr       0x80 ; Run-Time Record Pointer
const rt_l       0x0380 ; Non-volatile counter, LO
const rt_h       0x0381 ; Non-volatile counter, HI
const rt_nl      0x0382 ; Complement of LO
const rt_nh      0x0383 ; Complement of HI
const rt_0       0x0384 ; Volatile counter, LO
const rt_1       0x0385 ; Volatile counter, MID
const rt_2       0x0386 ; Volatile counter, HI
const rt_page_a    0x10 ; NVM page, even counter values
const rt_page_b    0x20 ; NVM page, odd counter values
const rt_rd_ptr    0xBA ; Pointer to the read buffer
const rt_rd_l    0x03BA ; Counter from NVM, LO
const rt_rd_h    0x03BB ; Counter from NVM, HI
const rt_rd_nl   0x03BC ; Negated counter from NVM, HI
const rt_rd_nh   0x03BD ; Negated counter from NVM, LO
const rt_record_len   4 ; Counter and complement, two bytes each
const rt_2_max        8 ; Non-volatile save period, units of 64 s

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
const key_confh    0x56
const key_confl    0x78 

; The key locations and block pointer. 

const conf_ptr     0xC0 
const conf_keyh  0x03C0 ; Configuration Key, HI byte
const conf_keyl  0x03C1 ; Configuration Key, LO byte

; We have reserved bytes here for version and date codes
; to be implemented later.

const conf_r02   0x03C2
const conf_r03   0x03C3
const conf_r04   0x03C4 
const conf_r05   0x03C5 
const conf_r06   0x03C6 
const conf_r07   0x03C7 
const conf_r08   0x03C8

; The Telemetry Dispatch Period is the number of times
; the Telemetry Scheduler starts the dispatcher for
; each time the dispatcher actually does anything. The
; scheduler starts the dispatcher 1024 times a second,
; so the dispatch period is in units of 1/1024 s. We
; set the dispatch period equal to the period of the 
; fastest telemetry channel. If the highest sample rate is, 
; for example, 256 SPS, the telemetry dispatch period should 
; be 4, so that the dispatcher will check all signals for
; possible transmission 4 /1024 s = 1/256 s. 

const td_idx     0x03C9 ; Telemetry Dispatch Index
const td_pd      0x03CA ; Telemetry Dispatch Period

; Bit zero of the DC input value chooses AC or DC
; coupling for X1-X3. If cleared, we have AC coupling.
; If set, we have DC coupling.

const dc_in      0x03CB ; X1-X3 DC-Coupled

; Configuration of X1-X4 input sampling. Each input has
; a sample configuration byte. We use bits 0-2 to
; specify the number of times the ADC word should be
; shifted left before being added into the accumulator.
; A shift value of seven disables acquisition. We write
; these configuration values to firmware registers
; during boot.

const x1_scfg    0x03CC ; X1 Sample Configuration
const x1_scfg_ptr  0xCC ; X1 Sample Configuration Pointer
const x2_scfg    0x03CD ; X2 Sample Configuration
const x3_scfg    0x03CE ; X3 Sample Configuration
const x4_scfg    0x03CF ; X4 Sample Configuration

; Configuration of X1-X4 transmission. For each input we
; have a transmit channel, period, and index. The channel
; number is the telemetry channel this input uses for its
; transmit samples. The transmit period is the number of
; telemetry dispatch periods between transmit samples.
; For at least one telemetry channel, this value will be
; one: the telemetry channel with the fastest transmit
; rate. But this channel may not be one of X1-X4. We disable
; transmission of any of X1-X4 by setting its transmit
; period to zero. We disable acquisition separately by
; setting its shift value to seven. The transmit index is
; the counter that keeps track of when to transmit. The
; ordering of the transmit channel, period, and index
; matches the order in which we use them in the Telemetry
; Dispatcher.

const x1_xch     0x03D0 ; X1 Transmit Channel Number
const x1_xch_ptr   0xD0 ; X1 Transmit Channel Pointer
const x1_xpd     0x03D1 ; X1 Transmit Period
const x1_xpd_ptr   0xD1 ; X1 Transmit Period Pointer
const x1_idx     0x03D2 ; X1 Transmit Index
const x2_xch     0x03D3 ; X2 Transmit Channel Number
const x2_xpd     0x03D4 ; X2 Transmit Period
const x2_idx     0x03D5 ; X2 Transmit Index
const x3_xch     0x03D6 ; X3 Transmit Channel Number
const x3_xpd     0x03D7 ; X3 Transmit Period
const x3_idx     0x03D8 ; X3 Transmit Index
const x4_xch     0x03D9 ; X4 Transmit Channel Number
const x4_xpd     0x03DA ; X4 Transmit Period
const x4_idx     0x03DB ; X4 Transmit Index

; Scheduled Impedance Measurement

const z_mask     0x03DC ; Scheduled Measurement Period Mask
const z_disable    0x80 ; Disable Scheduled Measurement
const z_state    0x03DD ; Scheduled Measurement State
const z_duration     16 ; Measurement Duration, x250 ms

; Some reserved bytes.

const conf_r1E   0x03DE
const conf_r1F   0x03DF

; Configuration of the Temperature Sensor. The measurement
; period is in multiples of 250 ms. We have a two-byte timer
; that is incremented by the Sensor Reader, nominally 1024
; times per second. When its HI byte equals the measurement
; period, we clear the timer, read the sensor, and initiate
; another conversion. A transmit period of zero disables
; periodic measurement and transmission.

const temp_txch   0x03E0 ; Transmit Channel 
const temp_txpd  0x03E1 ; Transmit Period
const temp_idx   0x03E2 ; Transmit Index
const temp_mpd   0x03E3 ; Measurement Period, x250 ms
const temp_mth   0x03E4 ; Measurement Timer, HI
const temp_mtl   0x03E5 ; Measurement Timer, LO

; More reserved bytes.

const conf_r26   0x03E6 
const conf_r27   0x03E7

; Configuration of the Accelerometer. We have channels
; for X, Y, and Z directions. A zero channel number disables
; transmission of that coordinate. All three coordinates
; share a transmit period and index. The transmit period is
; a multiple of the telemetry dispatch period. We configure
; the BMA400 sensor with three bytes specifying its power
; mode, dynamic range, oversampling, and output data filter.

const acc_xch_ptr  0xE8 ; Pointer to X Transmit Channel
const acc_xch    0x03E8 ; Transmit Channel for X
const acc_ych    0x03E9 ; Transmit Channel for Y
const acc_zch    0x03EA ; Transmit Channel for Z
const acc_txpd   0x03EB ; Transmit Period
const acc_idx    0x03EC ; Transmit Index
const acc_state  0x03ED ; CONFIG0, Power Mode.
const acc_range  0x03EE ; CONFIG1, Dynamic Range.
const acc_rate   0x03EF ; CONFIG2, Filters and Rates.

; Configuration of NVM telemetry, which is not supported
; by P3054L. We reserve these locations for compatibility
; with the programmable transmitter firmware. Each NVM
; transmit sample will contain the byte read in its HI
; byte and the bottom eight bits of the NVM address in
; its LO byte.

const nvm_txch   0x03F0 ; Transmit Channel
const nvm_txpd   0x03F1 ; Transmit Period
const nvm_idx    0x03F2 ; Index
const nvm_xah    0x03F3 ; Transmit Address, HI
const nvm_xal    0x03F4 ; Transmit Address, LO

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
const op_runtime     19 ; Request Operating Time, Pending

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
const bma_r2g      0x06 ; Range +-2g, for CONFIG1
const bma_r16g     0xC6 ; Range +-16g, for CONFIG1
const bma_f1       0x00 ; Filter one, for CONFIG2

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
const sm_payload   0x0E ; Announcement Payload Message
const sm_identity  0x0F ; Announcement Identity Message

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
const dc_mask        0x40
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

const num_adcs          4 ; The number ADCs on the board
const adc_disable    0x07 ; Shift value for disable
const adc_shift_mask 0x07 ; Extract left shift quantity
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
; Run-Time Counter Routines
; -----------------------------------------------

; The run-time counter increments in RAM but is 
; saved in NVM. Upon boot, we read the counter from
; NVM. During operation, we save it to RAM regularly.
; We use ping-pong buffering to protect the NVM copy
; of the counter from being corrupted by a power 
; failure during a write to NVM. When reading the
; counter, we always have two values to choose from
; and one of them is guaranteed to be valid. The
; sixteen-bit counter we increment every 512 s, and
; we store it every time we increment it.

; Announce both bytes of the sixteen-bit non-volatile
; run-time counter. The HI byte increments every
; 131072 s and the LO byte increments every 512 s.
; We announce the HI byte first, then the LO byte,
; using a tail call for the second announcement.

runtime_announce:
	ld A,(rt_h)
	ld (reg_C),A
	ld A,(at_runtime_h)
	call annc_transmit
	ld A,(rt_l)
	ld (reg_C),A
	ld A,(at_runtime_l)
	jp annc_transmit
		
; Calculate the complements of the two run-time
; counter bytes. Write the sixteen-byte record to
; one of two alternating NVM pages, according to
; the least significant bit of the counter.

runtime_save:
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

; Initialize the run-time counter to zero. Read
; both NVM records, retaining the larger valid
; counter. We do not accommodate rollover of the
; sixteen-bit non-volatile counter, which occurs
; after approximately 388 days in production.

runtime_read:
	ld A,(0)
	ld (rt_l),A
	ld (rt_h),A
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

; Check both complementary bytes.

	ld A,(rt_rd_l)
	xor A,(rt_rd_nl)
	sub A,(0xFF)
	jp nz,runtime_read_done
	ld A,(rt_rd_h)
	xor A,(rt_rd_nh)
	sub A,(0xFF)
	jp nz,runtime_read_done

; Compare the candidate counter with the existing
; counter using sixteen-bit subtraction.

	ld A,(rt_rd_l)
	sub A,(rt_l)
	ld A,(rt_rd_h)
	sbc A,(rt_h)
	jp c,runtime_read_done

; Adopt the candidate counter.

	ld A,(rt_rd_l)
	ld (rt_l),A
	ld A,(rt_rd_h)
	ld (rt_h),A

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

; Load the status register and check the CMRST bit. If 
; set, clear Command Memory Full and reset the byte counter 
; to zero.

int_cmrst:
	pop A
	push A
	and A,(cmrst_mask)
	jp z,int_done
	ld A,(0)
	ld (mmu_cmp),A
	ld (cmd_cnt),A

; Pop the status register to restore the stack. Restore
; registers and return from interrupt.

int_done:
	pop A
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
	jp nz,conf_default
	ret

; Invalid configuration key. Establish default
; configuration in Process RAM. The following
; assingments are compressed by re-using constants
; in a way that obscures the intent. We have 
; endeavored to clarify in our comments.

conf_default:
	ld A,(0)
	ld (temp_mth),A  ; zero measurement timer HI
	ld (temp_mtl),A  ; zero measurement timer LO
	ld (z_state),A   ; no startup impedance check
	ld (acc_rate),A  ; acc use filter one

	ld A,(1)
	ld (x1_xch),A    ; X1 on channel 1
	ld (x1_xpd),A    ; X1 period is dispatch period
	ld (x1_idx),A    ; X1 index init to one
	ld (x2_xpd),A    ; X2 period is dispatch period
	ld (x2_idx),A    ; X2 index init to one
	ld (x3_xpd),A    ; X3 period is dispatch period
	ld (x3_idx),A    ; X3 index init to one
	ld (x4_xpd),A    ; X4 period is dispatch period
	ld (x4_idx),A    ; X4 index init to one
	ld (dc_in),A     ; DC coupling
	ld (acc_idx),A   ; acc index init to one

	ld A,(2)
	ld (x1_scfg),A   ; two left shifts for X1 samples
	ld (x2_scfg),A   ; two left shifts for X2 samples
	ld (x3_scfg),A   ; two left shifts for X3 samples
	ld (x4_scfg),A   ; two left shifts for X4 samples
	ld (x2_xch),A    ; X2 on channel 2

	ld A,(3)
	ld (x3_xch),A    ; X3 on channel 3

	ld A,(4)
	ld (td_pd),A     ; dispatch period 4 / 1024 s
	ld (td_idx),A    ; dispatch index init to period
	ld (x4_xch),A    ; X4 on channel 4

	ld A,(5)
	ld (acc_xch),A   ; x acc on channel 5

	ld A,(6)
	ld (acc_ych),A   ; y acc on channel 6
	ld (acc_range),A ; acc_range = bma_r2g

	ld A,(7)
	ld (acc_zch),A   ; z acc on channel 7

	ld A,(8)
	ld (temp_txpd),A ; temp period 8 * dispatch period
	ld (temp_idx),A  ; init temp index to period
	ld (temp_mpd),A  ; temp measurement period 8 * 250 ms
	ld (acc_txpd),A  ; acc transmit 8 * dispatch
	ld (temp_txch),A ; temperature channel 8

	ld A,(bma_lpm3)
	ld (acc_state),A ; Low-power mode, OSR 3, for CONFIG0

	ld A,(z_disable)
	ld (z_mask),A    ; Disable impedance scheduling
		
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

; Clear the command buffer byte count in anticipation
; of the first command.

	ld A,(0)
	ld (cmd_cnt),A

; Load calibration block and apply the loaded values 
; to firmware registers as needed.

    call calibration_reader
    ld A,(calib_rf)
    ld (mmu_rfc),A
    ld A,(calib_fck)
    ld (mmu_fck),A

; Load the configuration block; and apply the loaded values
; to firmware registers and TMP117 and the BMA400 sensors
; as needed.

	call configuration_reader
	
; Pack the X1 and X2 shift values into the SX1X2 register.
	
	ld A,(x2_scfg)
	and A,(adc_shift_mask)
	clrf
	rl A
	rl A
	rl A
	ld (reg_B),A
	ld A,(x1_scfg)
	and A,(adc_shift_mask)
	or A,(reg_B)
	ld (mmu_sx1x2),A

; Pack the X3 and X4 shift values into the SX3X4 register.
; Move bit zero of dc_in to bit six of SX3X4 to select
; AC or DC coupling. Leave the impedance measurement
; enable bit cleared. We save a copy of this SX3X4 control
; register.

	ld A,(x4_scfg)
	and A,(adc_shift_mask)
	clrf
	rl A
	rl A
	rl A
	ld (reg_B),A
	ld A,(x3_scfg)
	and A,(adc_shift_mask)
	or A,(reg_B)
	ld (reg_B),A
	ld A,(dc_in)
	and A,(0x01)
	clrf
	rr A
	rr A
	rr A
	or A,(reg_B)
	ld (sx3x4_copy),A
	ld (mmu_sx3x4),A
		
	call tmp_measure
	call bma_config

; Initialize the random number generator with the bottom
; byte of the sensor identifier.

	ld A,(calib_idl)
	ld (rand_state),A
		
; Initialize the volatile run-time counter, recover
; the non-volatile run-time counter from NVM, and
; announce the accumulated operating time.

	ld A,(0)
	ld (rt_0),A
	ld (rt_1),A
	ld (rt_2),A
	call runtime_read
	call runtime_announce
   
; Clear the command buffer byte count in anticipation
; of the first command.

	ld A,(0)
	ld (cmd_cnt),A
	
; Turn off the LED, enable interrupts, release the boot
; clock enable, and jump to main program.

	ld A,(0)
	ld (mmu_led),A
	clri
	ld A,(tp_mask)
	ld (mmu_rst),A
	jp main
	
; -----------------------------------------------
; Telemetry Dispatcher
; -----------------------------------------------

; The Telemetry Dispatcher provides the transmission side 
; of the telemetry protocol. It executes in full only 
; once every td_pd times it is called. During message
; transmission, the microcontroller clock is stopped
; and the microcontroller halts until transmission
; is complete, then it keeps running.

; Determine if we need to do anything for this dispatch 
; request. We read and decrement the dispatch counter. If
; zero, we continue with dispatch of ADC samples. Otherwise
; we check to see if we should transmit one of the other 
; sensor values.

telemetry_dispatcher:
    ld A,(td_idx)
    sub A,(1)
    ld (td_idx),A
    jp nz,td_acc
    ld A,(td_pd)
    ld (td_idx),A
    	
; Transmit accumulated analog input samples according
; to their transmit periods. Acquisition and accumulation
; of ADC samples take place autonomously in firmware.
; We use B for the sample memory address, C for the
; channel number, and D for the transmit period.
; IX traverses the configuration.

td_x1:
	ld A,(sm_x1)
	ld (reg_B),A
	ld A,(x1_xch_ptr)
	push A
	pop IX

td_adc_loop:
	ld A,(IX)
	ld (reg_C),A
	inc IX
	ld A,(IX)
	ld (reg_D),A
	inc IX
	sub A,(0)
	jp z,td_adc_next

; Decrement the transmit index. If it reaches zero,
; reload it with the transmit period and transmit.

	ld A,(IX)
	sub A,(1)
	ld (IX),A
	jp nz,td_adc_next
	ld A,(reg_D)
	ld (IX),A

; Select sample memory and telemetry channel.

	ld A,(reg_B)
	ld (mmu_saddr),A
	ld A,(reg_C)
	ld (mmu_xch),A

; Transmit the sample.

	ld A,(tx_mask)
	ld (mmu_dack),A

; Clear the accumulated sample.

	ld A,(sdrstacc_mask)
	ld (mmu_sacc),A
	ld A,(sdwrsm_mask)
	ld (mmu_sacc),A

; Advance to the next analog input.

td_adc_next:
	inc IX
	ld A,(reg_B)
	add A,(1)
	ld (reg_B),A
	sub A,(4)
	jp nz,td_adc_loop

td_adc_done:

; Transmit temperature measurement.

td_temp:
	ld A,(temp_txpd)
	sub A,(0)
	jp z,td_temp_done
	ld A,(temp_idx)
	sub A,(1)
	ld (temp_idx),A
	jp nz,td_temp_done
	ld A,(temp_txpd)
	ld (temp_idx),A
	ld A,(sm_temp)
	ld (mmu_saddr),A
	ld A,(temp_txch)
	ld (mmu_xch),A
	ld A,(tx_mask)
	ld (mmu_dack),A
td_temp_done:

; Transmit one acceleration coordinate according to
; the acquisition phase. The Sensor Reader has already
; incremented rt_0, so subtract one before masking.

td_acc:
    ld A,(acc_txpd)
    sub A,(0)
    jp z,td_done

    ld A,(rt_0)
    sub A,(1)
    and A,(0x03)
    ld (reg_B),A
    sub A,(3)
    jp z,td_acc_count

; Transmit only when the acceleration index is one.

    ld A,(acc_idx)
    sub A,(1)
    jp nz,td_done

; Obtain the telemetry channel for this coordinate.

    ld A,(reg_B)
    add A,(acc_xch_ptr)
    push A
    pop IX
    ld A,(IX)
    sub A,(0)
    jp z,td_done
    ld (mmu_xch),A

; Select Sample Memory and transmit.

    ld A,(reg_B)
    add A,(sm_accx)
    ld (mmu_saddr),A
    ld A,(tx_mask)
    ld (mmu_dack),A
    jp td_done

; Phase three: advance the acceleration index.
; Reload it with the period when it reaches zero.

td_acc_count:
    ld A,(acc_idx)
    sub A,(1)
    ld (acc_idx),A
    jp nz,td_done
    ld A,(acc_txpd)
    ld (acc_idx),A

td_done:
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

; Announce the accumulated operating time.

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

; The Sensor Reader reads the thermometer and the
; enabled accelerometer coordinates as required by
; the telemetry protocol, storing their measurements
; in Sample Memory. It also maintains the run-time
; counter, periodically saving the accumulated time
; to NVM and announcing it. Acquisition and accumulation
; of ADC samples take place autonomously in firmware.
; The Sensor Reader runs nominally 1024 times per second.

sensor_reader:

; Read the TMP117 and load into sample memory. We advance
; the temperature timer only in phase three.
	
sr_temp:
	ld A,(temp_txpd)
	sub A,(0)
	jp z,sr_temp_done
	ld A,(rt_0)
    and A,(0x03)
    sub A,(3)
    jp nz,sr_temp_done
	ld A,(temp_mtl)
	add A,(4)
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

; Read one acceleration coordinate according to the
; bottom two bits of the volatile run-time counter.
; Phases 0, 1, and 2 correspond to X, Y, and Z.
; Phase 3 is reserved for other I2C sensors.

sr_acc:
    ld A,(acc_txpd)
    sub A,(0)
    jp z,sr_acc_done
    ld A,(acc_idx)
    sub A,(1)
    jp nz,sr_acc_done

; Obtain the acceleration coordinate index.

    ld A,(rt_0)
    and A,(0x03)
    ld (reg_D),A
    sub A,(3)
    jp z,sr_acc_done

; Check if transmission of this coordinate is enabled.

    ld A,(reg_D)
    add A,(acc_xch_ptr)
    push A
    pop IX
    ld A,(IX)
    sub A,(0)
    jp z,sr_acc_done

; Calculate the BMA400 register address.

    ld A,(reg_D)
    clrf
    rl A
    add A,(bma_x)
    ld (reg_L),A

; Read two bytes from the BMA400.

    ld A,(bma_addr)
    ld (reg_H),A
    ld A,(2)
    ld (reg_C),A
    ld A,(scr_0_ptr)
    push A
    pop IX
    call i2c_rd

; Load the measurement into Sample Memory.

    ld A,(scr_1)
    ld (reg_B),A
    ld A,(scr_0)
    ld (reg_C),A
    ld A,(reg_D)
    add A,(sm_accx)
    ld (mmu_saddr),A
    call sample_load12

sr_acc_done:

; Increment the volatile nineteem-bit run-time 
; counter. If we are at a 256 / 1025 Hz = 250 ms 
; boundary, we will do some maintenance, otherwise 
; we are done.

sr_runtime:
	ld A,(rt_0)
	add A,(1)
	ld (rt_0),A
	jp nc,sr_runtime_done
	
; If we are at a 64-s boundary, we have one set of
; things do, otherwise a different set of things to
; do. The mid-byte of the nineteen-bit volatile 
; counter increments every 64 s.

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
; increment and save the non-volatile counter.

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
	jp nz,sr_runtime_done
	jp sr_zon

; Every 512 seconds, increment and save the
; non-volatile run-time counter and announce it.

sr_runtime_save:
	ld (rt_2),A
	ld A,(rt_l)
	add A,(1)
	ld (rt_l),A
	ld A,(rt_h)
	adc A,(0)
	ld (rt_h),A

	call runtime_save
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


