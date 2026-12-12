-- A3054L Long-Life IPT Firmware, Top-Level Unit

-- V2.0 [18-NOV-26] Based upon P3054 V1.9. Creating long-life version. 

-- V2.1 [18-NOV-26] Remove all EBR use, remove OSR8, interrupt timer, 
-- memory management unit. Create Telemetry dispatcher to pass sample f
-- memory values to the Message Transmitter and clear the sample memory 
-- afterwards. With all four analog inputs being sampled, accumulated 
-- four times, and transmitted at 256 SPS, logic consumes 232 LUTs. No 
-- contact with the accelerometer, non-volatile memory, or temperature 
-- sensor yet supported. Re-work state machines to reduce logic footprint 
-- while testing that we have four inputs being digitized, accumulated, 
-- and transmitted. Code fully-functional, 237 LUTs. Because we are not
-- putting the thermometer to sleep, current consumption keeps jumping
-- up to 200 uA. All ADCs have same shift and sample rate, but each
-- can be disabled. Tag and commit, but see no way to fit I2C function
-- into 256 LUTs.

-- V2.2 [22-NOV-26] Our objective now is to fit fully-functional code
-- into 640 LUTs with 2 EBR, as in the LXMCO2-640ZE. Increase length of
-- ring oscillator. Flash LED during power-up sequence.

-- V2.3 [23-NOV-26] Add command receiver from P3054P. Expand Command 
-- Processor to read and execute op-codes. Add temporary instruction 
-- to set fck_mask. Work on routing priorities and no-merge directives.
-- Hard-code individual transmit periods and shifts. Update comments.

-- V2.4 [24-NOV-26] Rename CMD_FIFO to CMDMEM. Disable transmission
-- while command incoming, allow while executing. Eliminate need to
-- reset the acquisition and dispatch processes called by the Telemetry
-- Manager. In making this improvement, we move the called processes
-- onto the falling edge of FCK. They now reset themselves and turn 
-- off FCK in one setp. Clean up code with subtypes and reduce all 
-- sensitivity lists to "all". Add to Entities a prototype I2
-- Master that consumes 44 LUTs when added to code. Acquisition and
-- transmission tested and working.

-- V2.5 [25-NOV-26] Individual transmit periods and shifts for X1
-- to X4 working. A new I2C Master process in the entities library.
-- Sweep response correct.

-- V2.6 [26-NOV-26] Add Sensor Reader that uses I2C Master to read
-- out thermometer, readout and transmission working. Code size jumps
-- from 378 to 495 LUTs. Decide to abandon LUT-based I2C Master and
-- Sensor Reader and instead try using the RMC5.

-- V2.7 [27-NOV-26] Add RMC5 processor, MMU, and implement program
-- that toggles TP. Working, size is 620 LUTs.

-- V2.8 [27-NOV-26] Delete Telemetry Dispatcher and replace with 
-- microcontroller Software Dispatcher. Add 32-Byte RAM. Have one
-- EBR working as 512-location instruction memory. Transmission 
-- working. Move command interpreter into Software Dispatcher.
-- Make all connections necessary for the dispatcher to interpret
-- commands. All I2C connections to dispatcher in place. Fast 
-- clock enabling set up. Size is 619 LUTs and 2 EBR. Maximum
-- TCK speed 7.5 MHz for VCC = 1.14 V, which is like 4.5 MHz at
-- our VCC = 1.02 V. We see zero-glitches in telemetry signals 
-- after programming, when chip is warm, then they stop.

-- V2.9 [28-NOV-26] Moving the Software Dispatcher to PCK = 2.5 MHz.
-- Change Telemetry Manger to Telemetry Scheduler and move the
-- Sensor Reader into the Software Dispatcher. Rearrange control
-- space to simplify decoding. Move control of ADCCAL into the
-- Software Dispatcher. Implement reception of command 65 to 
-- adjust fck_mask, transmit at 1024 SPS on X1 and sample. Tested
-- and working. All handshakes are now request and acknowledge
-- toggling. We enable FCK whenever a handshake is pending for
-- completion. Size 633 LUTs. Maximum PCK is 8.3 MHz at 
-- VCC = 1.14 V. We are running PCK at 2.5 MHz.

-- V2.10 [30-NOV-26] Add configuration of TMP117 using RMC5
-- I2C routine, working. Move ADC Reader, Sample Memory, Sample
-- Data Register, and Sample Accumulator back over to FCK and
-- use new PCK Strobe (PCKS) signal to pick out one FCK period
-- per PCK period so that signals generated on PCK by the Software 
-- Dispatcher when they are applied to these faster machines.
-- Move process RAM up to 0x300 so we can work with the new
-- RMC5 index pointer implementation. Use ICK to clock the 
-- instruction memory with a rising edge 50 ns after the rising
-- edge of PCK. This allows more time for decoding instructions,
-- which in turn allows us to boost PCK from 2.5 MHz to 5.0 MHz.
-- Re-work I2C routines to run at higher speed, which includes
-- figuring out how to deal with the 600-ns rise time of SDA.

-- V2.11 [30-NOV-26] Move command memory into MCU RAM. Use 
-- RCM5 interrupt service routine to read and store bytes and
-- to check for overflow. Combine instruction and process memory
-- of RCM5 into one 1024-location 15-bit wide dual-port RAM
-- constructed out of two EBRs. We dedicate first 896 locations
-- to instructions and the top 128 locations to process RAM.
-- Command reception, interpretation, and overflow handling 
-- all working. Telemetry transmission and ADC reading working. 
-- Configuration of TMP117 working. Have not tested I2C reads 
-- yet. Our prototype code is 266 instructions. Max MCU clock
-- speed is 16 MHz at VCC = 1.14 V. Compiled size 596 LUTs.

-- V2.12 [01-DEC-26] Rearrange the shared memory as 1024 
-- sixteen-bit locations for instruction and 2048 eight-bit
-- locations for process memory. Now we have the top 128 
-- locations of instruction memory being used as 256 locations
-- of process memory. Add byte-wise shifting from the 
-- Software Dispatcher into the Sample Register. Reduce
-- diagnostic flags to one test point. Remove boot handshake.

-- V2.13 [02-DEC-26] Add BOOTING flag to permit software reset
-- to be followed by execution of boot code. The BOOTING flag
-- keeps FCK running until the Software Dispatcher clears it.
-- Move control of the ADC Reader back to the Telemetry
-- Scheduler so the RMC5 does not need to run during the 
-- 1024 SPS readout. Add shift values for X1-X4 to the 
-- control registers, packing them in so they will fit with
-- our efficient addressing. Add MCUSTOP to stop PCK when
-- the ADC Reader or Message Transmitter are running. Now
-- 627 LUTs.

-- V2.14 [09-DEC-26] Expand Command Interpreter, add 
-- announcements with built-in warm-up. Add RCK tick delay
-- and pseudo-random number generator. Add accelerometer
-- readout and transmission. Add run-time counter. Move
-- RAM up 32 locations to make space for 16 more instructions.
-- Size 627 LUTs, 902 instructions and 180 bytes. The run-time
-- counter is accelerated for testing: reporting every 4 
-- seconds. All planned functions in place except for 
-- scheduled impedance measurement. But do have command
-- invoked impedance measurement. Add op_runtime to announce
-- run-time counter.

-- V2.15 [10-DEC-26] Add scheduled impedance measurement. 
-- Prune instructions from code, add more tail calls. Now
-- fits in exactly 928 instructions.

-- V2.16 [10-DEC-26] Expand and fix default configuration in
-- firmware. Move RAM use to top 128 Bytes. Now have 960
-- instruction locations and 923 are used. Logic 627 LUTs.
-- Restrict incoming NVM write commands to one page of 
-- sixteen bytes. Working, current consumption table tests
-- completed. 

-- V2.17 [11-DEC-26] Now announce both bytes of the run-time
-- counter so we can get 512 s resolution with 388 day max.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity main is 
	port (
		RP, -- Receive Power
		RCK, -- Reference Clock
		SDO -- Serial Data Out for ADCs
		: in std_logic; 
		LV, -- Lower Logic Core Voltage
		XEN, -- Transmit Enable, for data transmission
		TP, -- Test Point, available on P1-7
		SCL, -- Serial Clock for I2C Bus
		LED, -- Turn On Indicator Lamp
		SCK, -- Serial Clock for ADC Bus
		DC, -- Direct Coupled Amplifiers
		MSR, -- Measure Input Impedance
		NADC1, -- Select ADC1, Negative True
		NADC2, -- Select ADC2, Negative True
		NADC3, -- Select ADC3, Negative True
		NADC4  -- Select ADC4, Negative True
		: out std_logic;
		SDA -- Serial Data Access for I2C Bus
		: inout std_logic;
		xdac -- Transmit DAC Output, to set data transmit frequency
		: out std_logic_vector(4 downto 0));
	
	-- Calibration Constants. We guess at the best value for the 
	-- radio-frequency calibration and we choose the fast clock
	-- mask that gives us the slowest possible clock.
	constant default_rf_calib : natural := 5;
	subtype fck_mask_type is std_logic_vector(7 downto 0);
	constant default_fck_mask : fck_mask_type := x"10";
	constant fck_num_gates : natural := 26;
