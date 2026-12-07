-- DualTimer.vhd (VHDL)
-- two independent 16 bit timers for SCOMP
-- 1 ms resolution
-- both timers have one shot and loop modes
-- can also clear, pause and resume
-- keeps track of elapsed time
-- Sneha Narayan, Sanjushree Bastia, Shan Momin, Muge Zhang, and Zeyu Chen
-- ECE L05
-- 11/16/2026

-- I/O Register Map
-- Address      Register               Access
-- 0x70       A_remaining               R
-- 0x71        A_duration             R/W
-- 0x72        A_mode                 R/W
--0x73          A_state/control      R/W
--0x74       B_remaining               R
-- 0x75           B_duration           R/W
--0x76        B_mode                  R/W
-- 0x77           B_state/control        R/W
-- 0x78        Elapsed time            R
-- Write states:
-- 00 = Clear;   01 = Pause
-- 10 = Resume;  11 = Restart
-- 
    --Read states:
-- 00 = idle;   01 = Paused
-- 10 = running;  11 = done
-- Mode bit 0 selects one-shot (0) or loop (1)

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity DualTimer is
   Port (
       -- system clock and reset
       clk              : in    std_logic;
       resetn           : in    std_logic;
       -- scomp i/o interface
       io_addr          : in    std_logic_vector(10 downto 0);
       io_read          : in    std_logic;
       io_write         : in    std_logic;
       io_data          : inout std_logic_vector(15 downto 0)
   );
end DualTimer;

architecture Behavior of DualTimer is

   -- timer states:
   constant CLEAR : std_logic_vector(1 downto 0) := "00";
   constant PAUSE : std_logic_vector(1 downto 0) := "01";
   constant RUNNING : std_logic_vector(1 downto 0) := "10";
   constant DONE : std_logic_vector(1 downto 0) := "11";

   -- timer modes:
   constant ONE_SHOT : std_logic := '0';
   constant LOOP_MODE : std_logic := '1';

   --  clock divider:
   --  we use 10000 clock cycles for each ms tick
   constant CLOCK_DIVIDER : integer := 10000;
   --   counts up to the divider value then starts over
   signal divider_count : integer range 0 to CLOCK_DIVIDER-1 := 0;
   signal ms_tick : std_logic := '0';

   -- timer a registers:
   -- duration is the value we originally loaded
   signal A_duration : unsigned(15 downto 0) := (others => '0');
   --  remaining is what we have left while counting down
   signal A_remaining : unsigned(15 downto 0) := (others => '0');
   signal A_mode : std_logic := ONE_SHOT;
   signal A_state : std_logic_vector(1 downto 0) := CLEAR;

   -- timer b registers:
   signal B_duration : unsigned(15 downto 0) := (others => '0');
   signal B_remaining : unsigned(15 downto 0) := (others => '0');
   --  both timers start in one shot mode by default
   signal B_mode : std_logic := ONE_SHOT;
   signal B_state : std_logic_vector(1 downto 0) := CLEAR;

   --elapsed ms since reset
   --   elapsed keeps counting even if the timers are paused
   signal elapsed : unsigned(15 downto 0) := (others => '0');

   -- data sent back to scomp
   signal data_out : std_logic_vector(15 downto 0);


