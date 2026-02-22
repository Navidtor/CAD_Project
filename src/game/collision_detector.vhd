--------------------------------------------------------------------------------
-- Collision Detector Module
-- CAD Project - Butterfly Escape
-- 
-- Detects collisions between flying balls and the ball chain.
-- Calculates insertion position when collision occurs.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.butterfly_escape_pkg.all;

entity collision_detector is
    port (
        clk           : in  std_logic;
        reset_n       : in  std_logic;
        
        -- Flying ball position
        flying_active : in  std_logic;
        flying_x      : in  signed(10 downto 0);
        flying_y      : in  signed(9 downto 0);
        
        -- Ball chain query interface
        query_index   : out unsigned(5 downto 0);
        ball_active   : in  std_logic;
        ball_x        : in  unsigned(9 downto 0);
        ball_y        : in  unsigned(8 downto 0);
        ball_count    : in  unsigned(5 downto 0);
        
        -- Collision output
        collision_hit : out std_logic;
        collision_idx : out unsigned(5 downto 0);  -- Ball index that was hit
        
        -- Frame tick for timing
        frame_tick    : in  std_logic
    );
end entity collision_detector;

architecture rtl of collision_detector is

    -- Collision detection radius (squared for comparison)
    constant COLLISION_RADIUS_SQ : integer := (BALL_RADIUS * 2) * (BALL_RADIUS * 2);
    
    -- State machine
    type detect_state_t is (
        DETECT_IDLE,
        DETECT_CHECK,
        DETECT_FOUND,
        DETECT_DONE
    );
    signal detect_state : detect_state_t := DETECT_IDLE;
    
    -- Scanning registers
    signal scan_index : unsigned(5 downto 0) := (others => '0');
    signal hit_index  : unsigned(5 downto 0) := (others => '0');
    signal hit_found  : std_logic := '0';
    
    -- Distance calculation pipeline
    signal dx_reg     : signed(10 downto 0) := (others => '0');
    signal dy_reg     : signed(9 downto 0) := (others => '0');
    signal dist_sq    : signed(21 downto 0) := (others => '0');
    
    -- Registered flying ball position
    signal fly_x_reg  : signed(10 downto 0) := (others => '0');
    signal fly_y_reg  : signed(9 downto 0) := (others => '0');
    
    -- Min distance tracking for closest ball
    signal min_dist   : signed(21 downto 0) := (others => '1');  -- Max value
    signal min_index  : unsigned(5 downto 0) := (others => '0');

begin

    ----------------------------------------------------------------------------
    -- Collision Detection State Machine
    -- Scans through all balls in chain checking for collision
    ----------------------------------------------------------------------------
    process(clk, reset_n)
        variable dx : signed(10 downto 0);
        variable dy : signed(10 downto 0);
        variable dist : signed(21 downto 0);
        variable dx_sq : signed(21 downto 0);
        variable dy_sq : signed(21 downto 0);
        variable hit_this_cycle : std_logic;
    begin
        if reset_n = '0' then
            detect_state <= DETECT_IDLE;
            scan_index <= (others => '0');
            hit_index <= (others => '0');
            hit_found <= '0';
            collision_hit <= '0';
            collision_idx <= (others => '0');
            min_dist <= (others => '1');
            min_index <= (others => '0');
            fly_x_reg <= (others => '0');
            fly_y_reg <= (others => '0');
            
        elsif rising_edge(clk) then
            -- Default: clear single-cycle signals
            collision_hit <= '0';
            
            case detect_state is
                when DETECT_IDLE =>
                    if flying_active = '1' and frame_tick = '1' then
                        -- Start collision scan
                        detect_state <= DETECT_CHECK;
                        scan_index <= (others => '0');
                        hit_found <= '0';
                        min_dist <= (others => '1');
                        fly_x_reg <= flying_x;
                        fly_y_reg <= flying_y;
                    end if;
                
                when DETECT_CHECK =>
                    hit_this_cycle := hit_found;

                    -- Calculate distance to current ball
                    if ball_active = '1' then
                        dx := fly_x_reg - signed('0' & ball_x);
                        dy := (fly_y_reg(9) & fly_y_reg) - signed("00" & ball_y);
                        -- VHDL-93 compatible: use intermediate variables
                        dx_sq := dx * dx;
                        dy_sq := dy * dy;
                        dist := dx_sq + dy_sq;
                        
                        -- Check for collision
                        if dist < COLLISION_RADIUS_SQ then
                            -- Found a collision
                            if hit_this_cycle = '0' or dist < min_dist then
                                hit_this_cycle := '1';
                                hit_index <= scan_index;
                                min_dist <= dist;
                                min_index <= scan_index;
                            end if;
                        end if;
                    end if;
                    hit_found <= hit_this_cycle;
                    
                    -- Move to next ball or finish
                    if ball_count = 0 or scan_index >= ball_count - 1 or scan_index = MAX_BALLS - 1 then
                        if hit_this_cycle = '1' then
                            detect_state <= DETECT_FOUND;
                        else
                            detect_state <= DETECT_DONE;
                        end if;
                    else
                        scan_index <= scan_index + 1;
                    end if;
                
                when DETECT_FOUND =>
                    -- Report collision
                    collision_hit <= '1';
                    collision_idx <= min_index;
                    detect_state <= DETECT_DONE;
                
                when DETECT_DONE =>
                    -- Wait for flying ball to be deactivated before next scan
                    if flying_active = '0' then
                        detect_state <= DETECT_IDLE;
                    end if;
                
                when others =>
                    -- Safety fallback
                    detect_state <= DETECT_IDLE;
                    
            end case;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Query Output for Ball Chain
    ----------------------------------------------------------------------------
    query_index <= scan_index;

end architecture rtl;
