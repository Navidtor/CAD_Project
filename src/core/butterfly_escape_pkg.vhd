--------------------------------------------------------------------------------
-- Butterfly Escape - Package Definition
-- CAD Project - University of Guilan
-- 
-- This package contains all constants, types, and utility functions
-- used throughout the Butterfly Escape game implementation.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

package butterfly_escape_pkg is

    ----------------------------------------------------------------------------
    -- VGA Constants (640x480 @ 60Hz)
    ----------------------------------------------------------------------------
    constant VGA_H_DISPLAY    : integer := 640;
    constant VGA_H_FRONT      : integer := 16;
    constant VGA_H_SYNC       : integer := 96;
    constant VGA_H_BACK       : integer := 48;
    constant VGA_H_TOTAL      : integer := 800;
    
    constant VGA_V_DISPLAY    : integer := 480;
    constant VGA_V_FRONT      : integer := 10;
    constant VGA_V_SYNC       : integer := 2;
    constant VGA_V_BACK       : integer := 33;
    constant VGA_V_TOTAL      : integer := 525;
    
    constant PIXEL_CLK_FREQ   : integer := 25175000;  -- 25.175 MHz
    
    ----------------------------------------------------------------------------
    -- Game Constants
    ----------------------------------------------------------------------------
    -- Screen dimensions
    constant SCREEN_WIDTH     : integer := 640;
    constant SCREEN_HEIGHT    : integer := 480;
    
    -- Ball properties
    constant BALL_RADIUS      : integer := 10;
    constant BALL_DIAMETER    : integer := 20;
    constant MAX_BALLS        : integer := 8;   -- Maximum balls in chain (reduced for XC6SLX9)
    constant MAX_FLYING_BALLS : integer := 4;   -- Maximum balls in flight
    
    -- Path properties
    constant PATH_POINTS      : integer := 32;  -- Number of points in path (reduced for XC6SLX9)
    constant PATH_WIDTH       : integer := 24;  -- Visual width of path
    
    -- Shooter properties
    constant SHOOTER_X        : integer := 320; -- Center X
    constant SHOOTER_Y        : integer := 240; -- Center Y
    constant SHOOTER_RADIUS   : integer := 15;
    constant SHOOTER_LENGTH   : integer := 30;
    
    -- Speed settings (pixels per frame tick)
    constant CHAIN_SPEED      : integer := 1;   -- Chain movement speed
    constant BALL_SPEED       : integer := 4;   -- Shooter ball speed
    constant ANGLE_STEP       : integer := 4;   -- Angle change per button press
    
    -- Game settings
    constant WIN_SCORE        : integer := 10;  -- Balls to remove to win
    constant SPAWN_INTERVAL   : integer := 60;  -- Frames between new balls
    constant SPECIAL_BALL_1   : integer := 5;   -- Balls destroyed for special 1
    constant SPECIAL_BALL_2   : integer := 10;  -- Balls destroyed for special 2
    
    ----------------------------------------------------------------------------
    -- Color Definitions (RGB 4-4-4 format)
    ----------------------------------------------------------------------------
    constant COLOR_BLACK      : std_logic_vector(11 downto 0) := x"000";
    constant COLOR_WHITE      : std_logic_vector(11 downto 0) := x"FFF";
    constant COLOR_RED        : std_logic_vector(11 downto 0) := x"F00";
    constant COLOR_GREEN      : std_logic_vector(11 downto 0) := x"0F0";
    constant COLOR_BLUE       : std_logic_vector(11 downto 0) := x"00F";
    constant COLOR_YELLOW     : std_logic_vector(11 downto 0) := x"FF0";
    constant COLOR_CYAN       : std_logic_vector(11 downto 0) := x"0FF";
    constant COLOR_MAGENTA    : std_logic_vector(11 downto 0) := x"F0F";
    constant COLOR_ORANGE     : std_logic_vector(11 downto 0) := x"F80";
    constant COLOR_PURPLE     : std_logic_vector(11 downto 0) := x"80F";
    constant COLOR_PATH       : std_logic_vector(11 downto 0) := x"444";
    constant COLOR_BACKGROUND : std_logic_vector(11 downto 0) := x"112";
    
    -- Number of ball colors (for regular balls)
    constant NUM_COLORS       : integer := 4;
    
    ----------------------------------------------------------------------------
    -- Type Definitions
    ----------------------------------------------------------------------------
    
    -- Ball color type (3 bits: 0-3 = regular colors, 4-5 = special)
    subtype ball_color_t is std_logic_vector(2 downto 0);
    constant BALL_NONE      : ball_color_t := "000";
    constant BALL_RED       : ball_color_t := "001";
    constant BALL_GREEN     : ball_color_t := "010";
    constant BALL_BLUE      : ball_color_t := "011";
    constant BALL_YELLOW    : ball_color_t := "100";
    constant BALL_SPECIAL1  : ball_color_t := "101";  -- Explosion ball
    constant BALL_SPECIAL2  : ball_color_t := "110";  -- Pierce ball
    
    -- Position type
    type position_t is record
        x : signed(10 downto 0);  -- -1024 to 1023
        y : signed(9 downto 0);   -- -512 to 511
    end record;
    
    -- Ball structure
    type ball_t is record
        active     : std_logic;
        color      : ball_color_t;
        path_index : unsigned(9 downto 0);  -- Position on path (0-511)
    end record;
    
    -- Ball chain array
    type ball_chain_t is array (0 to MAX_BALLS-1) of ball_t;
    
    -- Flying ball structure
    type flying_ball_t is record
        active : std_logic;
        color  : ball_color_t;
        x      : signed(10 downto 0);
        y      : signed(9 downto 0);
        dx     : signed(7 downto 0);  -- Velocity X
        dy     : signed(7 downto 0);  -- Velocity Y
    end record;
    
    -- Flying balls array
    type flying_balls_t is array (0 to MAX_FLYING_BALLS-1) of flying_ball_t;
    
    -- Path point (screen coordinates)
    type path_point_t is record
        x : unsigned(9 downto 0);  -- 0-639
        y : unsigned(8 downto 0);  -- 0-479
    end record;
    
    -- Path lookup table
    type path_lut_t is array (0 to PATH_POINTS-1) of path_point_t;
    
    -- Game state machine
    type game_state_t is (
        STATE_INIT,
        STATE_READY,
        STATE_PLAYING,
        STATE_WIN,
        STATE_LOSE
    );
    
    ----------------------------------------------------------------------------
    -- Function Declarations
    ----------------------------------------------------------------------------
    
    -- Convert 4-bit value to 7-segment display (active low for Altera)
    function to_seven_seg(val : std_logic_vector(3 downto 0)) 
        return std_logic_vector;
    
    -- Get RGB color from ball color code
    function get_ball_color(ball : ball_color_t) 
        return std_logic_vector;
    
    -- Calculate squared distance between two points
    function distance_squared(
        x1, y1, x2, y2 : integer
    ) return integer;
    
    -- Check if point is inside circle
    function point_in_circle(
        px, py, cx, cy, radius : integer
    ) return boolean;
    
    -- LFSR random number generator (32-bit)
    function lfsr32(x : std_logic_vector(31 downto 0)) 
        return std_logic_vector;
    
    -- Fixed point sine approximation (angle 0-359)
    function sin_approx(angle : integer) return signed;
    
    -- Fixed point cosine approximation (angle 0-359)
    function cos_approx(angle : integer) return signed;