end;

architecture behavior of main is

-- Generic types.
	subtype byte_type is std_logic_vector(7 downto 0);
	subtype nibble_type is std_logic_vector(3 downto 0);

-- Attributes that request signals to be retained instead of distributed.
	attribute syn_keep : boolean;
	attribute nomerge : string;

-- Power-Up Controller and RESET
	signal USERSTDBY, CLRFLAG : std_logic := '0';
	signal RESET : std_logic := '1';
	attribute syn_keep of RESET : signal is true;
	attribute nomerge of RESET : signal is "";
	signal SFLAG, STDBY : std_logic;
	signal BOOT : boolean := false;
	signal BOOTING : boolean := true;
		
-- Ring Oscillator, Fast Clock, and Transmit Clock. We want the 
-- compiler to preserve the fck_mask bits or else FCK period will 
-- not be always increasing with mask bit index. We find the period
-- of the ring oscillator is more consistent from one compile to 
-- the next if we preserve the control signals too.
	signal TCK, FCK, PCK, PCKS, ICK, MCK : std_logic;
	attribute syn_keep of TCK, FCK, PCK, PCKS, ICK, MCK : signal is true;
	attribute nomerge of TCK, FCK, PCK, PCKS, ICK, MCK : signal is ""; 
	signal FCKEN : boolean := false; 
	attribute syn_keep of FCKEN : signal is true;
	attribute nomerge of FCKEN : signal is ""; 
	signal fck_mask : fck_mask_type := default_fck_mask;
	attribute syn_keep of fck_mask : signal is true;
	attribute nomerge of fck_mask : signal is ""; 

-- Sample Memory Locations
	constant smem_addr_len : positive := 4;
	subtype smem_addr_type is std_logic_vector(smem_addr_len-1 downto 0);
	constant adc_addr_len : positive := 2;
	subtype adc_addr_type is std_logic_vector(adc_addr_len-1 downto 0);
	constant x1_addr   : adc_addr_type := "00";
	constant x2_addr   : adc_addr_type := "01";
	constant x3_addr   : adc_addr_type := "10";
	constant x4_addr   : adc_addr_type := "11";

-- Sample Memory Signals
	constant smem_width : positive := 18;
	subtype smem_data_type is std_logic_vector(smem_width-1 downto 0);
	signal smem_data : smem_data_type; -- Sample Memory Output
	signal acc_data : smem_data_type; -- Accumulator Output
	signal sample_data : smem_data_type; -- Accumulator Input
	signal smem_addr : smem_addr_type; -- Sample Memory Addr

-- Telemetry Scheduler
	subtype transmit_shift_type is std_logic_vector(3 downto 0);
	signal transmit_shift : transmit_shift_Type;
		
-- ADC Reader
	signal ADCCAL, -- Calibrate the Selected ADC
		ADCCS, -- ADC Chip Select
		ADCRQ, -- Request ADC Read
		ADCACK, -- Acknowledge ADC Read
		ADCSHSR -- ADC Reader Shift Sample Register
		: boolean := false;
	signal ADCWRSM, -- ADC Reader Write to Sample Memory
		ADCBIT, -- ADC Bit for Sample Register
		ADCADD -- ADC Reader Accumulator Addition
		: std_logic;
	signal adc_shift, x1_shift, x2_shift, x3_shift, x4_shift :
		natural range 0 to 7;	
	signal adc_addr : adc_addr_type;	
		
-- Configuration of RMC5 Microcontroller and its memory.
	constant mcu_addr_len : positive := 10; -- 2**10 instructions and bytes
	constant mcu_sp_len : positive := 4; -- Stack height 2**4
	constant mcu_opcode_len : positive := 5; -- Fixed for RMC5
	constant mcu_instr_len : positive := mcu_addr_len + mcu_opcode_len;
	constant mem_addrA_len : positive := 10; -- 2**10 instructions
	constant mem_dataA_width : positive := 16; -- sixteen-bit instructinos
	constant mem_addrB_len : positive := 11; -- 2**11 bytes
	constant mem_dataB_width : positive := 8; -- eight-bit data
	signal mem_instr : std_logic_vector(mem_dataA_width-1 downto 0);
	
-- Memory Map Constants, sizes and base addresses. We always place the RAM
-- space of an RMC5 in the top 256 bytes of its process memory. This 
-- arrangement is required by its index pointer implementation.
	constant mmu_const_bot : natural := 16#0000#;
	constant mmu_const_top : natural := 16#00FF#;
	constant mmu_free_bot  : natural := 16#0100#;
	constant mmu_free_top  : natural := 16#01FF#;
	constant mmu_ctrl_bot  : natural := 16#0200#;
	constant mmu_ctrl_top  : natural := 16#02FF#;
	constant mmu_ram_bot   : natural := 2**mcu_addr_len-256;
	constant mmu_ram_top   : natural := 2**mcu_addr_len-1;
	
-- Our assignment of addresses to control registers is designed
-- to simplify the selection of registers by the Memory Management
-- Unit (MMU). We have 256 control space locations and fewer than
-- 32 control registers. Read-only registers should never overlap,
-- but they can each appear in multiple locations within the
-- control space. Write-only registers can overlap, but there must
-- be at least one location in the control space that selects only 
-- that particular write-only register. A read-only register can
-- overlap with multiple write-only registers because the Write
-- Data Strobe (WDS) signal provided by the microcontroller will 
-- prevent write-only registers from being written on read cycles,
-- and we do not allow read-only registers to act like strobes for
-- peripheral logic. That is: reading from a control register must
-- not generate a handshake, counter increment, or register shift. 
-- If we want to have read registers act as strobes for peripheral
-- logic, we must use the Read Data Strobe (RDS) provided by the 
-- microcontroller. We are refraining from using RDS so that the 
-- compiler can eliminate the signal and reduce logic size. We have 
-- eight available address lines, A7-A0. We divide the control 
-- registers into read-only and write-only. The read registers we
-- select with A1-A0 regardless of A7-A2 because we have only four 
-- read registers. On a write access, A7=1 selects the I2C control 
-- registers. When A7=0, A6-A4 each select one of three register 
-- groups, while A3-A0 each select one of four registers within each 
-- group. The table below gives addresses we can use in assembler 
-- code to access each register, but we do not use these addresses 
-- in our MMU decoder. We can add new registers, but we must do so 
-- in a manner consistent with the MMU decoder, and choose a canonical 
-- address that selects only the new read or write register, or else 
-- we will find we are writing to multiple registers at the same time.
-- In our table of control register canonical addresses, we provide
-- the offsets from the base of the control space, no the full
-- address. Add mmu_ctrl_bot to obtain the canonical address.

-- MMU Read Registers. The first one is the command memory portal, which
-- is a read-write register that we can read from canonical offset 0x00,
-- but which we must write to at offset 0x14. We define mmu_cmp in the
-- group-one registers instead of among the the read registers.
	constant mmu_drq   : natural := 16#01#; -- Dispatch Request Bits
	constant mmu_sr    : natural := 16#02#; -- Status Register
	constant mmu_i2cin : natural := 16#03#; -- I2C Input Data

-- MMU Write Registers, Group One.
	constant mmu_dack  : natural := 16#11#; -- Dispatch Acknowledge Bits
	constant mmu_sacc  : natural := 16#12#; -- Sample Accumulator Control
	constant mmu_cmp   : natural := 16#14#; -- Command Memory Portal
	constant mmu_saddr : natural := 16#18#; -- Sample Memory Address

-- MMU Write Registers, Group Two.
	constant mmu_sx1x2 : natural := 16#21#; -- Shift Values for X1 and X2
	constant mmu_xch   : natural := 16#22#; -- Transmit Channel Number
	constant mmu_rfc   : natural := 16#24#; -- Radio Frequency Calibration
	constant mmu_fck   : natural := 16#28#; -- Fast Clock Mask

