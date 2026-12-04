-- DualTimer.vhd (VHDL)
-- This code implements two independent programmable 16-bit countdown timers 
-- for the SCOMP computer with 1ms precision.
--  Each timer supports one-shot and loop modes,
-- as well as clear, pause, and resume functionality.
-- Also tracks elapsed time as needed.
-- Sneha Narayan, Sanjushree Bastia, Shan Momin, Muge Zhang, and Zeyu Chen
-- ECE L05
-- 11/16/2026

-- I/O Register Map
-- Address      Register               Access
-- 0x70         A_remaining            R
-- 0x71         A_duration             R/W
-- 0x72         A_mode                 R/W
-- 0x73         A_state/control        R/W
-- 0x74         B_remaining            R
-- 0x75         B_duration             R/W
-- 0x76         B_mode                 R/W
-- 0x77         B_state/control        R/W
-- 0x78         Elapsed time           R
-- Write states:
-- 00 = Clear;   01 = Pause
-- 10 = Resume;  11 = Restart
-- Read states:
-- 00 = idle;   01 = Paused
-- 10 = running;  11 = done
-- Mode bit 0 selects one-shot (0) or loop (1)

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity DualTimer is
   Port (
       -- System clock and reset
       clk              : in    std_logic;
       resetn           : in    std_logic;
       -- SCOMP I/O interface
       io_addr          : in    std_logic_vector(10 downto 0);
       io_read          : in    std_logic;
       io_write         : in    std_logic;
       io_data          : inout std_logic_vector(15 downto 0)
   );
end DualTimer;

architecture Behavior of DualTimer is

   -- Timer states:
   constant CLEAR   : std_logic_vector(1 downto 0) := "00";
   constant PAUSE  : std_logic_vector(1 downto 0) := "01";
   constant RUNNING : std_logic_vector(1 downto 0) := "10";
   constant DONE    : std_logic_vector(1 downto 0) := "11";

   -- Timer modes:
   constant ONE_SHOT : std_logic := '0';
   constant LOOP_MODE : std_logic := '1';

   -- Clock divider:
   constant CLOCK_DIVIDER : integer := 10000;
   signal divider_count : integer range 0 to CLOCK_DIVIDER-1 := 0;
   signal ms_tick       : std_logic := '0';

   -- Timer A registers:
   signal A_duration  : unsigned(15 downto 0) := (others => '0');
   signal A_remaining : unsigned(15 downto 0) := (others => '0');
   signal A_mode       : std_logic := ONE_SHOT;
   signal A_state      : std_logic_vector(1 downto 0) := CLEAR;

   -- Timer B registers:
   signal B_duration  : unsigned(15 downto 0) := (others => '0');
   signal B_remaining : unsigned(15 downto 0) := (others => '0');
   signal B_mode       : std_logic := ONE_SHOT;
   signal B_state      : std_logic_vector(1 downto 0) := CLEAR;

   -- Elapsed time register, milliseconds since reset
   signal elapsed : unsigned(15 downto 0) := (others => '0');

   -- Signal for SCOMP data bus output
   signal data_out : std_logic_vector(15 downto 0);


