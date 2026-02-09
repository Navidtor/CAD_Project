--------------------------------------------------------------------------------
-- Butterfly Escape - Extended Test Bench
-- CAD Project - University of Guilan
-- 
-- Extended testbench with comprehensive test scenarios for ISE 14.7 and
-- hardware validation.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.butterfly_escape_pkg.all;

entity tb_butterfly_escape_extended is
end entity tb_butterfly_escape_extended;

architecture sim of tb_butterfly_escape_extended is

    -- Clock period (24 MHz = 41.667 ns for PosedgeOne board)
    constant CLK_PERIOD : time := 41.667 ns;
    
    -- Signals
    signal clk      : std_logic := '0';
    signal key      : std_logic_vector(3 downto 0) := "1111";  -- All released (active low)
    signal sw       : std_logic_vector(9 downto 0) := (others => '0');
    
    signal vga_r    : std_logic_vector(3 downto 0);
    signal vga_g    : std_logic_vector(3 downto 0);
    signal vga_b    : std_logic_vector(3 downto 0);
    signal vga_hs   : std_logic;
    signal vga_vs   : std_logic;
    
    signal hex0     : std_logic_vector(6 downto 0);
    signal hex1     : std_logic_vector(6 downto 0);
    signal hex2     : std_logic_vector(6 downto 0);
    signal hex3     : std_logic_vector(6 downto 0);
    signal hex4     : std_logic_vector(6 downto 0);
    signal hex5     : std_logic_vector(6 downto 0);
    
    signal ledr     : std_logic_vector(9 downto 0);
    
    -- Simulation control
    signal sim_done : boolean := false;
    
    -- Test counters
    signal test_num : integer := 0;
    signal errors   : integer := 0;
    
    -- VGA timing verification
    signal hsync_count : integer := 0;
    signal vsync_count : integer := 0;
    signal prev_hs : std_logic := '1';
    signal prev_vs : std_logic := '1';