end package butterfly_escape_pkg;

--------------------------------------------------------------------------------
-- Package Body
--------------------------------------------------------------------------------
package body butterfly_escape_pkg is

    ----------------------------------------------------------------------------
    -- 7-Segment Display Conversion (Active Low for Altera DE0-CV)
    -- Segment mapping: gfedcba (bit 6 to bit 0)
    ----------------------------------------------------------------------------
    function to_seven_seg(val : std_logic_vector(3 downto 0)) 
        return std_logic_vector is
        variable seg : std_logic_vector(6 downto 0);
    begin
        case val is
            when "0000" => seg := "1000000"; -- 0
            when "0001" => seg := "1111001"; -- 1
            when "0010" => seg := "0100100"; -- 2
            when "0011" => seg := "0110000"; -- 3
            when "0100" => seg := "0011001"; -- 4
            when "0101" => seg := "0010010"; -- 5
            when "0110" => seg := "0000010"; -- 6
            when "0111" => seg := "1111000"; -- 7
            when "1000" => seg := "0000000"; -- 8
            when "1001" => seg := "0010000"; -- 9
            when "1010" => seg := "0001000"; -- A
            when "1011" => seg := "0000011"; -- B
            when "1100" => seg := "1000110"; -- C
            when "1101" => seg := "0100001"; -- D
            when "1110" => seg := "0000110"; -- E
            when "1111" => seg := "0001110"; -- F
            when others => seg := "1111111"; -- Blank
        end case;
        return seg;
    end function;

    ----------------------------------------------------------------------------
    -- Get RGB color from ball color code
    ----------------------------------------------------------------------------
    function get_ball_color(ball : ball_color_t) 
        return std_logic_vector is
    begin
        case ball is
            when BALL_RED      => return COLOR_RED;
            when BALL_GREEN    => return COLOR_GREEN;
            when BALL_BLUE     => return COLOR_BLUE;
            when BALL_YELLOW   => return COLOR_YELLOW;
            when BALL_SPECIAL1 => return COLOR_WHITE;    -- Explosion ball
            when BALL_SPECIAL2 => return COLOR_MAGENTA;  -- Pierce ball
            when others        => return COLOR_BLACK;
        end case;
    end function;

    ----------------------------------------------------------------------------
    -- Calculate squared distance between two points
    -- Avoids square root for performance
    ----------------------------------------------------------------------------
    function distance_squared(
        x1, y1, x2, y2 : integer
    ) return integer is
        variable dx, dy : integer;
    begin
        dx := x1 - x2;
        dy := y1 - y2;
        return dx * dx + dy * dy;
    end function;

    ----------------------------------------------------------------------------
    -- Check if point is inside circle
    ----------------------------------------------------------------------------
    function point_in_circle(
        px, py, cx, cy, radius : integer
    ) return boolean is
    begin
        return distance_squared(px, py, cx, cy) <= (radius * radius);
    end function;

    ----------------------------------------------------------------------------
    -- LFSR 32-bit Random Number Generator
    -- Maximal length sequence using XNOR taps at bits 31, 21, 1, 0
    ----------------------------------------------------------------------------
    function lfsr32(x : std_logic_vector(31 downto 0)) 
        return std_logic_vector is
    begin
        return x(30 downto 0) & (x(0) xnor x(1) xnor x(21) xnor x(31));
    end function;

    ----------------------------------------------------------------------------
    -- Sine Approximation (Fixed Point, 8-bit result scaled by 128)
    -- Input: angle 0-359 degrees
    -- Output: sin(angle) * 128, range -128 to +128
    ----------------------------------------------------------------------------
    function sin_approx(angle : integer) return signed is
        variable norm_angle : integer;
        variable result : signed(8 downto 0);
        -- Simple lookup for key angles (can be expanded)
        type sin_lut_t is array (0 to 90) of integer;
        constant SIN_LUT : sin_lut_t := (
            0,   2,   4,   7,   9,  11,  13,  16,  18,  20,  -- 0-9
           22,  24,  27,  29,  31,  33,  35,  37,  40,  42,  -- 10-19
           44,  46,  48,  50,  52,  54,  56,  58,  60,  62,  -- 20-29
           64,  66,  68,  70,  71,  73,  75,  77,  78,  80,  -- 30-39
           82,  83,  85,  87,  88,  90,  91,  93,  94,  96,  -- 40-49
           97,  99, 100, 101, 103, 104, 105, 106, 108, 109,  -- 50-59
          110, 111, 112, 113, 114, 115, 116, 117, 118, 119,  -- 60-69
          119, 120, 121, 122, 122, 123, 123, 124, 124, 125,  -- 70-79
          125, 126, 126, 126, 127, 127, 127, 127, 127, 128,  -- 80-89
          128                                                 -- 90
        );
    begin
        -- Normalize angle to 0-359
        norm_angle := angle mod 360;
        if norm_angle < 0 then
            norm_angle := norm_angle + 360;
        end if;
        
        -- Use symmetry to compute all quadrants
        if norm_angle <= 90 then
            result := to_signed(SIN_LUT(norm_angle), 9);
        elsif norm_angle <= 180 then
            result := to_signed(SIN_LUT(180 - norm_angle), 9);
        elsif norm_angle <= 270 then
            result := to_signed(-SIN_LUT(norm_angle - 180), 9);
        else
            result := to_signed(-SIN_LUT(360 - norm_angle), 9);
        end if;
        
        return result;
    end function;

    ----------------------------------------------------------------------------
    -- Cosine Approximation (uses sin with 90 degree phase shift)
    ----------------------------------------------------------------------------
    function cos_approx(angle : integer) return signed is
    begin
        return sin_approx(angle + 90);
    end function;

end package body butterfly_escape_pkg;