begin
   
   -- Generate a 1 ms timer tick : 10 MHz / 10000 = 1000 Hz
   process(clk, resetn)
   begin
       if resetn = '0' then
           divider_count <= 0;
           ms_tick <= '0';

       elsif rising_edge(clk) then
           if divider_count = CLOCK_DIVIDER - 1 then
               divider_count <= 0;
               ms_tick <= '1';
           else
               divider_count <= divider_count + 1;
               ms_tick <= '0';
           end if;
       end if;
   end process;

   -- Controlling both timers
   process(clk, resetn)
   begin

       if resetn = '0' then
           -- Reset Timer A
           A_duration  <= (others => '0');
           A_remaining <= (others => '0');
           A_mode      <= ONE_SHOT;
           A_state     <= CLEAR;
           -- Reset Timer B
           B_duration  <= (others => '0');
           B_remaining <= (others => '0');
           B_mode      <= ONE_SHOT;
           B_state     <= CLEAR;
           -- Reset elapsed time
           elapsed <= (others => '0');

       elsif rising_edge(clk) then
          
           -- Handle software write operations
           if io_write = '1' then


               case io_addr is


                   -- Set Timer A duration and start Timer A
                   when "00001110001" =>
                       A_duration  <= unsigned(io_data);
                       A_remaining <= unsigned(io_data);

                   -- Loading zero ends the countdown immediately
                       if unsigned(io_data) = 0 then
                           A_state <= DONE;
                       else
                           A_state <= RUNNING;
                       end if;


                   -- Set Timer A mode
                   when "00001110010" =>
                       A_mode <= io_data(0);


                   -- Control Timer A
                   when "00001110011" =>
                       case io_data(1 downto 0) is
                            
                            -- Restart will use the old duration
                            when "11" =>
                                if A_duration > 0 then
                                    A_remaining <= A_duration;
                                    A_state <= RUNNING;
                                end if;


                           when "00" =>
                               A_remaining <= (others => '0');
                               A_state <= CLEAR;


                           when "01" =>
                               if A_state = RUNNING then
                                   A_state <= PAUSE;
                               end if;

                           -- Resume will use the remaining time before the pause
                           when "10" =>
                               if A_state = PAUSE then
                                   A_state <= RUNNING;
                               end if;


                           when others =>
                               null;


                       end case;


                   -- Set Timer B duration and start Timer B, all the rules inherited from Timer A
                   when "00001110101" =>
                       B_duration  <= unsigned(io_data);
                       B_remaining <= unsigned(io_data);


                       if unsigned(io_data) = 0 then
                           B_state <= DONE;
                       else
                           B_state <= RUNNING;
                       end if;

                   -- Set Timer B mode
                   when "00001110110" =>
                       B_mode <= io_data(0);

                   -- Control Timer B
                   when "00001110111" =>
                       case io_data(1 downto 0) is
                                                        
                            when "11" =>
                                if B_duration > 0 then
                                    B_remaining <= B_duration;
                                    B_state <= RUNNING;
                                end if;

                           when "00" =>
                               B_remaining <= (others => '0');
                               B_state <= CLEAR;


                           when "01" =>
                               if B_state = RUNNING then
                                   B_state <= PAUSE;
                               end if;


                           when "10" =>
                               if B_state = PAUSE then
                                   B_state <= RUNNING;
                               end if;


                           when others =>
                               null;
                       end case;
                   when others =>
                       null;
               end case;
           end if;
           -- Update elapsed time and timer countdowns every millisecond
           if ms_tick = '1' then

               -- Count elapsed milliseconds since reset
               elapsed <= elapsed + 1;

               -- Software writes take priority over timer countdowns
               if io_write = '0' then

                   -- Timer A countdown
                   if A_state = RUNNING then

                       if A_remaining > 1 then
                           A_remaining <= A_remaining - 1;

                       else
                           if A_mode = LOOP_MODE and A_duration > 0 then
                               A_remaining <= A_duration;               -- Reload duration when looping
                           else
                               -- Timer A has completed
                               A_remaining <= (others => '0');
                               A_state <= DONE;
                           end if;
                       end if;

                   end if;
                   -- Timer B countdown
                   if B_state = RUNNING then

                       if B_remaining > 1 then
                           B_remaining <= B_remaining - 1;

                       else
                           if B_mode = LOOP_MODE and B_duration > 0 then
                               B_remaining <= B_duration;               -- Reload duration when looping
                           else
                               -- Timer B has completed
                               B_remaining <= (others => '0');
                               B_state <= DONE;
                           end if;
                       end if;
                   end if;
               end if;
           end if;
       end if;
   end process;

          
   -- Select register output based on SCOMP I/O address
   process(io_addr, A_remaining, A_duration, A_mode, A_state,
           B_remaining, B_duration, B_mode, B_state, elapsed)
   begin

       data_out <= (others => '0');

       case io_addr is

           -- Timer A remaining time
           when "00001110000" =>
               data_out <= std_logic_vector(A_remaining);
           -- Timer A duration
           when "00001110001" =>
               data_out <= std_logic_vector(A_duration);
           -- Timer A mode
           when "00001110010" =>
               data_out(0) <= A_mode;
           -- Timer A state
           when "00001110011" =>
               data_out(1 downto 0) <= A_state;


           -- Timer B remaining time
           when "00001110100" =>
               data_out <= std_logic_vector(B_remaining);
           -- Timer B duration
           when "00001110101" =>
               data_out <= std_logic_vector(B_duration);
           -- Timer B mode
           when "00001110110" =>
               data_out(0) <= B_mode;
           -- Timer B state
           when "00001110111" =>
               data_out(1 downto 0) <= B_state;


           -- Elapsed time
           when "00001111000" =>
               data_out <= std_logic_vector(elapsed);


           when others =>
               data_out <= (others => '0');


       end case;
   end process;

   -- Drive SCOMP data bus during read operations, 
   -- Only drive the shared bus for addresses from 0x70 through 0x78.
   io_data <= data_out when (io_read = '1' and io_addr(10 downto 4) = "0000111" and unsigned(io_addr(3 downto 0)) <= 8)
                        
                        else (others => 'Z');

end Behavior;
