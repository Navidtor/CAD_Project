--------------------------------------------------------------------------------
-- Pixel Renderer Module
-- CAD Project - Butterfly Escape
-- 
-- Generates pixel colors for VGA display based on game state.
-- Renders path, balls, shooter, and UI elements.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.butterfly_escape_pkg.all;

entity pixel_renderer is
    port (
        clk           : in  std_logic;
        reset_n       : in  std_logic;
        
        -- Pixel position from VGA controller
        pixel_x       : in  unsigned(9 downto 0);
        pixel_y       : in  unsigned(8 downto 0);
        display_on    : in  std_logic;
        
        -- Path query interface
        path_index    : out unsigned(9 downto 0);
        path_x        : in  unsigned(9 downto 0);
        path_y        : in  unsigned(8 downto 0);
        
        -- Dedicated path query for ball cache updates
        ball_path_index : out unsigned(9 downto 0);
        ball_path_x     : in  unsigned(9 downto 0);
        ball_path_y     : in  unsigned(8 downto 0);
        
        -- Ball chain query interface
        ball_query_idx: out unsigned(5 downto 0);
        ball_active   : in  std_logic;
        ball_color    : in  ball_color_t;
        ball_path_pos : in  unsigned(9 downto 0);
        ball_count    : in  unsigned(5 downto 0);
        
        -- Shooter state
        shooter_x     : in  unsigned(9 downto 0);
        shooter_y     : in  unsigned(8 downto 0);
        shooter_angle : in  unsigned(8 downto 0);
        current_color : in  ball_color_t;
        next_color    : in  ball_color_t;
        
        -- Flying ball
        flying_active : in  std_logic;
        flying_x      : in  signed(10 downto 0);
        flying_y      : in  signed(9 downto 0);
        flying_color  : in  ball_color_t;
        
        -- Game state
        game_state    : in  game_state_t;
        
        -- RGB output
        red           : out std_logic_vector(3 downto 0);
        green         : out std_logic_vector(3 downto 0);
        blue          : out std_logic_vector(3 downto 0)
    );
end entity pixel_renderer;

architecture rtl of pixel_renderer is

    -- Ball position cache for rendering
    type ball_cache_entry_t is record
        valid : std_logic;
        x     : unsigned(9 downto 0);
        y     : unsigned(8 downto 0);
        color : ball_color_t;
    end record;
    type ball_pos_cache_t is array (0 to MAX_BALLS-1) of ball_cache_entry_t;
    signal ball_cache : ball_pos_cache_t;
    
    -- Rendering pipeline stages
    signal px_reg1, px_reg2 : unsigned(9 downto 0) := (others => '0');
    signal py_reg1, py_reg2 : unsigned(8 downto 0) := (others => '0');
    signal disp_reg1, disp_reg2 : std_logic := '0';
    
    -- Color computation
    signal pixel_color : std_logic_vector(11 downto 0) := COLOR_BACKGROUND;
    
    -- Path visibility
    signal path_scan_idx : unsigned(9 downto 0) := (others => '0');
    signal on_path : std_logic := '0';
    
    -- Distance calculations
    signal ball_hit : std_logic := '0';
    signal ball_hit_color : ball_color_t := BALL_NONE;
    
    -- Shooter rendering
    signal on_shooter : std_logic := '0';
    signal on_shooter_ball : std_logic := '0';
    
    -- Flying ball rendering
    signal on_flying : std_logic := '0';
    
    -- Pre-computed ball positions from path
    type ball_screen_entry_t is record
        x : unsigned(9 downto 0);
        y : unsigned(8 downto 0);
    end record;
    type ball_screen_pos_t is array (0 to MAX_BALLS-1) of ball_screen_entry_t;
    signal ball_screen_pos : ball_screen_pos_t;
    
    -- Line buffer for path
    signal path_line_x : unsigned(9 downto 0) := (others => '0');
    signal path_line_y : unsigned(8 downto 0) := (others => '0');
    
    -- Continuous cache scanner pipeline
    signal cache_scan_idx   : unsigned(5 downto 0) := (others => '0');
    signal cache_store_idx  : unsigned(5 downto 0) := (others => '0');
    signal cache_store_valid: std_logic := '0';
    signal cache_store_color: ball_color_t := BALL_NONE;