-- MMU Write Registers, Group Three.
	constant mmu_srlb  : natural := 16#41#; -- Sample Register Load Byte
	constant mmu_rst   : natural := 16#42#; -- Software Reset
	constant mmu_sx3x4 : natural := 16#44#; -- Shift Values for X3 and X4
	constant mmu_led   : natural := 16#48#; -- Lamp Control

-- MMU I2C Write Registers.
	constant mmu_i2c00 : natural := 16#80#; -- SDA=0 SCL=0
	constant mmu_i2c01 : natural := 16#81#; -- SDA=0 SCL=1
	constant mmu_i2cA0 : natural := 16#82#; -- SDA=A SCL=0
	constant mmu_i2cA1 : natural := 16#83#; -- SDA=A SCL=1
	constant mmu_i2cZ0 : natural := 16#84#; -- SDA=Z SCL=0
	constant mmu_i2cZ1 : natural := 16#85#; -- SDA=Z SCL=1

-- Microcontroller Flags, Buses, and Registers
	subtype mcu_addr_type is std_logic_vector(mcu_addr_len-1 downto 0);
	subtype mcu_instr_type is std_logic_vector(mcu_instr_len-1 downto 0);
	signal prog_cntr, mcu_addr : mcu_addr_type;
	signal prog_data : mcu_instr_type;
	signal mcu_data_out, mcu_data_in, ram_data : byte_type;
	signal WDS : boolean;
	signal RAMWR : std_logic;
	signal MCUTP : std_logic; -- Microcontroller Test Point
	signal MCULED, MCUMSR, MCUDC : std_logic;
	signal MCUSTOP : boolean := false;
	
-- Software Dispatcher
	signal TDRQ, -- Telemetry Dispatcher Request
		TDACK, -- Telemetry Dispatcher Acknowledge
		SRRQ, -- Sensor Reader Request
		SRACK, -- Sensor Reader Acknowledge
		SDLDSR, -- Software Dispatcher Load Sample Register
		IRQ, -- Interrupt Request
		ISRV, -- Interrupt Service
		IRQRST -- Interrupt Request Reset
		: boolean := false;
	signal SDWRSM, -- Software Dispatcher Write to Sample Memory
		SDADD, -- Software Dispatcher Accumulator Addition
		SDRSTACC -- Software Dispatcher Reset Accumulator
		: std_logic;
	signal sd_addr : smem_addr_type; -- Software Dispatcher Sample Select
	signal srlb_byte : byte_type; -- Sample Register Load Byte

-- Message Transmission.
	signal TXRQ, -- Transmit Request
		TXACK, -- Transmit Acknowledge
		TXB, -- Transmit Bit
		FHI -- Frequency High
		: boolean := false;
	constant max_chan_num : positive := 255;
	signal td_chan : natural range 0 to max_chan_num;
	constant frequency_step : positive := 1; 
	signal rf_calib : natural range 0 to 31;

-- I2C Bus Controller
	signal i2c_in : std_logic_vector(7 downto 0); -- I2C Serial Byte

-- Byte Receiver
	signal RPS, -- Radio Frequency Power Synchronized
		ICMD, -- Initiate Command Reception
		TCMD, -- Terminate Command Reception
		RCMD, -- Receive Command
		RBI, -- Receive Command Byte Initiate
		RBD, -- Receive Command Byte Done
		CRCERR, -- Checksum Error
		BYTS, -- Command Byte Strobe
		CBS -- Command Bit Strobe (CBS)
		: boolean := false; 
	
-- Command Processor
	subtype cmd_data_type is std_logic_vector(7 downto 0);
	signal cmd_in : cmd_data_type; -- Command Memory Data In
	signal CMRST, -- Command Memory Reset
		CMF, -- Command Memory Full
		CMWR,  -- Command Memory Write
		CMDRQ, -- Command Processor Request 
		CMDACK, -- Command Processor Acknowledge
		CMDRCV -- Command Processor Receiving
		: boolean := false;
		
-- Functions and Procedures	
	function to_std_logic (v: boolean) return std_ulogic is
	begin if v then return('1'); else return('0'); end if; end function;

begin

-- We turn off the logic chip bandgap references and other power-hungry
-- circuits with the power controller unit (PCU). Within a few milliseconds
-- of power-up, the chip is fully operational, but consuming several 
-- milliamps. We must still wait for RCK to start up, which will take
-- roughly 150 ms. Once we have RCK, we move the chip into standby mode by
-- clearing the standby flag with CLRFLAG and asserting USERSTDBY. This
-- begins the transition to standby mode. The PCU has two outputs: STDBY and 
-- SFLAG. The STDBY signal is intended as a command to put circuits to sleep, 
-- while SFLAG is intended as a signal that the system has entered standby 
-- mode. We return to full-power mode when we program the chip.
	Power_Controller: entity PCU port map (
		CLRFLAG => CLRFLAG,
		USERSTDBY => USERSTDBY, 
		STDBY => STDBY,
		SFLAG => SFLAG);	

-- The Power-Up Process. We have CLRFLAG and USERSTDBY cleared LO on power-up,
-- and RESET set HI. When RCK starts up, we use the falling edge to move the 
-- chip into standby mode, then unassert RESET once we receive SFLAG from the
-- Power Control Unit (PCU).
	Power_Up : process (all) is
		constant end_state : natural := 7;
		constant clr_state : natural := 3;
		constant stdby_state : natural := clr_state + 2;
		variable state : natural range 0 to end_state := 0;
	begin
		if falling_edge(RCK) then
			CLRFLAG <= to_std_logic(state = clr_state);
			USERSTDBY <= to_std_logic(state >= stdby_state);
			RESET <= to_std_logic((state < end_state) or BOOT);
			LV <= to_std_logic(state = end_state);

			if (state < stdby_state) then state := state + 1;
			elsif (SFLAG = '0') then state := stdby_state;
			elsif (state < end_state) then state := state + 1; 
			else state := end_state; end if;
		end if;
	end process;

-- The Fast Clock entity produces FCK. The ring oscillator should be 
-- calibrated so that it produces FCK of 10 MHz. The Fast Clock is
-- enabled whenever the request and acknowledgment signals of one of
-- our acquisition or dispatch processes are not equal. It also runs
-- for any Software Dispatcher interrupt, starting with IRQ and 
-- continuing until both IRQ and ISRV are unasserted. It runs during
-- the boot process with the BOOTING flag.
	FCKEN <= (ADCRQ xor ADCACK) or (TDRQ xor TDACK) 
		or (CMDRQ xor CMDACK) or (SRRQ xor SRACK) 
		or (TXRQ xor TXACK) or (IRQ or ISRV) 
		or BOOTING;
	Fast_Clock : entity ring_oscillator 
		generic map (
			num_gates => fck_num_gates
		)
		port map (
			ENABLE => FCKEN, 
			mask => fck_mask,
			CK => FCK
		);
		
-- The Clock Divider produces the Transmit Clock (TCK) for the
-- Message Transmitter, always 5 MHz, and the Processor Clock 
-- (PCK) for the Software Dispatcher, which we currently have
-- set to 5 MHz also, PCK Strobe (PCKS) to isolate one FCK 
-- period in each PCK period. We also have Instruction Clock
-- (ICK) for the Software Dispatcher's ROM.
	Clock_Divider : process (all) is
		variable state : natural range 0 to 1 := 0;
	begin
		if falling_edge(FCK) then
			case state is
				when 0 =>
					TCK <= '1';
					PCK <= to_std_logic(not MCUSTOP);
					PCKS <= to_std_logic(not MCUSTOP);
					state := 1;
				when 1 =>
					TCK <= '0';
					PCK <= '0';
					PCKS <= '0';
					MCUSTOP <= (ADCRQ xor ADCACK)
						or (TXRQ xor TXACK);
					state := 0;
			end case;
		end if;
		if rising_edge(FCK) then
			ICK <= PCKS;
		end if;
	end process;

