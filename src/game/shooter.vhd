--------------------------------------------------------------------------------
-- Shooter Module
-- CAD Project - Butterfly Escape
-- 
-- Controls the player's ball shooter: angle adjustment, ball launching,
-- and flying ball management.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.butterfly_escape_pkg.all;

entity shooter is
    port (
        clk           : in  std_logic;
        reset_n       : in  std_logic;
        
        -- Game control
        game_active   : in  std_logic;
        frame_tick    : in  std_logic;
        
        -- User input (active low for Altera)
        btn_left      : in  std_logic;  -- Rotate counter-clockwise
        btn_right     : in  std_logic;  -- Rotate clockwise
        btn_fire      : in  std_logic;  -- Fire ball
        btn_swap      : in  std_logic;  -- Swap current/next ball (optional)
        
        -- Random number for ball colors
        random_bits   : in  std_logic_vector(2 downto 0);
        
        -- Special ball award
        award_special1 : in  std_logic;  -- Award explosion ball
        award_special2 : in  std_logic;  -- Award pierce ball
        
        -- Shooter state output
        shooter_angle : out unsigned(8 downto 0);  -- 0-359 degrees
        current_color : out ball_color_t;
        next_color    : out ball_color_t;
        
        -- Flying ball output (for collision detection)
        flying_active : out std_logic;
        flying_x      : out signed(10 downto 0);
        flying_y      : out signed(9 downto 0);
        flying_color  : out ball_color_t;
        
        -- Collision feedback
        collision_hit : in  std_logic;  -- Ball hit the chain
        collision_idx : in  unsigned(5 downto 0)  -- Insert position
    );
end entity shooter;

architecture rtl of shooter is

    -- Shooter state
    signal angle_reg      : unsigned(8 downto 0) := to_unsigned(90, 9);  -- Start pointing up
    signal current_ball   : ball_color_t := BALL_RED;
    signal next_ball      : ball_color_t := BALL_GREEN;
    
    -- Special ball inventory
    signal special1_count : unsigned(2 downto 0) := (others => '0');
    signal special2_count : unsigned(2 downto 0) := (others => '0');
    
    -- Flying ball state
    signal fly_active     : std_logic := '0';
    signal fly_x          : signed(10 downto 0) := (others => '0');
    signal fly_y          : signed(9 downto 0) := (others => '0');
    signal fly_dx         : signed(7 downto 0) := (others => '0');
    signal fly_dy         : signed(7 downto 0) := (others => '0');
    signal fly_color      : ball_color_t := BALL_NONE;
    
    -- Button edge detection (active high from debouncer)
    signal btn_left_prev  : std_logic := '0';
    signal btn_right_prev : std_logic := '0';
    signal btn_fire_prev  : std_logic := '0';
    signal btn_swap_prev  : std_logic := '0';
    
    -- Debounce counter
    signal debounce_cnt   : unsigned(15 downto 0) := (others => '0');
    constant DEBOUNCE_MAX : unsigned(15 downto 0) := to_unsigned(50000, 16);  -- ~2ms at 25MHz
    
    -- Velocity lookup tables (pre-computed sin/cos * BALL_SPEED)
    -- Angle step: 15 degrees (24 entries cover 360 degrees)
    type vel_lut_t is array (0 to 23) of signed(7 downto 0);
    
    -- cos values scaled by BALL_SPEED (4)
    constant COS_LUT : vel_lut_t := (
        to_signed(4, 8),    -- 0
        to_signed(4, 8),    -- 15
        to_signed(3, 8),    -- 30
        to_signed(3, 8),    -- 45
        to_signed(2, 8),    -- 60
        to_signed(1, 8),    -- 75
        to_signed(0, 8),    -- 90
        to_signed(-1, 8),   -- 105
        to_signed(-2, 8),   -- 120
        to_signed(-3, 8),   -- 135
        to_signed(-3, 8),   -- 150
        to_signed(-4, 8),   -- 165
        to_signed(-4, 8),   -- 180
        to_signed(-4, 8),   -- 195
        to_signed(-3, 8),   -- 210
        to_signed(-3, 8),   -- 225
        to_signed(-2, 8),   -- 240
        to_signed(-1, 8),   -- 255
        to_signed(0, 8),    -- 270
        to_signed(1, 8),    -- 285
        to_signed(2, 8),    -- 300
        to_signed(3, 8),    -- 315
        to_signed(3, 8),    -- 330
        to_signed(4, 8)     -- 345
    );
    
    -- sin values scaled by BALL_SPEED (4), negated for screen coordinates
    constant SIN_LUT : vel_lut_t := (
        to_signed(0, 8),    -- 0
        to_signed(-1, 8),   -- 15
        to_signed(-2, 8),   -- 30
        to_signed(-3, 8),   -- 45
        to_signed(-3, 8),   -- 60
        to_signed(-4, 8),   -- 75
        to_signed(-4, 8),   -- 90
        to_signed(-4, 8),   -- 105
        to_signed(-3, 8),   -- 120
        to_signed(-3, 8),   -- 135
        to_signed(-2, 8),   -- 150
        to_signed(-1, 8),   -- 165
        to_signed(0, 8),    -- 180
        to_signed(1, 8),    -- 195
        to_signed(2, 8),    -- 210
        to_signed(3, 8),    -- 225
        to_signed(3, 8),    -- 240
        to_signed(4, 8),    -- 255
        to_signed(4, 8),    -- 270
        to_signed(4, 8),    -- 285
        to_signed(3, 8),    -- 300
        to_signed(3, 8),    -- 315
        to_signed(2, 8),    -- 330
        to_signed(1, 8)     -- 345
    );
    
