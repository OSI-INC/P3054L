; I2C library for RMC5, CK = 5 MHz, SCL = 500 kHz.
; ------------------------------------------------
;
; The library provides two public transactions i2c_rd and
; i2c_wr. These preserve A, F, reg_C, reg_H, and reg_L. 
; They advance IX by the number of bytes read or written. 
; The routines are non-reentrant. They assume that 
; addresses 0x000 to 0x0FF supply constants. The two 
; routines use C for the number of bytes read or written, 
; where C=0 means 256 bytes.

; START or repeated START.
i2c_start:
ld (mmu_i2cZ1),A
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
ld (mmu_i2c01),A
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
ld (mmu_i2c00),A
ret

; STOP. Enter with SCL low.
i2c_stop:
ld (mmu_i2c00),A
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
ld (mmu_i2c01),A
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
ld (mmu_i2cZ1),A
ret

; Slave ACK or master NACK. We do not check ACK.
i2c_nack:
ld (mmu_i2cZ0),A
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
ld (mmu_i2cZ1),A
and A,(0xFF)
and A,(0xFF)
ld (mmu_i2cZ0),A
ret

; Master ACK.
i2c_ack:
ld (mmu_i2c00),A
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
ld (mmu_i2c01),A
and A,(0xFF)
and A,(0xFF)
ld (mmu_i2cZ0),A
ret

; Transmit A, MSB first, then accept slave ACK.
i2c_tx_byte:
call i2c_tx_bit
call i2c_tx_bit
call i2c_tx_bit
call i2c_tx_bit
call i2c_tx_bit
call i2c_tx_bit
call i2c_tx_bit
call i2c_tx_bit
jp i2c_nack

; One bit in ten cycles including CALL and RET (three cycles).
i2c_tx_bit:
ld (mmu_i2cA0),A
ld (mmu_i2cA1),A
and A,(0xFF)
and A,(0xFF)
ld (mmu_i2cA0),A
rl A
ret

; Receive eight bits into A. Ten cycles per bit.
i2c_rx_byte:
ld A,(8)
i2c_rx_bit:
ld (mmu_i2cZ0),A
and A,(0xFF)
and A,(0xFF)
and A,(0xFF)
ld (mmu_i2cZ1),A
and A,(0xFF)
and A,(0xFF)
ld (mmu_i2cZ0),A
sub A,(1)
jp nz,i2c_rx_bit
ld A,(mmu_i2cin)
ret

; Shared transaction prefix: START, device+W, sub-address.
i2c_select:
call i2c_start
ld A,(reg_H)
clrf
rl A
call i2c_tx_byte
ld A,(reg_L)
jp i2c_tx_byte

; Write C bytes from IX to device H, sub-address L.
i2c_wr:
push F
push A
ld A,(reg_C)
push A
call i2c_select
i2c_wr_loop:
ld A,(IX)
call i2c_tx_byte
inc IX
ld A,(reg_C)
sub A,(1)
ld (reg_C),A
jp nz,i2c_wr_loop
jp i2c_finish

; Read C bytes into IX from device H, sub-address L.
i2c_rd:
push F
push A
ld A,(reg_C)
push A
call i2c_select
call i2c_start
ld A,(reg_H)
clrf
rl A
or A,(1)
call i2c_tx_byte
i2c_rd_loop:
call i2c_rx_byte
ld (IX),A
inc IX
ld A,(reg_C)
sub A,(1)
ld (reg_C),A
jp z,i2c_rd_last
call i2c_ack
jp i2c_rd_loop
i2c_rd_last:
call i2c_nack

; Shared transaction completion.
i2c_finish:
call i2c_stop
pop A
ld (reg_C),A
pop A
pop F
ret