-- The Telemetry Scheduler cycles through thirty-two states. It runs
-- off the rising edge of RCK, and so completes its cycles at 
-- 1024 Hz. In states zero and one, it does nothing, so as to make 
-- sure that the dispatch processes initiated in the previous cycle 
-- have completed their work. In states two to five, it calls 
-- upon the ADC Reader to digitize the signals X1-X4. In state 
-- six, the scheduler calls the Sensor Reader, which is provided
-- by the Software Dispatcher. In states sixteen to thirty-one the 
-- scheduler picks one of the sixteen states at random in which to 
-- call the Telemetry Dispatcher, which is also provided by the 
-- Software Dispatcher. The dispatcher's operations may take up to 
-- three RCK cycles to complete, so if the dispatcher is called in 
-- state thirty-one, its operations may not complete until the 
-- scheduler is in state one. This overlap into state one is why 
-- the scheduler does nothing in states zero and one. 
--
-- During the acquisition states two to five, the ADC Reader 
-- updates the sample memory as required by the telemetry protocol. 
-- The scheduler and reader cooperate through the use of two signals 
-- ADCRQ and ADCACK. The scheduler toggles ADCRQ to start the reader. 
-- The ADCRQ and ADCACK signals will now be unequal, and this 
-- inequality starts FCK, the clock that drives the ADC Reader. When 
-- ADC Reader is done, it toggles ADCACK, which stops FCK.
--
-- In state six, the scheduler starts FCK and calls the Sensor 
-- Reader in the Software Dispatcher using SRRQ. The Sensor Reader
-- toggles SRACK when it is done, which stops FCK. The Software
-- Dispatcher runs off PCK, which is derived from FCK, so when FCK
-- stops, so does the Sensor Reader.
--
-- In state sixteen to thirty-one, the Telemetry Scheduler uses the 
-- four transmit_shift bits to pick one of these sixteen states to start 
-- the Telemetry Dispatcher in the larger Software Dispatcher process.
-- These shift bits are randomized by the ADC Reader using the least 
-- significant bits of ADC samples. The Telemetry Dispatcher starts
-- and stops using the same request and acknowledge toggle handshake
-- used by the Sensor Reader.
--
-- The scheduler provides the Millisecond Clock (MCK), which runs at 
-- 1024 Hz and is used by the Command Processor and the Software
-- Dispatcher for pulse length measurement and delay timing.
	Telemetry_Scheduler : process (all) is
		constant cycle_len : positive := 32;
		constant first_tx : natural := 16;
		variable state, next_state : natural range 0 to cycle_len-1;
	begin
		if (RESET = '1') then
			TDRQ <= false;
			SRRQ <= false;
			MCK <= '0';
			ADCRQ <= false;
			ADCCAL <= true;
			adc_addr <= x1_addr;
			state := 0;
		elsif rising_edge(RCK) then
			next_state := (state + 1) mod cycle_len;

			if (state >= 2) and (state <= 5) then
				adc_addr <= std_logic_vector(to_unsigned(state - 2, adc_addr_len));
				ADCRQ <= not ADCRQ;
			elsif (state = 6) then
				ADCCAL <= false;
				SRRQ <= not SRRQ;
			elsif (state = to_integer(unsigned(transmit_shift))+first_tx) then
				TDRQ <= not TDRQ;
			end if;
			
			if (state <= 15) then
				MCK <= '0';
			else
				MCK <= '1';
			end if;

			state := next_state;
		end if;
	end process;

-- The Sample Memory is eighteen bits wide so as to accommodate
-- the sum of up to sixteen of fourteen-bit ADC samples. The 
-- sample memory runs off the Fast Clock (FCK).
	Sample_Memory : entity SMRAM port map (
		Clock => not FCK,
		ClockEn => '1',
 		WE => ADCWRSM or (SDWRSM and PCKS),
		Address => smem_addr,
		Data => acc_data,
		Q => smem_data
	);

-- The Sample Address Multiplexer lets the Telemetry Scheduler
-- determine the sample address when the ADC Reader is active.
-- Otherwise, the Software Dispatcher dictates the address.
	Sample_Addr_Mux : process (all) is
	begin
		if (ADCRQ xor ADCACK) then
			smem_addr(smem_addr_len-1 downto adc_addr_len) <= (others => '0');
			smem_addr(adc_addr_len-1 downto 0) <= adc_addr;
		else
			smem_addr <= sd_addr;
		end if;
	end process;	
	
-- The Sample Register accepts an input value from one of the 
-- sample-generating processes and shifts left in response to 
-- any one of the shift signals provided by those same processes.
-- Either the ADC Reader or the Software Dispatcher must have 
-- exclusive use of the Sample Register at any one time, and 
-- this exclusion must last for at least one full PCK period
-- in the case of exclusion by the Software Dispatcher.
	Sample_Register : process (all) is
	begin
		if falling_edge(FCK) then
			if SDLDSR and (PCKS = '1') then
				sample_data(17 downto 10) <= sample_data(9 downto 2);
				sample_data(9 downto 2) <= srlb_byte;
				sample_data(1 downto 0) <= "00";
			elsif ADCSHSR then
				sample_data(17 downto 1) <= sample_data(16 downto 0);
				sample_data(0) <= ADCBIT;
			end if;
		end if;
	end process;	
	
-- The Sample Accumulator adds the sample data to the output 
-- of the sample memory. We can reset its output to zero with
-- its reset line.
	Sample_Accumulator : entity SMADD port map (
		DataA => sample_data,
		DataB => smem_data,
		Result => acc_data,
		Clock => not FCK,
		ClockEn => ADCADD or (SDADD and PCKS),
		Reset => SDRSTACC
	);

-- The ADC Reader is an acquisition process called by the 
-- Telemetry Dispatcher. It runs off the falling edge of FCK. 
-- It starts up when it sees ADCRQ xor ADCACK. When the 
-- ADCCAL flag is set by the Telemetry Scheduler, the reader
-- performs an extra-long read that initiates the ADC self-
-- calibration. This calibration will be effective only if it is 
-- performed on the first ADC read after power-up. The Telemetry
-- Scheduler will request calibration immediately after reset. 
-- When ADCCAL is not set, the reader performs a fourteen-bit 
-- sample read. To prepare for these bits, the reader shifts four 
-- leading zeros into the sample data register by asserting 
-- ADCSHSR and assigning ADCBIT. The fourteen ADC bits follow, 
-- and then zero to four more zeros as directed by the shift
-- value for the selected ADC. The ADC selection is performed
-- by adc_addr, which is provided by the Telemetry Scheduler.
-- The ADC Reader uses adc_addr to select one of the X1-X4
-- three-bit shift values. If the shift value selected is
-- seven, or "111", the ADC Reader aborts readout of the ADC
-- because this value means the selected input has been 
-- disabled by the telemetry protocol. Supported shift values
-- are 0-4. After shifting, the ADC Reader asserts ADCADD 
-- and ADCWRSM to accumulate and store.
	ADC_Reader : process (all) is
		variable state, next_state : natural range 0 to 63 := 0;
		constant calib_end : natural := 50;
		constant read_end : natural := 41;
	begin
		-- Upon startup, make sure we are in the idle state and
		-- our flags are disabled.
		if (RESET = '1') then
			state := 0;
			ADCCS <= false;
			ADCADD <= '0';
			ADCWRSM <= '0';
			ADCBIT <= '0';
			ADCSHSR <= false;
			ADCACK <= false;
			transmit_shift <= (others => '1');

		-- The reader loads four leading zeros into the sample data
		-- register. It read one leading zero from the ADC. It reads
		-- fourteen data bits from the converter and shifts these
		-- immediately into the data sample data register. To end 
		-- a standard sample, it reads three trailing zeros before 
		-- releasing the chip select line. In a calibration sample,
		-- the reader reads nine trailing zeros before releasing 
		-- chip select. Whenever chip select is released, the ADC
		-- performs another conversion.
		elsif falling_edge(FCK) then

			-- The state progression logic. The process starts
			-- when it sees ADCRQ xor ADCACK.
			if (state = 0) then
				if (ADCRQ xor ADCACK) then
					if ADCCAL or (adc_shift /= 7) then
						next_state := 1;
					else
						ADCACK <= not ADCACK;
						next_state := 0;
					end if;
				else
					next_state := 0;
				end if;
			elsif ((state = read_end) and (not ADCCAL))
				or ((state = calib_end) and ADCCAL) then
				next_state := 0;
				ADCACK <= not ADCACK;
			else
				next_state := state + 1;
			end if;
			
			-- By default, we do not shift the sample data.
			ADCSHSR <= false;
			
			-- Load a zero when moving out of state zero with
			-- the assertion of ADCRQ.
			if (state = 0) then
				ADCBIT <= '0';
				ADCSHSR <= (next_state = 1);
			end if;
			
			-- Load three more zeros into the sample data word.
			if (state >= 1) and (state <= 3) then
				ADCBIT <= '0';
				ADCSHSR <= true;
			end if;
				
			-- Read fourteen data bits.
			if (state >= 4) and (state <= 30)
				and ((state mod 2) = 0) then
				ADCBIT <= SDO;
				ADCSHSR <= true;
			end if;

			-- Programmable left shift, zero to four places, as selected
			-- by the adc_addr using a combinatorial multiplexer in the
			-- code below.
			if ((state = 32) and (adc_shift >= 1))
				or ((state = 34) and (adc_shift >= 2))
				or ((state = 36) and (adc_shift >= 3))
				or ((state = 38) and (adc_shift >= 4)) then
				ADCBIT <= '0';
				ADCSHSR <= true;
			end if;

			-- Shared SCK generation for normal and calibration reads.
			SCK <= to_std_logic(
				(state = 0)
				or (
					((state mod 2) = 1)
					and (state < 48)
					and (ADCCAL or (state < 36))
				)
			);

			-- Update the transmit-scatter shift register.
			if (state = 31) then
				transmit_shift(3) <=
					ADCBIT xor transmit_shift(0);
				transmit_shift(2) <=
					transmit_shift(3) xor transmit_shift(0);
				transmit_shift(1) <= transmit_shift(2);
				transmit_shift(0) <= transmit_shift(1);
			end if;

			-- Accumulator and sample-memory control.
			ADCADD <= to_std_logic((state = read_end - 2) and (not ADCCAL));
			ADCWRSM <= to_std_logic((state = read_end - 1) and (not ADCCAL));

			-- Assert the chip select line flag.
			ADCCS <= (state > 0) and (state < calib_end)
				and (ADCCAL or (state < read_end - 2));

			-- Assign new state value.
			state := next_state;
		end if;

		-- The X1-X4 shift multiplexer. We select one of the shift values
		-- using the adc_addr provided by the Telemetry Scheduler.
		with adc_addr(1 downto 0) select
			adc_shift <= x1_shift when x1_addr,
						 x2_shift when x2_addr,
						 x3_shift when x3_addr,
						 x4_shift when others;
		
		-- The ADC chip select bits, which are negative-true. We select
		-- the ADC using adc_addr.
		NADC1 <= to_std_logic(not (ADCCS and (adc_addr = x1_addr)));
		NADC2 <= to_std_logic(not (ADCCS and (adc_addr = x2_addr)));
		NADC3 <= to_std_logic(not (ADCCS and (adc_addr = x3_addr)));
		NADC4 <= to_std_logic(not (ADCCS and (adc_addr = x4_addr)));
	end process;