begin

    ----------------------------------------------------------------------------
    -- Angle Control Process
    ----------------------------------------------------------------------------
    process(clk, reset_n)
        variable angle_idx : integer;
    begin
        if reset_n = '0' then
            angle_reg <= to_unsigned(90, 9);
            btn_left_prev <= '0';
            btn_right_prev <= '0';
            debounce_cnt <= (others => '0');
            
        elsif rising_edge(clk) then
            -- Edge detection for buttons
            btn_left_prev <= btn_left;
            btn_right_prev <= btn_right;
            
            if game_active = '1' then
                -- Debounce logic
                if debounce_cnt > 0 then
                    debounce_cnt <= debounce_cnt - 1;
                else
                    -- Left button (rotate CCW) - active high from debouncer
                    if btn_left = '1' and btn_left_prev = '0' then
                        if angle_reg >= ANGLE_STEP then
                            angle_reg <= angle_reg - ANGLE_STEP;
                        else
                            angle_reg <= to_unsigned(360 - ANGLE_STEP, 9) + angle_reg;
                        end if;
                        debounce_cnt <= DEBOUNCE_MAX;
                    end if;
                    
                    -- Right button (rotate CW) - active high from debouncer
                    if btn_right = '1' and btn_right_prev = '0' then
                        if angle_reg + ANGLE_STEP >= 360 then
                            angle_reg <= angle_reg + ANGLE_STEP - 360;
                        else
                            angle_reg <= angle_reg + ANGLE_STEP;
                        end if;
                        debounce_cnt <= DEBOUNCE_MAX;
                    end if;
                end if;
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Ball Firing and Movement Process
    ----------------------------------------------------------------------------
    process(clk, reset_n)
        variable angle_idx : integer;
        variable new_x, new_y : signed(10 downto 0);
    begin
        if reset_n = '0' then
            fly_active <= '0';
            fly_x <= to_signed(SHOOTER_X, 11);
            fly_y <= to_signed(SHOOTER_Y, 10);
            fly_dx <= (others => '0');
            fly_dy <= (others => '0');
            fly_color <= BALL_NONE;
            
            current_ball <= BALL_RED;
            next_ball <= BALL_GREEN;
            
            btn_fire_prev <= '0';
            btn_swap_prev <= '0';
            
            special1_count <= (others => '0');
            special2_count <= (others => '0');
            
        elsif rising_edge(clk) then
            btn_fire_prev <= btn_fire;
            btn_swap_prev <= btn_swap;
            
            -- Award special balls
            if award_special1 = '1' then
                special1_count <= special1_count + 1;
            end if;
            if award_special2 = '1' then
                special2_count <= special2_count + 1;
            end if;
            
            if game_active = '1' then
                -- Handle collision
                if collision_hit = '1' and fly_active = '1' then
                    fly_active <= '0';
                    
                    -- Generate new balls
                    current_ball <= next_ball;
                    
                    -- Generate next ball color or special
                    if special1_count > 0 then
                        next_ball <= BALL_SPECIAL1;
                        special1_count <= special1_count - 1;
                    elsif special2_count > 0 then
                        next_ball <= BALL_SPECIAL2;
                        special2_count <= special2_count - 1;
                    else
                        case random_bits(1 downto 0) is
                            when "00" => next_ball <= BALL_RED;
                            when "01" => next_ball <= BALL_GREEN;
                            when "10" => next_ball <= BALL_BLUE;
                            when others => next_ball <= BALL_YELLOW;
                        end case;
                    end if;
                end if;
                
                -- Fire button - active high from debouncer
                if btn_fire = '1' and btn_fire_prev = '0' and fly_active = '0' then
                    -- Launch ball
                    fly_active <= '1';
                    fly_x <= to_signed(SHOOTER_X, 11);
                    fly_y <= to_signed(SHOOTER_Y, 10);
                    fly_color <= current_ball;
                    
                    -- Calculate velocity from angle
                    angle_idx := to_integer(angle_reg) / 15;
                    if angle_idx > 23 then
                        angle_idx := 23;
                    end if;
                    fly_dx <= COS_LUT(angle_idx);
                    fly_dy <= SIN_LUT(angle_idx);
                    
                    -- Prepare next ball
                    current_ball <= next_ball;
                    
                    if special1_count > 0 then
                        next_ball <= BALL_SPECIAL1;
                    elsif special2_count > 0 then
                        next_ball <= BALL_SPECIAL2;
                    else
                        case random_bits(1 downto 0) is
                            when "00" => next_ball <= BALL_RED;
                            when "01" => next_ball <= BALL_GREEN;
                            when "10" => next_ball <= BALL_BLUE;
                            when others => next_ball <= BALL_YELLOW;
                        end case;
                    end if;
                end if;
                
                -- Swap button - active high from debouncer
                if btn_swap = '1' and btn_swap_prev = '0' and fly_active = '0' then
                    -- Swap current and next ball
                    current_ball <= next_ball;
                    next_ball <= current_ball;
                end if;
                
                -- Move flying ball
                if frame_tick = '1' and fly_active = '1' then
                    -- Sign extend fly_dx (8-bit) to 11-bit and fly_dy (8-bit) to 10-bit
                    new_x := fly_x + (fly_dx(7) & fly_dx(7) & fly_dx(7) & fly_dx);
                    new_y := fly_y + (fly_dy(7) & fly_dy(7) & fly_dy(7) & fly_dy);
                    
                    -- Check bounds
                    if new_x < 0 or new_x >= SCREEN_WIDTH or
                       new_y < 0 or new_y >= SCREEN_HEIGHT then
                        -- Ball went off screen without hitting
                        fly_active <= '0';
                    else
                        fly_x <= new_x;
                        -- Truncate new_y to 10 bits (safe since we checked bounds)
                        fly_y <= new_y(9 downto 0);
                    end if;
                end if;
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Output Assignments
    ----------------------------------------------------------------------------
    shooter_angle <= angle_reg;
    current_color <= current_ball;
    next_color    <= next_ball;
    
    flying_active <= fly_active;
    flying_x      <= fly_x;
    flying_y      <= fly_y;
    flying_color  <= fly_color;

end architecture rtl;
