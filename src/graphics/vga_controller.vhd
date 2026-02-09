--------------------------------------------------------------------------------
-- VGA Controller Module
-- CAD Project - Butterfly Escape
-- 
-- Generates VGA timing signals for 640x480 @ 60Hz display
-- Provides pixel coordinates for the rendering pipeline
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.butterfly_escape_pkg.all;

entity vga_controller is
    port (
        clk         : in  std_logic;  -- System clock (50 MHz)
        reset_n     : in  std_logic;  -- Active low reset
        
        -- VGA output signals
        hsync       : out std_logic;
        vsync       : out std_logic;
        
        -- Pixel position (active display area)
        pixel_x     : out unsigned(9 downto 0);  -- 0-639
        pixel_y     : out unsigned(8 downto 0);  -- 0-479
        
        -- Control signals
        display_on  : out std_logic;  -- High when in active display area
        frame_tick  : out std_logic   -- Pulse at start of each frame
    );
end entity vga_controller;

architecture rtl of vga_controller is
    -- Horizontal counter (0 to 799)
    signal h_count : unsigned(9 downto 0) := (others => '0');
    -- Vertical counter (0 to 524)
    signal v_count : unsigned(9 downto 0) := (others => '0');
    
    -- Internal signals
    signal h_sync_reg : std_logic := '1';
    signal v_sync_reg : std_logic := '1';
    signal display_en : std_logic := '0';
    
    -- Clock divider for 25 MHz pixel clock from 50 MHz system clock
    signal clk_div : std_logic := '0';
    
begin

    ----------------------------------------------------------------------------
    -- Horizontal and Vertical Counters
    -- Uses internal clock divider to generate 25 MHz pixel clock timing
    -- from 50 MHz system clock
    ----------------------------------------------------------------------------
    process(clk, reset_n)
    begin
        if reset_n = '0' then
            h_count <= (others => '0');
            v_count <= (others => '0');
            clk_div <= '0';
        elsif rising_edge(clk) then
            -- Toggle clock divider (50 MHz -> 25 MHz)
            clk_div <= not clk_div;
            
            -- Only update counters on pixel clock edge (every other system clock)
            if clk_div = '1' then
                -- Horizontal counter
                if h_count = VGA_H_TOTAL - 1 then
                    h_count <= (others => '0');
                    
                    -- Vertical counter
                    if v_count = VGA_V_TOTAL - 1 then
                        v_count <= (others => '0');
                    else
                        v_count <= v_count + 1;
                    end if;
                else
                    h_count <= h_count + 1;
                end if;
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Sync Signal Generation
    -- HSYNC: Active low during horizontal sync period
    -- VSYNC: Active low during vertical sync period
    ----------------------------------------------------------------------------
    process(clk, reset_n)
    begin
        if reset_n = '0' then
            h_sync_reg <= '1';
            v_sync_reg <= '1';
        elsif rising_edge(clk) then
            -- Horizontal sync (active during sync period after front porch)
            if h_count >= (VGA_H_DISPLAY + VGA_H_FRONT) and 
               h_count < (VGA_H_DISPLAY + VGA_H_FRONT + VGA_H_SYNC) then
                h_sync_reg <= '0';
            else
                h_sync_reg <= '1';
            end if;
            
            -- Vertical sync
            if v_count >= (VGA_V_DISPLAY + VGA_V_FRONT) and 
               v_count < (VGA_V_DISPLAY + VGA_V_FRONT + VGA_V_SYNC) then
                v_sync_reg <= '0';
            else
                v_sync_reg <= '1';
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Display Enable and Pixel Coordinates
    ----------------------------------------------------------------------------
    process(clk, reset_n)
    begin
        if reset_n = '0' then
            display_en <= '0';
        elsif rising_edge(clk) then
            -- Display is active only during visible area
            if h_count < VGA_H_DISPLAY and v_count < VGA_V_DISPLAY then
                display_en <= '1';
            else
                display_en <= '0';
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Frame Tick Generation
    -- Single pulse at the beginning of each frame (vertical blank start)
    ----------------------------------------------------------------------------
    process(clk, reset_n)
        variable prev_vsync : std_logic := '1';
    begin
        if reset_n = '0' then
            prev_vsync := '1';
        elsif rising_edge(clk) then
            -- Detect rising edge of vsync (end of active display)
            if h_count = 0 and v_count = VGA_V_DISPLAY then
                frame_tick <= '1';
            else
                frame_tick <= '0';
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Output Assignments
    ----------------------------------------------------------------------------
    hsync      <= h_sync_reg;
    vsync      <= v_sync_reg;
    display_on <= display_en;
    
    -- Pixel coordinates (clamped to display area)
    pixel_x <= h_count when h_count < VGA_H_DISPLAY else (others => '0');
    pixel_y <= v_count(8 downto 0) when v_count < VGA_V_DISPLAY else (others => '0');

end architecture rtl;