-- The Software Memory is a dual-port RAM that combines both
-- instruction and process memory into one for the use of 
-- the RMC5 microcontroller that provides the functions of
-- our Software Dispatcher. The memory is arranged as 
-- sixteen-bit words for instructions and eight-bit words 
-- for process. We dedicate the top 128 locations of
-- instruction memory, which are the top 256 locations of
-- the process memory, to act as process RAM. All lower
-- instruction locations are for program memory. We note,
-- however that it is possible to load programs into the
-- process RAM and run them, because the RMC5 program 
-- counter has access to the entire memory.
	Software_Memory : entity ROM
		port map (
			AddressA => prog_cntr(mem_addrA_len-1 downto 0),
			ClockA => ICK,
			ClockEnA => '1',
			DataInA => (others => '0'),
			ResetA => '0',
			WrA => '0',
			QA => mem_instr,
			AddressB => 
				(mem_addrB_len-1 downto 8 => '1') 
				& mcu_addr(7 downto 0),
			ClockB => not ICK,
			ClockEnB => '1',
			DataInB => mcu_data_out,
			ResetB => '0',
			WrB => RAMWR,
			QB => ram_data
		);
	prog_data <=
		mem_instr(mem_dataA_width-1 downto mem_dataA_width-mcu_opcode_len)
		& mem_instr(mcu_addr_len-1 downto 0);	
		
-- The Software Dispatcher is a microcontroller that performs several
-- tasks in response to flags set by the Telemetry Scheduler, Command
-- Receiver, and Power-Up processes. The MCU runs off the Processor 
-- Clock (PCK). Because PCK runs off the falling edges of FCK, a PCK 
-- rising edge will occur just after a FCK falling edge. When the 
-- dispatcher needs to control a process running off FCK, we use the 
-- PCK Strobe (PCKS) signal to gate the signal produced by the 
-- dispatcher so as to assert the signal for only one period of FCK.
	Software_Dispatcher : entity RMC5_MCU
		generic map (
			addr_len => mcu_addr_len,
			sp_len => mcu_sp_len,
			start_pc => 0,
			interrupt_pc => 1
		)
		port map (
			prog_cntr => prog_cntr,
			prog_data => prog_data,
			mcu_data_out => mcu_data_out,
			mcu_data_in => mcu_data_in,
			mcu_addr => mcu_addr,
			WDS => WDS,
			IRQ => IRQ,
			ISRV => ISRV,
			RESET => RESET,
			CK => PCK,
			CKEN => true
		);
	
