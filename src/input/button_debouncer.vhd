--------------------------------------------------------------------------------
-- Button Debouncer Module
-- CAD Project - Butterfly Escape
-- 
-- Debounces mechanical button inputs to prevent multiple triggers.
-- Supports both active-high and active-low buttons.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity button_debouncer is
    generic (
        -- Debounce time in clock cycles
        -- At 50MHz: 500000 = 10ms, at 25MHz: 250000 = 10ms
        DEBOUNCE_CYCLES : integer := 500000;
        
        -- Number of buttons to debounce
        NUM_BUTTONS     : integer := 4;
        
        -- Active level of input buttons ('0' for active-low, '1' for active-high)
        ACTIVE_LEVEL    : std_logic := '0'
    );
    port (
        clk           : in  std_logic;
        reset_n       : in  std_logic;
        
        -- Raw button inputs
        buttons_in    : in  std_logic_vector(NUM_BUTTONS-1 downto 0);
        
        -- Debounced button outputs (active high)
        buttons_out   : out std_logic_vector(NUM_BUTTONS-1 downto 0);
        
        -- Edge detection outputs
        buttons_rise  : out std_logic_vector(NUM_BUTTONS-1 downto 0);  -- Rising edge
        buttons_fall  : out std_logic_vector(NUM_BUTTONS-1 downto 0)   -- Falling edge
    );
end entity button_debouncer;

architecture rtl of button_debouncer is

    -- Counter width calculation
    function log2ceil(n : integer) return integer is
        variable result : integer := 0;
        variable value  : integer := n - 1;
    begin
        while value > 0 loop
            result := result + 1;
            value := value / 2;
        end loop;
        return result;
    end function;
    
    constant COUNTER_WIDTH : integer := log2ceil(DEBOUNCE_CYCLES + 1);
    
    -- Debounce counters for each button
    type counter_array_t is array (0 to NUM_BUTTONS-1) of unsigned(COUNTER_WIDTH-1 downto 0);
    signal counters : counter_array_t := (others => (others => '0'));
    
    -- Button state registers (initialized in reset)
    signal btn_sync1   : std_logic_vector(NUM_BUTTONS-1 downto 0);
    signal btn_sync2   : std_logic_vector(NUM_BUTTONS-1 downto 0);
    signal btn_stable  : std_logic_vector(NUM_BUTTONS-1 downto 0);
    signal btn_prev    : std_logic_vector(NUM_BUTTONS-1 downto 0);

begin

    ----------------------------------------------------------------------------
    -- Input Synchronization (2-stage for metastability)
    -- Note: Initialize to button-released state
    -- For active-low (ACTIVE_LEVEL='0'): released = '1'
    -- For active-high (ACTIVE_LEVEL='1'): released = '0'
    -- Using '1' as default (typical active-low boards like DE0-CV)
    ----------------------------------------------------------------------------
    process(clk, reset_n)
    begin
        if reset_n = '0' then
            btn_sync1 <= (others => '1');
            btn_sync2 <= (others => '1');
        elsif rising_edge(clk) then
            btn_sync1 <= buttons_in;
            btn_sync2 <= btn_sync1;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Debounce Logic for Each Button
    ----------------------------------------------------------------------------
    gen_debounce: for i in 0 to NUM_BUTTONS-1 generate
        process(clk, reset_n)
            variable btn_active : std_logic;
        begin
            if reset_n = '0' then
                counters(i) <= (others => '0');
                btn_stable(i) <= '0';
                btn_prev(i) <= '0';
                
            elsif rising_edge(clk) then
                btn_prev(i) <= btn_stable(i);
                
                -- Determine if button is pressed (convert to active-high logic)
                if ACTIVE_LEVEL = '0' then
                    btn_active := not btn_sync2(i);
                else
                    btn_active := btn_sync2(i);
                end if;
                
                -- Debounce state machine
                if btn_active /= btn_stable(i) then
                    -- Button changed, start/continue counting
                    if counters(i) >= DEBOUNCE_CYCLES then
                        -- Debounce period complete, accept new state
                        btn_stable(i) <= btn_active;
                        counters(i) <= (others => '0');
                    else
                        counters(i) <= counters(i) + 1;
                    end if;
                else
                    -- Button stable, reset counter
                    counters(i) <= (others => '0');
                end if;
            end if;
        end process;
    end generate;

    ----------------------------------------------------------------------------
    -- Edge Detection
    ----------------------------------------------------------------------------
    process(clk)
    begin
        if rising_edge(clk) then
            for i in 0 to NUM_BUTTONS-1 loop
                buttons_rise(i) <= btn_stable(i) and not btn_prev(i);
                buttons_fall(i) <= not btn_stable(i) and btn_prev(i);
            end loop;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Output Assignment
    ----------------------------------------------------------------------------
    buttons_out <= btn_stable;

end architecture rtl;