begin

    ----------------------------------------------------------------------------
    -- Pipeline Stage 1: Fetch path and ball positions
    ----------------------------------------------------------------------------
    process(clk)
    begin
        if rising_edge(clk) then
            px_reg1 <= pixel_x;
            py_reg1 <= pixel_y;
            disp_reg1 <= display_on;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Pipeline Stage 2: Check path and ball collisions
    ----------------------------------------------------------------------------
    process(clk)
        variable dx, dy : integer;
        variable dist_sq : integer;
        variable hit_ball : std_logic;
        variable hit_color : ball_color_t;
    begin
        if rising_edge(clk) then
            px_reg2 <= px_reg1;
            py_reg2 <= py_reg1;
            disp_reg2 <= disp_reg1;
            
            -- Default: background
            on_path <= '0';
            ball_hit <= '0';
            ball_hit_color <= BALL_NONE;
            on_shooter <= '0';
            on_shooter_ball <= '0';
            on_flying <= '0';
            
            hit_ball := '0';
            hit_color := BALL_NONE;
            
            -- Check if pixel is near path
            -- Simple check: compare against path points
            dx := to_integer(px_reg1) - to_integer(path_x);
            dy := to_integer(py_reg1) - to_integer(path_y);
            dist_sq := dx * dx + dy * dy;
            
            if dist_sq < (PATH_WIDTH/2) * (PATH_WIDTH/2) then
                on_path <= '1';
            end if;
            
            -- Check balls in chain (simplified: check cached positions)
            for i in 0 to MAX_BALLS-1 loop
                if ball_cache(i).valid = '1' then
                    dx := to_integer(px_reg1) - to_integer(ball_cache(i).x);
                    dy := to_integer(py_reg1) - to_integer(ball_cache(i).y);
                    dist_sq := dx * dx + dy * dy;
                    
                    if dist_sq < BALL_RADIUS * BALL_RADIUS then
                        hit_ball := '1';
                        hit_color := ball_cache(i).color;
                    end if;
                end if;
            end loop;
            
            ball_hit <= hit_ball;
            ball_hit_color <= hit_color;
            
            -- Check shooter
            dx := to_integer(px_reg1) - to_integer(shooter_x);
            dy := to_integer(py_reg1) - to_integer(shooter_y);
            dist_sq := dx * dx + dy * dy;
            
            if dist_sq < SHOOTER_RADIUS * SHOOTER_RADIUS then
                on_shooter <= '1';
            end if;
            
            -- Check current ball on shooter
            if dist_sq < BALL_RADIUS * BALL_RADIUS then
                on_shooter_ball <= '1';
            end if;
            
            -- Check flying ball
            if flying_active = '1' then
                dx := to_integer(px_reg1) - to_integer(flying_x);
                dy := to_integer(py_reg1) - to_integer(flying_y);
                dist_sq := dx * dx + dy * dy;
                
                if dist_sq < BALL_RADIUS * BALL_RADIUS then
                    on_flying <= '1';
                end if;
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Ball Cache Update
    -- Continuously scans chain indices and updates cached screen positions.
    ----------------------------------------------------------------------------
    process(clk, reset_n)
        variable next_idx : unsigned(5 downto 0);
    begin
        if reset_n = '0' then
            for i in 0 to MAX_BALLS-1 loop
                ball_cache(i).valid <= '0';
                ball_cache(i).color <= BALL_NONE;
                ball_cache(i).x <= (others => '0');
                ball_cache(i).y <= (others => '0');
            end loop;
            cache_scan_idx <= (others => '0');
            cache_store_idx <= (others => '0');
            cache_store_valid <= '0';
            cache_store_color <= BALL_NONE;
            ball_query_idx <= (others => '0');
            ball_path_index <= (others => '0');
            path_index <= (others => '0');
            
        elsif rising_edge(clk) then
            -- Commit previous sampled ball into cache.
            if to_integer(cache_store_idx) < MAX_BALLS then
                if cache_store_valid = '1' and to_integer(cache_store_idx) < to_integer(ball_count) then
                    ball_cache(to_integer(cache_store_idx)).valid <= '1';
                    ball_cache(to_integer(cache_store_idx)).color <= cache_store_color;
                    ball_cache(to_integer(cache_store_idx)).x <= ball_path_x;
                    ball_cache(to_integer(cache_store_idx)).y <= ball_path_y;
                else
                    ball_cache(to_integer(cache_store_idx)).valid <= '0';
                    ball_cache(to_integer(cache_store_idx)).color <= BALL_NONE;
                end if;
            end if;
            
            -- Capture current ball query response for next commit.
            cache_store_idx <= cache_scan_idx;
            if to_integer(cache_scan_idx) < to_integer(ball_count) then
                cache_store_valid <= ball_active;
                cache_store_color <= ball_color;
            else
                cache_store_valid <= '0';
                cache_store_color <= BALL_NONE;
            end if;
            ball_path_index <= ball_path_pos;
            
            -- Issue next chain index query.
            if cache_scan_idx = to_unsigned(MAX_BALLS - 1, cache_scan_idx'length) then
                next_idx := (others => '0');
            else
                next_idx := cache_scan_idx + 1;
            end if;
            cache_scan_idx <= next_idx;
            ball_query_idx <= next_idx;
            
            -- Path query for path visualization only.
            -- Use modulo PATH_POINTS (512) to prevent index overflow.
            path_index <= "0" & (pixel_x(8 downto 0) + pixel_y);
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Final Color Output
    ----------------------------------------------------------------------------
    process(clk)
    begin
        if rising_edge(clk) then
            if disp_reg2 = '0' then
                -- Blanking
                pixel_color <= COLOR_BLACK;
            elsif on_flying = '1' then
                -- Flying ball (highest priority)
                pixel_color <= get_ball_color(flying_color);
            elsif ball_hit = '1' then
                -- Ball in chain
                pixel_color <= get_ball_color(ball_hit_color);
            elsif on_shooter_ball = '1' then
                -- Ball on shooter
                pixel_color <= get_ball_color(current_color);
            elsif on_shooter = '1' then
                -- Shooter body
                pixel_color <= COLOR_WHITE;
            elsif on_path = '1' then
                -- Path
                pixel_color <= COLOR_PATH;
            else
                -- Background
                pixel_color <= COLOR_BACKGROUND;
            end if;
            
            -- Game over overlays
            if game_state = STATE_WIN or game_state = STATE_LOSE then
                -- Dim the screen
                pixel_color(11 downto 8) <= "0" & pixel_color(11 downto 9);
                pixel_color(7 downto 4) <= "0" & pixel_color(7 downto 5);
                pixel_color(3 downto 0) <= "0" & pixel_color(3 downto 1);
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- RGB Output
    ----------------------------------------------------------------------------
    red   <= pixel_color(11 downto 8);
    green <= pixel_color(7 downto 4);
    blue  <= pixel_color(3 downto 0);

end architecture rtl;
