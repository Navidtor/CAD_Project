--------------------------------------------------------------------------------
-- Clock Divider Module
-- CAD Project - Butterfly Escape
-- 
-- Generates various clock enables from the main system clock.
-- Used for VGA pixel clock, game tick, and animation timing.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity clock_divider is
    generic (
        -- Input clock frequency in Hz
        CLK_IN_FREQ  : integer := 24000000;  -- 24 MHz (PosedgeOne board)
        
        -- VGA pixel clock frequency (25.175 MHz, we use 25 MHz)
        VGA_CLK_FREQ : integer := 25000000;
        
        -- Game tick frequency (60 Hz, matches VGA refresh)
        GAME_TICK_FREQ : integer := 60
    );
    port (
        clk         : in  std_logic;
        reset_n     : in  std_logic;
        
        -- Clock enable outputs
        vga_clk_en  : out std_logic;  -- 25 MHz enable (toggles at VGA rate)
        game_tick   : out std_logic;  -- 60 Hz game update tick
        anim_tick   : out std_logic;  -- Animation tick (slower than game)
        slow_tick   : out std_logic   -- Slow tick for blinking, etc (1 Hz)
    );
end entity clock_divider;

architecture rtl of clock_divider is

    -- Counter for VGA clock (divide by 2 for 25 MHz from 50 MHz)
    signal vga_counter : unsigned(0 downto 0) := (others => '0');
    constant VGA_DIV   : integer := CLK_IN_FREQ / VGA_CLK_FREQ;
    
    -- Counter for game tick (divide to get 60 Hz)
    signal game_counter : unsigned(19 downto 0) := (others => '0');
    constant GAME_DIV   : integer := CLK_IN_FREQ / GAME_TICK_FREQ;
    
    -- Counter for animation tick (30 Hz for smoother animations)
    signal anim_counter : unsigned(20 downto 0) := (others => '0');
    constant ANIM_DIV   : integer := CLK_IN_FREQ / 30;
    
    -- Counter for slow tick (1 Hz for status blink)
    signal slow_counter : unsigned(25 downto 0) := (others => '0');
    constant SLOW_DIV   : integer := CLK_IN_FREQ;

begin

    ----------------------------------------------------------------------------
    -- VGA Clock Enable (25 MHz from 50 MHz)
    ----------------------------------------------------------------------------
    process(clk, reset_n)
    begin
        if reset_n = '0' then
            vga_counter <= (others => '0');
            vga_clk_en <= '0';
        elsif rising_edge(clk) then
            if VGA_DIV <= 1 then
                vga_clk_en <= '1';  -- No division needed
            elsif vga_counter >= VGA_DIV - 1 then
                vga_counter <= (others => '0');
                vga_clk_en <= '1';
            else
                vga_counter <= vga_counter + 1;
                vga_clk_en <= '0';
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Game Tick (60 Hz)
    ----------------------------------------------------------------------------
    process(clk, reset_n)
    begin
        if reset_n = '0' then
            game_counter <= (others => '0');
            game_tick <= '0';
        elsif rising_edge(clk) then
            if game_counter >= GAME_DIV - 1 then
                game_counter <= (others => '0');
                game_tick <= '1';
            else
                game_counter <= game_counter + 1;
                game_tick <= '0';
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Animation Tick (30 Hz)
    ----------------------------------------------------------------------------
    process(clk, reset_n)
    begin
        if reset_n = '0' then
            anim_counter <= (others => '0');
            anim_tick <= '0';
        elsif rising_edge(clk) then
            if anim_counter >= ANIM_DIV - 1 then
                anim_counter <= (others => '0');
                anim_tick <= '1';
            else
                anim_counter <= anim_counter + 1;
                anim_tick <= '0';
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Slow Tick (1 Hz)
    ----------------------------------------------------------------------------
    process(clk, reset_n)
    begin
        if reset_n = '0' then
            slow_counter <= (others => '0');
            slow_tick <= '0';
        elsif rising_edge(clk) then
            if slow_counter >= SLOW_DIV - 1 then
                slow_counter <= (others => '0');
                slow_tick <= '1';
            else
                slow_counter <= slow_counter + 1;
                slow_tick <= '0';
            end if;
        end if;
    end process;

end architecture rtl;