-- Software Dispatcher Memory Management Unit.
	Dispatcher_MMU : process (all) is 
		variable full_addr : natural range 0 to (2**mcu_addr_len)-1;

	begin
		-- These signals develop after the CPU asserts a new address. 
		-- They will be ready before the next rising edge of PCK.
		full_addr := to_integer(unsigned(mcu_addr));
		
		-- By default, don't write to RAM.
		RAMWR <= '0';
		
		-- Combinatorial memory map, which serves all access except 
		-- for writing to control registers.
		mcu_data_in <= (others => '0');
		case full_addr is
		
		-- The constant-supplying address space takes the address lines
		-- and feeds them back into the data bus so as to provide a
		-- library of constants 0x00 to 0xFF by reading from the same
		-- locations within the constant block.
		when mmu_const_bot to mmu_const_top =>
			mcu_data_in <= mcu_addr(7 downto 0);
			
		-- This block of the address space is free for future use.
		when mmu_free_bot to mmu_free_top =>
			null;
			
		-- Read-Only Registers. We have four of these. Their addresses
		-- overlap with write-only registers, but not with one another.
		when mmu_ctrl_bot to mmu_ctrl_top =>
			case mcu_addr(1 downto 0) is
			
			-- Our command memory portal. We read from this location to 
			-- obtain the latest byte from the Command Processor. We use 
			-- canonical offset mmu_cmp.
			when "00" =>
				mcu_data_in <= cmd_in;
				
			-- The dispatch request bit register. Here we have bits that
			-- show the Software Dispatcher what tasks have been requested
			-- and are not yet complete. Some of these the Software Dispatcher
			-- will respond to by performing the task and later toggling an
			-- acknowlege flag. Others are tasks the Software Dispatcher
			-- itself has requested and their status is represented by one 
			-- of the bits. The TDRQ signal, for example, is toggled by the 
			-- Telemetry Scheduler to instruct the Software Dispatcher to 
			-- transmit pending messages. Canonical address mmu_drq.
			when "01" =>
				mcu_data_in(0) <= to_std_logic(TDRQ xor TDACK);
				mcu_data_in(1) <= to_std_logic(CMDRQ xor CMDACK);
				mcu_data_in(2) <= to_std_logic(SRRQ xor SRACK);
				mcu_data_in(4) <= to_std_logic(TXRQ xor TXACK);
				
			-- The status register provides information about the state of
			-- peripheral logic and memories. The bit assignments are
			-- consistent with the P3054P firmware. Canonical address mmu_sr.
			when "10" =>
				mcu_data_in(0) <= MCK; -- Millisecond Clock 1024 Hz.
				mcu_data_in(1) <= RCK; -- Reference Clock 32.768 kHz.
				mcu_data_in(2) <= to_std_logic(CMWR); -- Command Memory Write
				mcu_data_in(3) <= to_std_logic(CMRST); -- Command Memory Reset
				
			-- The I2C input shift register. This byte is filled by the
			-- SDA bits being shifted into it during I2C read access.
			-- Canonical address mmu_i2cin.
			when "11" =>
				mcu_data_in <= i2c_in;
				
			end case;
		
		-- The process RAM space is the top 256 bytes at the top of the
		-- process address space, where we can use the RMC5 index pointer.
		-- On write cycles we perform a synchronous write on the falling
		-- edge of ICK with Write Data Strobe (WDS).
		when mmu_ram_bot to mmu_ram_top =>
			mcu_data_in <= ram_data;
			RAMWR <= to_std_logic(WDS);
			
		when others =>
			null;
			
		end case;
		
		-- Control register write access memory map. Writes take place on 
		-- the rising edge of PCK. We use RESET to clear some registers and 
		-- signals, but not all.
		if (RESET = '1') then
			TDACK <= false;
			CMDACK <= false;
			SRACK <= false;
			TXRQ <= false;
			SDWRSM <= '0';
			SDRSTACC <= '0';
			SDLDSR <= false;
			SDADD <= '0';
			x1_shift <= 4;
			x2_shift <= 4;
			x3_shift <= 4;
			x4_shift <= 4;
			SDA <= 'Z';
			SCL <= '1';
			rf_calib <= default_rf_calib;
			fck_mask <= default_fck_mask;
			BOOT <= false;
			BOOTING <= true;
			MCULED <= '0';
			MCUMSR <= '0';
			MCUDC <= '0';
			MCUTP <= '1';
			IRQRST <= true;
			CMF <= false;
		elsif rising_edge(PCK) then
			SDWRSM <= '0';
			SDRSTACC <= '0';
			SDLDSR <= false;
			SDADD <= '0';
			IRQRST <= false;
			if (full_addr >= mmu_ctrl_bot) and (full_addr <= mmu_ctrl_top) then
			
				-- We are concerned here only with write-only registers, so we make our
				-- further activity contingent upon WDS asserted. Do not combine this 
				-- condition with the address restrictions above. For some reason, 
				-- combining the address restriction and WDS increases the code size
				-- by 16 LUTs. Furthermore, if we later introduce read-only control 
				-- registers with strobes, we will need to add a Read Data Strobe (RDS)
				-- section to this address restriction.
				if WDS then
				
					-- We select our I2C control registers with the top bit of our control
					-- address. Each of these registers provides a different drive state
					-- for the SDA and SCL pins. One instruction drives the top data bit
					-- onto SDA. Another shifts SDA into the I2C input register that
					-- we can read from a separate location. The behavior of each of the
					-- two bits and the shift register are determined by dedicated address
					-- bits. This use of address bits as control signals simplifies our 
					-- logic. See the canonical offset table for the assembler code 
					-- locations of the I2C control registers and the register individual
					-- functions.
					if (mcu_addr(7) = '1') then
						SCL <= mcu_addr(0);

						if (mcu_addr(2) = '1')
							or ((mcu_addr(1) = '1')
							and (mcu_data_out(7) = '1')) then
							SDA <= 'Z';
						else
							SDA <= '0';
						end if;

						if (mcu_addr(2) = '1')
							and (mcu_addr(0) = '1') then
							i2c_in(7 downto 1) <= i2c_in(6 downto 0);
							i2c_in(0) <= SDA;
						end if;

					-- Write-Only Register Group One. Selected whenever address bit 
					-- A4 is HI and bit A7 is LO.
					else
						if (mcu_addr(4) = '1') then
						
							-- The dispatch acknowledge and request bits. Canonical 
							-- offset mmu_dack.
							if (mcu_addr(0) = '1') then
								if (mcu_data_out(0) = '1') then
									TDACK <= TDRQ;
								end if;
								if (mcu_data_out(1) = '1') then
									CMDACK <= CMDRQ;
								end if;
								if (mcu_data_out(2) = '1') then
									SRACK <= SRRQ;
								end if;
								if (mcu_data_out(4) = '1') then
									TXRQ <= not TXRQ;
								end if;
								IRQRST <= (mcu_data_out(7) = '1');
							end if;
							
							-- The sample accumulator control register. Canonical
							-- offset mmu_sacc.
							if (mcu_addr(1) = '1') then
								SDRSTACC <= mcu_data_out(0);					
								SDWRSM <= mcu_data_out(1);
								SDADD <= mcu_data_out(2);
							end if;
							
							-- The command memory portal, write-only side. We use 
							-- bit zero to set the Command Memory Full flag, which 
							-- indicates to the Command Processor that it must 
							-- abandon command reception. Offset mmu_cmp.
							if (mcu_addr(2) = '1') then
								CMF <= (mcu_data_out(0) = '1');
							end if;
							
							-- The sample memory address register. Selects a sample
							-- memory location for accumulation and output. Canonical 
							-- offset mmu_saddr.
							if (mcu_addr(3) = '1') then
								sd_addr <= mcu_data_out(smem_addr_len-1 downto 0);
							end if;
						end if;

						-- Write-Only Register Group Two. Selected whenever address bit 
						-- A5 is HI and bit A7 is LO.
						if (mcu_addr(5) = '1') then
						
							-- The number of left-shifts the ADC Reader should apply to 
							-- incoming fourteen-bit ADC samples from X1 and X2 before 
							-- accumulation in the sample memory. The ADC calibration bit
							-- that calls for calibration of the ADCs. Canonical offset 
							-- mmu_sx1x2.
							if (mcu_addr(0) = '1') then
								x1_shift <= to_integer(unsigned(mcu_data_out(2 downto 0)));
								x2_shift <= to_integer(unsigned(mcu_data_out(5 downto 3)));
							end if;							
							
							-- The telemetry channel number register. Canonical offset 
							-- mmu_xch.
							if (mcu_addr(1) = '1') then
								td_chan <= to_integer(unsigned(mcu_data_out));
							end if;
							
							-- The radio-frequency calibration value. Will be written on
							-- boot with a value read from NVM. Canonical offset mmu_rfc.
							if (mcu_addr(2) = '1') then
								rf_calib <= to_integer(unsigned(mcu_data_out(4 downto 0)));
							end if;
							
							-- The fast clock calibration mask. Will be written on boot
							-- with a value read from NVM. Canonical offset mmu_fck.
							if (mcu_addr(3) = '1') then
								fck_mask <= mcu_data_out;
							end if;
						end if;

						-- Write-Only Register Group Three. Selected whenever address bit 
						-- A6 is HI and bit A7 is LO.
						if (mcu_addr(6) = '1') then
						
							-- The sample register load byte location. A byte written to
							-- this location will be shifted into the sample register.
							-- Canonical offset mmu_srlb.
							if (mcu_addr(0) = '1') then
								srlb_byte <= mcu_data_out;
								SDLDSR <= true;
							end if;
							
							-- Software-generated reset register. Writing to bit zero
							-- causes the BOOT to be asserted, which will cause RESET
							-- to be asserted. We also include in this location the
							-- microcontroller test point signal, which we can use for
							-- debugging the firmware. Canonical offset mmu_rst.
							if (mcu_addr(1) = '1') then
								BOOT <= (mcu_data_out(0) = '1');
								BOOTING <= (mcu_data_out(1) = '1');
								MCUTP <= mcu_data_out(7);
							end if;
							
							-- Amplifier control register. Sets AC/DC coupling and 
							-- closes impedance measurement switch with separate bits.
							-- Canonical offset mmu_sx3x4.
							if (mcu_addr(2) = '1') then
								x3_shift <= to_integer(unsigned(mcu_data_out(2 downto 0)));
								x4_shift <= to_integer(unsigned(mcu_data_out(5 downto 3)));
								MCUDC <= mcu_data_out(6);
								MCUMSR <= mcu_data_out(7);
							end if;		
							
							-- Indicator lamp control. Canonical offset mmu_led.
							if (mcu_addr(3) = '1') then
								MCULED <= mcu_data_out(0);
							end if;
						end if;
					end if;
				end if;
			end if;
		end if;
	end process;

