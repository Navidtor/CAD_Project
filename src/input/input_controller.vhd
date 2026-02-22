--------------------------------------------------------------------------------
-- Input Controller Module
-- CAD Project - Butterfly Escape
-- 
-- Handles all user input including buttons and switches.
-- Provides unified interface for game controls.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity input_controller is
    generic (
        -- Clock frequency for debounce timing
        CLK_FREQ_HZ : integer := 50000000  -- 50 MHz default
    );
    port (
        clk         : in  std_logic;
        reset_n     : in  std_logic;
        
        -- Raw inputs from FPGA board (directly from pins)
        -- KEY buttons (active low on Altera DE0-CV)
        key         : in  std_logic_vector(3 downto 0);
        
        -- Switches
        sw          : in  std_logic_vector(9 downto 0);
        
        -- Debounced and processed outputs
        btn_left    : out std_logic;  -- Rotate shooter left (CCW)
        btn_right   : out std_logic;  -- Rotate shooter right (CW)
        btn_fire    : out std_logic;  -- Fire ball
        btn_swap    : out std_logic;  -- Swap current/next ball
        btn_start   : out std_logic;  -- Start game
        
        -- Edge-triggered outputs (active for one clock)
        fire_pulse  : out std_logic;
        swap_pulse  : out std_logic;
        start_pulse : out std_logic;
        
        -- Switch states
        use_random_path : out std_logic;  -- SW[0]: Use random path generation
        game_speed      : out std_logic_vector(1 downto 0);  -- SW[2:1]: Speed setting
        debug_mode      : out std_logic   -- SW[9]: Debug display
    );
end entity input_controller;

architecture rtl of input_controller is

    -- Debounce cycles calculation (10ms debounce time)
    constant DEBOUNCE_MS     : integer := 10;
    constant DEBOUNCE_CYCLES : integer := CLK_FREQ_HZ / 1000 * DEBOUNCE_MS;
    
    -- Debounced button signals
    signal keys_debounced : std_logic_vector(3 downto 0);
    signal keys_rise      : std_logic_vector(3 downto 0);
    signal keys_fall      : std_logic_vector(3 downto 0);
    
    -- Button mapping for PosedgeOne + LogiX1:
    -- KEY[0] = Reset (handled at top level, not used for gameplay here)
    -- KEY[1] = Start / Fire
    -- KEY[2] = Left
    -- KEY[3] = Right
    
    -- Switch synchronization
    signal sw_sync1 : std_logic_vector(9 downto 0) := (others => '0');
    signal sw_sync2 : std_logic_vector(9 downto 0) := (others => '0');

begin

    ----------------------------------------------------------------------------
    -- Button Debouncer Instance (direct entity instantiation for ISE compatibility)
    ----------------------------------------------------------------------------
    debounce_inst : entity work.button_debouncer
        generic map (
            DEBOUNCE_CYCLES => DEBOUNCE_CYCLES,
            NUM_BUTTONS     => 4,
            ACTIVE_LEVEL    => '0'  -- Active low for Altera
        )
        port map (
            clk           => clk,
            reset_n       => reset_n,
            buttons_in    => key,
            buttons_out   => keys_debounced,
            buttons_rise  => keys_rise,
            buttons_fall  => keys_fall
        );

    ----------------------------------------------------------------------------
    -- Switch Synchronization
    ----------------------------------------------------------------------------
    process(clk, reset_n)
    begin
        if reset_n = '0' then
            sw_sync1 <= (others => '0');
            sw_sync2 <= (others => '0');
        elsif rising_edge(clk) then
            sw_sync1 <= sw;
            sw_sync2 <= sw_sync1;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Output Mapping
    ----------------------------------------------------------------------------
    
    -- Button outputs (directly expose debounced state for level-sensitive use)
    -- KEY[0] is dedicated reset on this board, so fire is mapped to KEY[1].
    -- Swap is disabled to avoid fire/swap conflicts on the same button.
    btn_fire  <= keys_debounced(1);
    btn_swap  <= '0';
    btn_start <= keys_debounced(1);  -- Same button for start and fire
    btn_left  <= keys_debounced(2);
    btn_right <= keys_debounced(3);
    
    -- Edge-triggered outputs (for single-action events)
    fire_pulse  <= keys_rise(1);
    swap_pulse  <= '0';
    start_pulse <= keys_rise(1);
    
    -- Switch mappings
    use_random_path <= sw_sync2(0);
    game_speed      <= sw_sync2(2 downto 1);
    debug_mode      <= sw_sync2(9);

end architecture rtl;