begin
   
   -- 10 mhz divided by 10000 gives us a tick every 1 ms
   process(clk, resetn)
   begin
       if resetn = '0' then
           divider_count <= 0;
           ms_tick <= '0';

       elsif rising_edge(clk) then
           --  send a tick once the divider reaches its limit
           if divider_count = CLOCK_DIVIDER - 1 then
               divider_count <= 0;
               ms_tick <= '1';
           else
               --keep counting until its time for the next tick
               divider_count <= divider_count + 1;
               ms_tick <= '0';
           end if;
       end if;
   end process;

   -- control both timers
   process(clk, resetn)
   begin

       if resetn = '0' then
           -- reset timer a
           A_duration  <= (others => '0');
           A_remaining <= (others => '0');
           A_mode      <= ONE_SHOT;
           A_state     <= CLEAR;
           --   reset timer b
           B_duration  <= (others => '0');
           B_remaining <= (others => '0');
           B_mode      <= ONE_SHOT;
           B_state     <= CLEAR;
           -- reset elapsed time
           elapsed <= (others => '0');

       elsif rising_edge(clk) then
          
           --check for writes from scomp
           if io_write = '1' then


               --  check which register scomp is writing to
               case io_addr is


                   --  load and start timer a
                   when "00001110001" =>
                       -- save the duration for when we need to reload
                       A_duration  <= unsigned(io_data);
                       A_remaining <= unsigned(io_data);

                   --  if we load 0 the timer is done
                       if unsigned(io_data) = 0 then
                           A_state <= DONE;
                       else
                           A_state <= RUNNING;
                       end if;


                   -- set timer a mode
                   when "00001110010" =>
                       --we only need the lowest bit to choose the mode
                       A_mode <= io_data(0);


                   --control timer a
                   when "00001110011" =>
                       case io_data(1 downto 0) is
                            
                            -- restart with the old duration
                            when "11" =>
                                if A_duration > 0 then
                                    A_remaining <= A_duration;
                                    A_state <= RUNNING;
                                end if;


                           -- clear the timer but keep the duration
                           when "00" =>
                               A_remaining <= (others => '0');
                               A_state <= CLEAR;


                           --only pause if the timer is running
                           when "01" =>
                               if A_state = RUNNING then
                                   A_state <= PAUSE;
                               end if;

                           -- resume from where we paused
                           when "10" =>
                               if A_state = PAUSE then
                                   A_state <= RUNNING;
                               end if;


                           when others =>
                               null;


                       end case;


                   --load and start timer b, same as a
                   when "00001110101" =>
                       B_duration  <= unsigned(io_data);
                       B_remaining <= unsigned(io_data);


                       --same thing as a, loading 0 puts b in the done state
                       if unsigned(io_data) = 0 then
                           B_state <= DONE;
                       else
                           B_state <= RUNNING;
                       end if;

                   -- set timer b mode
                   when "00001110110" =>
                       B_mode <= io_data(0);

                   --control timer b
                   when "00001110111" =>
                       case io_data(1 downto 0) is
                                                        
                            --restart b using the duration we already saved
                            when "11" =>
                                if B_duration > 0 then
                                    B_remaining <= B_duration;
                                    B_state <= RUNNING;
                                end if;

                           --clear the remaining time and set b to idle
                           when "00" =>
                               B_remaining <= (others => '0');
                               B_state <= CLEAR;


                           -- b keeps its remaining value when paused
                           when "01" =>
                               if B_state = RUNNING then
                                   B_state <= PAUSE;
                               end if;


                           --   continue counting from the value we paused at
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
           -- update the timers every ms
           if ms_tick = '1' then

               --   count ms since reset
               --   this counts even when we have a software write
               elapsed <= elapsed + 1;

               --   writes take priority over counting down
               -- if theres a write on the same tick we skip the countdown
               if io_write = '0' then

                   --  timer a countdown
                   if A_state = RUNNING then

                       --subtract 1 every ms while a is running
                       if A_remaining > 1 then
                           A_remaining <= A_remaining - 1;

                       else
                           --   if a is looping we use the original duration again
                           if A_mode = LOOP_MODE and A_duration > 0 then
                               A_remaining <= A_duration;               -- reload if in loop mode
                           else
                               --   a is done
                               A_remaining <= (others => '0');
                               A_state <= DONE;
                           end if;
                       end if;

                   end if;
                   --timer b countdown
                   if B_state = RUNNING then

                       --   b counts down the same way as a
                       if B_remaining > 1 then
                           B_remaining <= B_remaining - 1;

                       else
                           --b reloads itself without another write from scomp
                           if B_mode = LOOP_MODE and B_duration > 0 then
                               B_remaining <= B_duration;               -- reload if in loop mode
                           else
                               -- b is done
                               B_remaining <= (others => '0');
                               B_state <= DONE;
                           end if;
                       end if;
                   end if;
               end if;

           end if;
       end if;
   end process;

          
   --   read the register at the given address
   process(io_addr, A_remaining, A_duration, A_mode, A_state,
           B_remaining, B_duration, B_mode, B_state, elapsed)
   begin

       --   start at 0 before checking the address
       data_out <= (others => '0');

       case io_addr is

           -- timer a remaining time
           when "00001110000" =>
               data_out <= std_logic_vector(A_remaining);
           -- timer a duration
           when "00001110001" =>
               data_out <= std_logic_vector(A_duration);
           -- timer a mode
           when "00001110010" =>
               -- only the first bit is needed for the mode
               data_out(0) <= A_mode;
           -- timer a state
           when "00001110011" =>
               --  state is stored in the lower two bits
               data_out(1 downto 0) <= A_state;


           --  timer b remaining time
           when "00001110100" =>
               data_out <= std_logic_vector(B_remaining);
           --timer b duration
           when "00001110101" =>
               data_out <= std_logic_vector(B_duration);
           -- timer b mode
           when "00001110110" =>
               data_out(0) <= B_mode;
           --   timer b state
           when "00001110111" =>
               data_out(1 downto 0) <= B_state;


           --elapsed time
           when "00001111000" =>
               -- we can read this to get the time between events
               data_out <= std_logic_vector(elapsed);


           when others =>
               data_out <= (others => '0');


       end case;
   end process;

   --   only drive the bus when reading our registers
   -- addresses 0x70 to 0x78
   io_data <= data_out when (io_read = '1' and io_addr(10 downto 4) = "0000111" and unsigned(io_addr(3 downto 0)) <= 8)
                        
                        -- otherwise keep the bus at high impedance
                        else (others => 'Z');

end Behavior;