-- The Message Transmitter starts when it sees TXRQ xor TXACK. It turns on
-- the radio-frequency oscillator and transmits the sixteen top bits at the
-- output of the sample memory on the telemetry channel number given by 
-- td_chan. The transmitter runs off TCK so as to produce the telemetry
-- protocol's required 5 MBPS transmission rate. Thus, FCK must be running
-- so as to provide TCK. Clock FCK will be running when TXRQ xor TXACK 
-- as well. When done, the transmitter sets TXACK equal to TXRQ.
	Message_Transmitter : process (all) is
		variable chan_num, set_num, completion_code : 
			natural range 0 to 15; -- set number for data
		constant num_sync_bits : natural := 11; -- Num synchronizing bits at start.
		constant num_id_bits : natural := 4; -- Number of ID bits.
		constant num_start_bits : natural := 1; -- Num zero start bits.
		constant num_stop_bits : natural := 2; -- For state machine termination only.
		constant num_data_bits : natural := 16; -- Number of ADC data bits.
		constant num_xmit_bits : natural := -- Number of transmission bit periods.
			num_sync_bits + num_start_bits + num_id_bits + num_data_bits + num_id_bits; 
		constant mt_idle : natural := 0; -- Idle state value.
		constant first_sync_bit : natural := 1; -- First transmit state.
		constant first_start_bit : natural := first_sync_bit + num_sync_bits;
		constant first_id_bit : natural := first_start_bit + num_start_bits;
		constant first_data_bit : natural := first_id_bit + num_id_bits;
		constant first_cc_bit : natural := first_data_bit + num_data_bits;
		constant mt_done : natural := -- Final state of sample transmit machine.
			num_xmit_bits + num_stop_bits; 
		variable chan_bits : nibble_type;
		variable cc_bits : nibble_type;
		variable state, next_state : natural range 0 to 63;
	begin
		-- The channel number, set number, and completion code are a function of the 
		-- device id and the channel offset, which we calculate here.
		chan_num := td_chan mod 16;
		set_num := td_chan / 16;
		completion_code := (15 - chan_num + set_num) mod 16;
		chan_bits := nibble_type(to_unsigned(chan_num,4));
		cc_bits := nibble_type(to_unsigned(completion_code,4));		
		-- Upon startup, we make sure we are in the idle state.
		if (RESET = '1') then 
			state := 0;
			TXACK <= false;
		elsif rising_edge(TCK) then
		
			-- The process starts when TXRQ and TXACK are unequal. We move
			-- through all subsequent states until we reach the final state,
			-- where we set TXACK equal to TXRQ and return to the idle state.
			case state is
				when mt_idle => 
					if (TXRQ xor TXACK) then
						next_state := 1;
					else
						next_state := 0;
					end if;
				
				when mt_done =>
					TXACK <= TXRQ;
					next_state := mt_idle;
				
				when others =>
					next_state := state + 1;
			end case;
		
			-- The data bit is the outgoing bit value for transmission of the sensor signal.
			TXB <= ((state >= 0) and (state < first_start_bit))
				or ((state = first_id_bit + 0) and (chan_bits(3) = '1'))
				or ((state = first_id_bit + 1) and (chan_bits(2) = '1'))
				or ((state = first_id_bit + 2) and (chan_bits(1) = '1'))
				or ((state = first_id_bit + 3) and (chan_bits(0) = '1'))
				or ((state = first_data_bit) and (smem_data(17) = '1'))
				or ((state = first_data_bit + 1) and (smem_data(16) = '1'))
				or ((state = first_data_bit + 2) and (smem_data(15) = '1'))
				or ((state = first_data_bit + 3) and (smem_data(14) = '1'))
				or ((state = first_data_bit + 4) and (smem_data(13) = '1'))
				or ((state = first_data_bit + 5) and (smem_data(12) = '1'))
				or ((state = first_data_bit + 6) and (smem_data(11) = '1'))
				or ((state = first_data_bit + 7) and (smem_data(10) = '1'))
				or ((state = first_data_bit + 8) and (smem_data(9) = '1'))
				or ((state = first_data_bit + 9) and (smem_data(8) = '1'))
				or ((state = first_data_bit + 10) and (smem_data(7) = '1'))
				or ((state = first_data_bit + 11) and (smem_data(6) = '1'))
				or ((state = first_data_bit + 12) and (smem_data(5) = '1'))
				or ((state = first_data_bit + 13) and (smem_data(4) = '1'))
				or ((state = first_data_bit + 14) and (smem_data(3) = '1'))
				or ((state = first_data_bit + 15) and (smem_data(2) = '1'))
				or ((state = first_cc_bit + 0) and (cc_bits(3) = '1'))
				or ((state = first_cc_bit + 1) and (cc_bits(2) = '1'))
				or ((state = first_cc_bit + 2) and (cc_bits(1) = '1'))
				or ((state = first_cc_bit + 3) and (cc_bits(0) = '1'));
				
			-- Assert the next state value.
			state := next_state;
		end if;
	end process;

-- With XEN we enable the VCO. We assert XEN whenever a transmission
-- request is pending, provided we are not receiving a command.
	XEN <= to_std_logic((not CMDRCV) and (TXRQ xor TXACK));
			
-- The Frequency Modulation process takes the transmit bit values provided by
-- the Message Transmitter, turns them into a sequence of rising and falling
-- edges so as to balance the ratio of HI and LO, and modulates the transmit DAC
-- output (xdac) between the HI and LO frequency values. These values are turned
-- into analog voltages on the TUNE input of the radio frequency oscillator, and
-- so modulate the frequency of the transmission.
	Frequency_Modulation : process (all) is
	begin
		if RESET = '1' then
			xdac <= (others => '0');
			FHI <= false;
			
		-- Frequency modulation runs off the 10-MHz FCK clock. This clock is
		-- synchronous with TCK. It presents a rising edge over 10 ns after 
		-- both the rising and falling edges of TCK. Thus, when we see a
		-- rising edge on FCK, the value of TCK and TXB are both established.
		elsif rising_edge(FCK) then
		
			-- When we are not transmitting RF power, we set the DAC output to
			-- zero so as to eliminate current consumption by the DAC resistors.
			if (TXRQ = TXACK) then
				xdac <= (others => '0');
				FHI <= false;
				
			-- If TXB is asserted, we want the modulation frequency to go from low
			-- to high on the falling edge of TCK. When TXB is unasserted, we want
			-- the modulation frequency to go from high to low on the falling edge of
			-- TCK.
			elsif (TXB xor (TCK = '1')) then
				xdac <= std_logic_vector(to_unsigned(rf_calib + frequency_step,5));
				FHI <= true;
			else
				xdac <= std_logic_vector(to_unsigned(rf_calib,5));
				FHI <= false;
			end if;
		end if;
	end process;
	
-- The Receive Power signal must be synchronized with the RCK clock.
	Synchronize_RP: process (all) is 
	begin
		if RESET = '1' then
			RPS <= false;
		elsif rising_edge(RCK) then
			RPS <= (RP = '1');
		end if;
	end process;
	
-- We detect a long enough burst of command power to initiate
-- command reception, and set the ICMD signal.
	Initiate_Command: process (all) is 
		constant endcount : natural := 2;
		variable counter : natural range 0 to 3;
	begin
		if (not RPS) then
			ICMD <= false;
			counter := 0;
		elsif rising_edge(MCK) then
			if (counter = endcount) then 
				counter := endcount;
				ICMD <= true;
			else 
				counter := counter + 1;
				ICMD <= false;
			end if;
		end if;
	end process;
	
-- We detect a long enough period without command power to 
-- terminate command reception, and set the TCMD signal.
	Terminate_Command: process (all) is 
		constant endcount : natural := 7;
		variable counter : natural range 0 to 7;
	begin
		if RPS then
			counter := 0;
			TCMD <= false;
		elsif rising_edge(MCK) then
			if (counter = endcount) then 
				counter := endcount;
				TCMD <= true;
			else 
				counter := counter + 1;
				TCMD <= false;
			end if;
		end if;
	end process;
	
-- The Receive Command (RCMD) signal indicates that a command is being 
-- received. We set RCMD when Initiate Command (ICMD) occurs, and we clear
-- RCMD when Terminate Command (TCMD) occurs.
	Receive_Command: process (all) is
	begin
		if RESET = '1' then
			RCMD <= false;
		elsif rising_edge(RCK) then
			if not RCMD then
				RCMD <= ICMD;
			else 
				RCMD <= not TCMD;
			end if;
		end if;
	end process;