begin

    ----------------------------------------------------------------------------
    -- Device Under Test
    ----------------------------------------------------------------------------
    dut : entity work.butterfly_escape_top
        generic map (
            STUDENT_ID1 => x"41",
            STUDENT_ID2 => x"42"
        )
        port map (
            CLOCK_50    => clk,
            KEY         => key,
            SW          => sw,
            VGA_R       => vga_r,
            VGA_G       => vga_g,
            VGA_B       => vga_b,
            VGA_HS      => vga_hs,
            VGA_VS      => vga_vs,
            HEX0        => hex0,
            HEX1        => hex1,
            HEX2        => hex2,
            HEX3        => hex3,
            HEX4        => hex4,
            HEX5        => hex5,
            LEDR        => ledr
        );

    ----------------------------------------------------------------------------
    -- Clock Generation
    ----------------------------------------------------------------------------
    clk_gen : process
    begin
        while not sim_done loop
            clk <= '0';
            wait for CLK_PERIOD / 2;
            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process;
    
    ----------------------------------------------------------------------------
    -- VGA Timing Monitor
    ----------------------------------------------------------------------------
    vga_timing_monitor : process(clk)
    begin
        if rising_edge(clk) then
            prev_hs <= vga_hs;
            prev_vs <= vga_vs;
            
            -- Count HSYNC falling edges
            if vga_hs = '0' and prev_hs = '1' then
                hsync_count <= hsync_count + 1;
            end if;
            
            -- Count VSYNC falling edges
            if vga_vs = '0' and prev_vs = '1' then
                vsync_count <= vsync_count + 1;
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Main Test Process
    ----------------------------------------------------------------------------
    stim : process
        -- Procedure to press a button (active low)
        procedure press_button(idx : integer; duration : time := 50 ms) is
        begin
            key(idx) <= '0';
            wait for duration;
            key(idx) <= '1';
            wait for 10 ms;
        end procedure;
        
        -- Procedure to wait for N frames (approximately)
        procedure wait_frames(n : integer) is
        begin
            wait for n * 16667 us;  -- ~16.67 ms per frame
        end procedure;
        
        -- Procedure to check assertion
        procedure check(condition : boolean; msg : string) is
        begin
            if not condition then
                report "TEST FAILED: " & msg severity error;
                errors <= errors + 1;
            else
                report "TEST PASSED: " & msg severity note;
            end if;
        end procedure;
        
    begin
        report "========================================" severity note;
        report "Starting Extended Testbench" severity note;
        report "========================================" severity note;
        
        -- ==========================================
        -- TEST 1: Power-on Reset
        -- ==========================================
        test_num <= 1;
        report "TEST 1: Power-on Reset" severity note;
        
        -- Hold reset
        key(0) <= '0';
        wait for 100 us;
        key(0) <= '1';
        wait for 100 us;
        
        -- Verify initial state
        check(ledr(7) = '0', "Game should be inactive after reset");
        check(ledr(8) = '0', "Win LED should be off");
        check(ledr(9) = '0', "Lose LED should be off");
        
        -- ==========================================
        -- TEST 2: VGA Signal Generation
        -- ==========================================
        test_num <= 2;
        report "TEST 2: VGA Signal Generation" severity note;
        
        -- Wait for a few frames
        wait_frames(3);
        
        -- Check VGA signals are toggling
        check(hsync_count > 0, "HSYNC should be active");
        check(vsync_count > 0, "VSYNC should be active");
        
        -- ==========================================
        -- TEST 3: Game Start
        -- ==========================================
        test_num <= 3;
        report "TEST 3: Game Start" severity note;
        
        -- Press start button
        press_button(1);
        wait_frames(5);
        
        check(ledr(7) = '1', "Game should be active after start");
        
        -- ==========================================
        -- TEST 4: Shooter Rotation Left
        -- ==========================================
        test_num <= 4;
        report "TEST 4: Shooter Rotation Left" severity note;
        
        for i in 1 to 10 loop
            press_button(2, 20 ms);
        end loop;
        
        -- Can't directly check angle, but ensure no crash
        report "  Rotated left 10 times successfully" severity note;
        
        -- ==========================================
        -- TEST 5: Shooter Rotation Right
        -- ==========================================
        test_num <= 5;
        report "TEST 5: Shooter Rotation Right" severity note;
        
        for i in 1 to 10 loop
            press_button(3, 20 ms);
        end loop;
        
        report "  Rotated right 10 times successfully" severity note;
        
        -- ==========================================
        -- TEST 6: Ball Firing
        -- ==========================================
        test_num <= 6;
        report "TEST 6: Ball Firing" severity note;
        
        -- Fire a ball
        press_button(0, 30 ms);
        wait for 10 ms;
        
        -- Check flying ball LED
        check(ledr(6) = '1', "Flying ball should be active after fire");
        
        -- Wait for ball to hit or exit screen
        wait_frames(30);
        
        -- ==========================================
        -- TEST 7: Rapid Fire Test
        -- ==========================================
        test_num <= 7;
        report "TEST 7: Rapid Fire Test" severity note;
        
        for i in 1 to 5 loop
            -- Wait for previous ball to clear
            wait for 500 ms;
            press_button(0, 30 ms);
        end loop;
        
        report "  Rapid fire test completed" severity note;
        
        -- ==========================================
        -- TEST 8: Ball Chain Movement
        -- ==========================================
        test_num <= 8;
        report "TEST 8: Ball Chain Movement" severity note;
        
        -- Wait and observe ball count changes
        wait_frames(120);  -- 2 seconds
        
        check(unsigned(ledr(5 downto 0)) > 0, "Ball chain should have spawned balls");
        
        -- ==========================================
        -- TEST 9: Switch Input Test
        -- ==========================================
        test_num <= 9;
        report "TEST 9: Switch Input Test" severity note;
        
        -- Toggle random path switch
        sw(0) <= '1';
        wait for 100 ms;
        sw(0) <= '0';
        
        report "  Switch test completed" severity note;
        
        -- ==========================================
        -- TEST 10: Game Reset During Play
        -- ==========================================
        test_num <= 10;
        report "TEST 10: Game Reset During Play" severity note;
        
        key(0) <= '0';  -- Hold reset
        wait for 100 ms;
        key(0) <= '1';
        wait for 100 ms;
        
        check(ledr(7) = '0', "Game should be inactive after mid-game reset");
        
        -- ==========================================
        -- TEST 11: Full Game Cycle
        -- ==========================================
        test_num <= 11;
        report "TEST 11: Full Game Cycle (Long)" severity note;
        
        -- Start game
        press_button(1);
        wait_frames(5);
        
        -- Play for extended time with random actions
        for i in 1 to 20 loop
            -- Rotate randomly
            if i mod 2 = 0 then
                press_button(2, 20 ms);
            else
                press_button(3, 20 ms);
            end if;
            
            -- Fire
            press_button(0, 30 ms);
            
            -- Wait a bit
            wait for 200 ms;
        end loop;
        
        -- ==========================================
        -- Summary
        -- ==========================================
        report "========================================" severity note;
        report "Test Summary:" severity note;
        report "  Total Tests: 11" severity note;
        report "  Errors: " & integer'image(errors) severity note;
        report "  HSYNC Count: " & integer'image(hsync_count) severity note;
        report "  VSYNC Count: " & integer'image(vsync_count) severity note;
        report "========================================" severity note;
        
        if errors = 0 then
            report "ALL TESTS PASSED!" severity note;
        else
            report "SOME TESTS FAILED!" severity error;
        end if;
        
        sim_done <= true;
        wait;
    end process;

end architecture sim;