-- We watch for a start bit and receive serial bytes when instructed
-- to do so by the Command Processor with the RBI signal. The command
-- bytes arrive at 8192 bps. We use RCK, which is 32.768 kHz to detect
-- the rising edge of a start bit and then sample the center of the
-- subsequent bits to obtain a byte.
	Byte_Receiver: process (all) is
		constant end_state : natural := 39;
		variable state, next_state : natural range 0 to end_state;
	begin
		if RESET = '1' then
			state := 0;
			RBD <= false;
		elsif rising_edge(RCK) then
			-- By default, go to the idle state.
			next_state := 0;
		
			-- Idle state, waiting for Receive Byte Initiate.
			if (state = 0) then
				if RBI and (not RPS) then 
					next_state := 1;
				else 
					next_state := 0;
				end if;
			end if;
			
			-- Wait for a start bit. If we wait long enough, we will see the 
			-- termination signal, in which case we abort and wait for not RPI.
			if (state = 1) then
				if TCMD then 
					next_state := end_state; 
				else 
					if RPS then 
						next_state := 2;
					else 
						next_state := 1; 
					end if;
				end if;
			end if;
			
			-- Once we have a start bit, we proceed through the eight bits of
			-- a command byte, each bit taking four states. The first bit occurs
			-- at state 7 and the stop bit at state 39.
			if (state >= 2) and (state <= 38) then 
				next_state := state + 1; 
			end if;

			-- In the end state, we assert Receive Byte Done and we wait for the 
			-- command processor to un-assert Receive Byte Initiate. When we see not 
			-- RBI, we return to the idle state and unassert RBD. When we see 
			-- Terminate Command (TCMD) we unassert RBD.
			if (state = end_state) then 
				if not RBI then 
					next_state := 0; 
				else 
					next_state := end_state; 
				end if;
			end if;
			RBD <= (state = end_state) and (not TCMD);
					
			-- The eight bits of the command are set every four states during
			-- the command reception.
			for i in 0 to 7 loop
				if (state = 35 - i * 4) then 
					if RPS then 
						cmd_in(i) <= '1'; 
					else 
						cmd_in(i) <= '0'; 
					end if;
				end if;
			end loop;
			
			-- We assert Command Bit Strobe (CBS) one RCK period before the best moment
			-- to sample each bit value.
			if (state = 34) or (state = 30) or (state = 26) or (state = 22) 
				or (state = 18) or (state = 14) or (state = 10) or (state = 6) then
				CBS <= true;
			else 
				CBS <= false;
			end if;
			
			-- The Byte Strobe signal indicates that we have a start bit and is 
			-- useful as a test point trigger. It provides a pulse of two RCK 
			-- periods.
			BYTS <= (state = 2) or (state = 3);	

			-- Assert the new state.
			state := next_state;
			
		end if;
	end process;

-- This process runs all the bits of a command through a sixteen-bit linear 
-- feedback shift register, with local name "crc" for "cyclic redundancy check". 
-- We preset crc to all ones. The final sixteen bits of every command are chosen 
-- so that they reset the crc register to all zeros. If crc is not zero at the 
-- end of a command, there was some error during reception. We use the Command
-- Bit Strobe (CBS) signal to clock crc, because CBS is asserted only when a command 
-- data bit is received, not when we receive a start or stop bit.
	Error_Check : process (all) is
		variable crc, next_crc : std_logic_vector(15 downto 0);
	begin
		if RESET = '1' then
			crc := (others => '1');
		elsif rising_edge(RCK) then
			if ICMD then
				-- When a new command transmission starts, we preload the cyclic redundancy
				-- check register to all ones.
				crc := (others => '1');
			else
				-- We use Command Bit Strobe (CBS) to clock each command bit into the CRC.
				-- The transmitter calculates the checksum with zeros in the last
				-- sixteen bits, reverses the order of these checksum bits, and sends
				-- them as the last two bytes of the actual transmission, instead of the
				-- zeros it used when it calculated its own checksum. These last sixteen
				-- bits, thus obtained, will reset the receiver CRC to zero, provided there
				-- has been no corruption of the data on the way.
				if CBS then
					for i in 0 to 9 loop next_crc(i) := crc(i+1); end loop;
					next_crc(10) := crc(11) xor crc(0);
					next_crc(11) := crc(12);
					next_crc(12) := crc(13) xor crc(0);
					next_crc(13) := crc(14) xor crc(0);
					next_crc(14) := crc(15);
					next_crc(15) := to_std_logic(RPS) xor crc(0);	
					crc := next_crc;
				end if;		
			end if;
		end if;
		
		-- The CRCERR flag tells us when the CRC is not zero. It will be zero when it
		-- has been reset by the two bytes of a correct checksum.
		CRCERR <= (crc /= x"0000");
	end process;

-- The Command Processor detects Inititiate Command (ICMD) and activates the Byte Receiver. 
-- It stores command bytes in the Command Memory until it detects Terminate Command (TCMD). 
-- The processor stores command bytes by calling upon the Software Dispatcher using its
-- Interrupt Request (IRQ). The dispatcher will immediately read the available byte and 
-- store the byte in its own internal memory. If, when TCMD is received, the checksum is
-- correct, the processor proceeds calls upon the Software Dispatcher to interpret and
-- execute the command using a toggle handshake CMDRQ and CMDACK. When the dispatcher is
-- done interpreting, it toggles CMDACK and the processor will return to its idle state,
-- ready for the next commmand to arrive.
	Command_Processor : process (all) is
		
		-- General-purpose state names for the Command Processor
		constant idle_s : natural := 0;
		constant receive_cmd_s : natural := 1;
		constant store_cmd_s : natural := 2;
		constant check_full_s : natural := 3;
		constant check_cmd_s : natural := 4;
		constant complete_s : natural := 5;
		
		-- Variables and constants for the Command Processor
		variable state, next_state : natural range 0 to 5;
		
	begin
		-- Interrupt request. The IRQ signal is set by the Command Processor when
		-- we have Command Write (CMWR). It is cleared by the Software Dispatcher
		-- using IRQRST. 
		if IRQRST then
			IRQ <= false;
		elsif falling_edge(RCK) then
			if CMWR or CMRST then
				IRQ <= true;
			end if;
		end if;
	
		-- Reset to the idle state on global RESET.
		if (RESET = '1') then
			state := idle_s;
			CMDRQ <= false;
			CMWR <= false;
			CMRST <= false;
			
		-- The Command Processor state machine runs off RCK, which allows 
		-- it to work with the Byte Receiver.
		elsif rising_edge(RCK) then
			next_state := idle_s;
			RBI <= false;
			CMWR <= false;
			CMRST <= false;
		
			-- Idle State.
			if (state = idle_s) then
				if ICMD then 
					next_state := receive_cmd_s; 
				else 
					next_state := idle_s;
				end if;
			end if;
			
			-- Receive a command byte. We assert RBI and wait for RBD. If we see 
			-- Terminate Command (TCMD), we move on. Note that the Byte Receiver 
			-- aborts on TCMD also.
			if (state = receive_cmd_s) then 
				if TCMD then 
					next_state := check_cmd_s;
				else 
					if RBD then 
						next_state := store_cmd_s;
					else 
						next_state := receive_cmd_s;
					end if;
				end if;
				RBI <= true;
			end if;
			
			-- Store the new command byte in the command memory. We assert 
			-- Command Memory Write (CMWR) for one clock cycle. On the 
			-- next falling edge of RCK, CMWR will cause IRQ to be set. The
			-- dispatcher will see CMWR and read cmd_in long before the 
			-- next command bits are received.
			if (state = store_cmd_s) then 
				next_state := check_full_s;
				CMWR <= true;
			end if;
			
			-- If the command memory is full, abandon this command, otheriwse
			-- wait for Receive Byte Done (RBD) to be unasserted before going
			-- on to wait for the next incoming byte. The Command Memory 
			-- Full (CMF) flag is set by the Software Dispatcher when it 
			-- responds to a CMWR interrupt. When we abandon our command, we 
			-- assert CMRST so that the Software Dispatcher will clear the CMF 
			-- flag.
			if (state = check_full_s) then
				if CMF then
					CMRST <= true;
					next_state := idle_s;
				elsif not RBD then
					next_state := receive_cmd_s;
				else
					next_state := check_full_s;
				end if;
			end if;		
			
			-- If the cyclic redundancy check fails, we abandon this command and 
			-- assert CMRST to generate a Software Dispatcher interrupt that will
			-- cause it to abandon and reset its command receiver.
			if (state = check_cmd_s) then
				if CRCERR then 
					CMRST <= true;
					next_state := idle_s;
				else 
					next_state := complete_s;
					CMDRQ <= not CMDRQ;
				end if;
			end if;

			-- We have a completed command in Software Dispatcher memory. We wait
			-- until the dispatcher has interpreted and executed the command 
			-- before returning to our rest state. We do not have to assert
			-- CMRST when we return to the idle state because the dispatcher will
			-- return to its idle state under its own volition.
			if (state = complete_s) then
				if (CMDRQ xor CMDACK) then
					next_state := complete_s;
				else
					next_state := idle_s;
				end if;
			end if;

			-- Advance the state variable.
			state := next_state;
		end if;
		
		CMDRCV <= (state > idle_s) and (state < complete_s);
	end process;
	
-- Here we combine our useful outputs LED, MSR, and DC with possible test signals
-- for debugging. In production versions of this code, these three signals will
-- be set exclusively by the MCU-resident Software Dispatcher. We also have one
-- dedicated test point, TP.
	Test_Points : process (all) is
	begin
		TP <= to_std_logic(FCKEN);
		LED <= MCULED;
		MSR <= MCUMSR;
		DC <= MCUDC;
	end process;
end behavior;