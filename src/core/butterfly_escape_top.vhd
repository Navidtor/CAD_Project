--------------------------------------------------------------------------------
-- Butterfly Escape - Top Level Entity
-- CAD Project - University of Guilan
-- 
-- Top-level module that instantiates and connects all game subsystems.
-- Target: PosedgeOne (XC6SLX9-TQG144) + LogiX1 Megawing
-- Clock: 24 MHz on-board oscillator
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.butterfly_escape_pkg.all;

entity butterfly_escape_top is
    generic (
        -- Student IDs (last 2 digits in BCD)
        STUDENT_ID1 : std_logic_vector(7 downto 0) := x"41";  -- Example: 41
        STUDENT_ID2 : std_logic_vector(7 downto 0) := x"42"   -- Example: 42
    );
    port (
        -- Clock and Reset
        CLOCK_50    : in  std_logic;                     -- 24 MHz clock (PosedgeOne)
        KEY         : in  std_logic_vector(3 downto 0);  -- Push buttons (active low)
        SW          : in  std_logic_vector(9 downto 0);  -- Slide switches
        
        -- VGA Output
        VGA_R       : out std_logic_vector(3 downto 0);
        VGA_G       : out std_logic_vector(3 downto 0);
        VGA_B       : out std_logic_vector(3 downto 0);
        VGA_HS      : out std_logic;                     -- Horizontal sync
        VGA_VS      : out std_logic;                     -- Vertical sync
        
        -- 7-Segment Displays (active low)
        HEX0        : out std_logic_vector(6 downto 0);
        HEX1        : out std_logic_vector(6 downto 0);
        HEX2        : out std_logic_vector(6 downto 0);
        HEX3        : out std_logic_vector(6 downto 0);
        HEX4        : out std_logic_vector(6 downto 0);
        HEX5        : out std_logic_vector(6 downto 0);
        
        -- LEDs
        LEDR        : out std_logic_vector(9 downto 0)
    );
end entity butterfly_escape_top;

architecture structural of butterfly_escape_top is

    ----------------------------------------------------------------------------
    -- Internal Signals
    ----------------------------------------------------------------------------
    
    -- Clock and reset
    signal clk          : std_logic;
    signal reset_n      : std_logic;
    signal vga_clk_en   : std_logic;
    signal game_tick    : std_logic;
    signal frame_tick   : std_logic;
    
    -- VGA signals
    signal pixel_x      : unsigned(9 downto 0);
    signal pixel_y      : unsigned(8 downto 0);
    signal display_on   : std_logic;
    signal vga_frame    : std_logic;
    
    -- Game state
    signal game_state   : game_state_t;
    signal game_active  : std_logic;
    signal score        : unsigned(11 downto 0);
    
    -- Input signals
    signal btn_left     : std_logic;
    signal btn_right    : std_logic;
    signal btn_fire     : std_logic;
    signal btn_swap     : std_logic;
    signal btn_start    : std_logic;
    signal use_random   : std_logic;
    
    -- Random number generator
    signal random_bits  : std_logic_vector(31 downto 0);
    signal random_3     : std_logic_vector(2 downto 0);
    
    -- Path signals
    signal path_query_idx : unsigned(9 downto 0);
    signal path_x       : unsigned(9 downto 0);
    signal path_y       : unsigned(8 downto 0);
    signal path_ready   : std_logic;
    signal render_ball_path_idx : unsigned(9 downto 0);
    signal render_ball_path_x   : unsigned(9 downto 0);
    signal render_ball_path_y   : unsigned(8 downto 0);
    signal coll_path_x  : unsigned(9 downto 0);
    signal coll_path_y  : unsigned(8 downto 0);
    
    -- Ball chain signals
    signal ball_query_idx  : unsigned(5 downto 0);
    signal ball_active     : std_logic;
    signal ball_color      : ball_color_t;
    signal ball_path_pos   : unsigned(9 downto 0);
    signal ball_count      : unsigned(5 downto 0);
    signal chain_head      : unsigned(9 downto 0);
    signal chain_full      : std_logic;
    signal balls_removed   : unsigned(7 downto 0);
    
    -- Ball insertion/removal
    signal insert_enable   : std_logic;
    signal insert_index    : unsigned(5 downto 0);
    signal insert_color    : ball_color_t;
    signal remove_enable   : std_logic;
    signal remove_start    : unsigned(5 downto 0);
    signal remove_count    : unsigned(3 downto 0);
    
    -- Special balls
    signal special_explosion : std_logic;
    signal special_pierce    : std_logic;
    signal explosion_center  : unsigned(5 downto 0);
    signal award_special1    : std_logic;
    signal award_special2    : std_logic;
    
    -- Shooter signals
    signal shooter_angle  : unsigned(8 downto 0);
    signal current_color  : ball_color_t;
    signal next_color     : ball_color_t;
    signal flying_active  : std_logic;
    signal flying_x       : signed(10 downto 0);
    signal flying_y       : signed(9 downto 0);
    signal flying_color   : ball_color_t;
    
    -- Collision signals
    signal collision_hit  : std_logic;
    signal collision_idx  : unsigned(5 downto 0);
    signal coll_query_idx : unsigned(5 downto 0);
    signal coll_ball_x    : unsigned(9 downto 0);
    signal coll_ball_y    : unsigned(8 downto 0);
    
    -- Match detection
    signal match_query_idx : unsigned(5 downto 0);
    signal match_ball_color: ball_color_t;
    signal match_enable    : std_logic;
    signal match_found     : std_logic;
    signal match_busy      : std_logic;
    signal collision_d1    : std_logic := '0';
    signal collision_d2    : std_logic := '0';
    signal collision_idx_hold : unsigned(5 downto 0) := (others => '0');
    
    -- Renderer signals
    signal render_path_idx : unsigned(9 downto 0);
    signal render_ball_idx : unsigned(5 downto 0);
    
    -- VGA output registers
    signal vga_r_reg      : std_logic_vector(3 downto 0);
    signal vga_g_reg      : std_logic_vector(3 downto 0);
    signal vga_b_reg      : std_logic_vector(3 downto 0);

begin

    ----------------------------------------------------------------------------
    -- Clock and Reset
    ----------------------------------------------------------------------------
    clk <= CLOCK_50;
    reset_n <= KEY(0);  -- KEY[0] as reset (active low, directly used)

    ----------------------------------------------------------------------------
    -- Clock Divider
    ----------------------------------------------------------------------------
    clock_div_inst : entity work.clock_divider
        generic map (
            CLK_IN_FREQ    => 24000000,  -- PosedgeOne 24 MHz clock
            VGA_CLK_FREQ   => 24000000,  -- Use 24 MHz as pixel clock (close to 25.175 MHz)
            GAME_TICK_FREQ => 60
        )
        port map (
            clk         => clk,
            reset_n     => reset_n,
            vga_clk_en  => vga_clk_en,
            game_tick   => game_tick,
            anim_tick   => open,
            slow_tick   => open
        );

    ----------------------------------------------------------------------------
    -- VGA Controller
    ----------------------------------------------------------------------------
    vga_inst : entity work.vga_controller
        port map (
            clk         => clk,
            reset_n     => reset_n,
            hsync       => VGA_HS,
            vsync       => VGA_VS,
            pixel_x     => pixel_x,
            pixel_y     => pixel_y,
            display_on  => display_on,
            frame_tick  => frame_tick
        );

    ----------------------------------------------------------------------------
    -- Random Number Generator
    ----------------------------------------------------------------------------
    lfsr_inst : entity work.lfsr_random
        generic map (
            SEED => x"DEADBEEF"
        )
        port map (
            clk       => clk,
            reset_n   => reset_n,
            enable    => '1',
            random    => random_bits,
            random_3  => random_3,
            random_4  => open,
            random_8  => open,
            random_bit => open
        );

    ----------------------------------------------------------------------------
    -- Input Controller
    ----------------------------------------------------------------------------
    input_inst : entity work.input_controller
        generic map (
            CLK_FREQ_HZ => 24000000  -- PosedgeOne 24 MHz clock
        )
        port map (
            clk             => clk,
            reset_n         => reset_n,
            key             => KEY,
            sw              => SW,
            btn_left        => btn_left,
            btn_right       => btn_right,
            btn_fire        => btn_fire,
            btn_swap        => btn_swap,
            btn_start       => btn_start,
            fire_pulse      => open,
            swap_pulse      => open,
            start_pulse     => open,
            use_random_path => use_random,
            game_speed      => open,
            debug_mode      => open
        );

    ----------------------------------------------------------------------------
    -- Path Generator
    ----------------------------------------------------------------------------
    path_inst : entity work.path_generator
        port map (
            clk         => clk,
            reset_n     => reset_n,
            path_index  => path_query_idx,
            path_x      => path_x,
            path_y      => path_y,
            random_seed => random_bits,
            use_random  => use_random,
            path_ready  => path_ready
        );
    
    -- Dedicated path lookup for renderer ball-cache updates.
    path_ball_inst : entity work.path_generator
        port map (
            clk         => clk,
            reset_n     => reset_n,
            path_index  => render_ball_path_idx,
            path_x      => render_ball_path_x,
            path_y      => render_ball_path_y,
            random_seed => random_bits,
            use_random  => use_random,
            path_ready  => open
        );
    
    -- Dedicated path lookup for collision logic.
    -- This avoids arbitration conflicts with renderer path fetches.
    path_coll_inst : entity work.path_generator
        port map (
            clk         => clk,
            reset_n     => reset_n,
            path_index  => ball_path_pos,
            path_x      => coll_path_x,
            path_y      => coll_path_y,
            random_seed => random_bits,
            use_random  => use_random,
            path_ready  => open
        );

    ----------------------------------------------------------------------------
    -- Ball Chain Manager
    ----------------------------------------------------------------------------
    chain_inst : entity work.ball_chain
        port map (
            clk               => clk,
            reset_n           => reset_n,
            game_active       => game_active,
            frame_tick        => frame_tick,
            random_bits       => random_3,
            insert_enable     => insert_enable,
            insert_index      => insert_index,
            insert_color      => insert_color,
            remove_enable     => remove_enable,
            remove_start      => remove_start,
            remove_count      => remove_count,
            special_explosion => special_explosion,
            special_pierce    => special_pierce,
            explosion_center  => explosion_center,
            ball_count        => ball_count,
            chain_head        => chain_head,
            chain_full        => chain_full,
            query_index       => ball_query_idx,
            query_active      => ball_active,
            query_color       => ball_color,
            query_path_pos    => ball_path_pos,
            balls_removed     => balls_removed
        );

    ----------------------------------------------------------------------------
    -- Shooter
    ----------------------------------------------------------------------------
    shooter_inst : entity work.shooter
        port map (
            clk            => clk,
            reset_n        => reset_n,
            game_active    => game_active,
            frame_tick     => frame_tick,
            btn_left       => btn_left,
            btn_right      => btn_right,
            btn_fire       => btn_fire,
            btn_swap       => btn_swap,
            random_bits    => random_3,
            award_special1 => award_special1,
            award_special2 => award_special2,
            shooter_angle  => shooter_angle,
            current_color  => current_color,
            next_color     => next_color,
            flying_active  => flying_active,
            flying_x       => flying_x,
            flying_y       => flying_y,
            flying_color   => flying_color,
            collision_hit  => collision_hit,
            collision_idx  => collision_idx
        );

    ----------------------------------------------------------------------------
    -- Collision Detector
    ----------------------------------------------------------------------------
    collision_inst : entity work.collision_detector
        port map (
            clk           => clk,
            reset_n       => reset_n,
            flying_active => flying_active,
            flying_x      => flying_x,
            flying_y      => flying_y,
            query_index   => coll_query_idx,
            ball_active   => ball_active,
            ball_x        => coll_ball_x,
            ball_y        => coll_ball_y,
            ball_count    => ball_count,
            collision_hit => collision_hit,
            collision_idx => collision_idx,
            frame_tick    => frame_tick
        );
    
    -- Get ball position from path
    coll_ball_x <= coll_path_x;
    coll_ball_y <= coll_path_y;

    ----------------------------------------------------------------------------
    -- Match Remover
    ----------------------------------------------------------------------------
    match_inst : entity work.match_remover
        port map (
            clk           => clk,
            reset_n       => reset_n,
            check_enable  => match_enable,
            check_index   => collision_idx_hold,
            query_index   => match_query_idx,
            ball_active   => ball_active,
            ball_color    => ball_color,
            ball_count    => ball_count,
            remove_enable => remove_enable,
            remove_start  => remove_start,
            remove_count  => remove_count,
            match_found   => match_found,
            match_length  => open,
            busy          => match_busy
        );

    -- Delay match check so chain insertion is committed before scanning matches.
    process(clk, reset_n)
    begin
        if reset_n = '0' then
            collision_d1 <= '0';
            collision_d2 <= '0';
            collision_idx_hold <= (others => '0');
        elsif rising_edge(clk) then
            collision_d1 <= collision_hit;
            collision_d2 <= collision_d1;
            if collision_hit = '1' then
                collision_idx_hold <= collision_idx;
            end if;
        end if;
    end process;
    match_enable <= collision_d2 and not match_busy;
    
    -- Ball insertion on collision
    insert_enable <= collision_hit;
    insert_index <= collision_idx;
    insert_color <= flying_color;
    
    -- Special ball handling
    special_explosion <= '1' when collision_hit = '1' and flying_color = BALL_SPECIAL1 else '0';
    special_pierce    <= '1' when collision_hit = '1' and flying_color = BALL_SPECIAL2 else '0';
    explosion_center  <= collision_idx;

    ----------------------------------------------------------------------------
    -- Game Controller
    ----------------------------------------------------------------------------
    game_ctrl_inst : entity work.game_controller
        port map (
            clk            => clk,
            reset_n        => reset_n,
            frame_tick     => frame_tick,
            start_game     => btn_start,
            chain_full     => chain_full,
            balls_removed  => balls_removed,
            ball_count     => ball_count,
            game_state     => game_state,
            game_active    => game_active,
            score          => score,
            award_special1 => award_special1,
            award_special2 => award_special2,
            student_id1    => STUDENT_ID1,
            student_id2    => STUDENT_ID2,
            hex0           => HEX0,
            hex1           => HEX1,
            hex2           => HEX2,
            hex3           => HEX3,
            hex4           => HEX4,
            hex5           => HEX5
        );

    ----------------------------------------------------------------------------
    -- Pixel Renderer
    ----------------------------------------------------------------------------
    renderer_inst : entity work.pixel_renderer
        port map (
            clk           => clk,
            reset_n       => reset_n,
            pixel_x       => pixel_x,
            pixel_y       => pixel_y,
            display_on    => display_on,
            path_index    => render_path_idx,
            path_x        => path_x,
            path_y        => path_y,
            ball_path_index => render_ball_path_idx,
            ball_path_x   => render_ball_path_x,
            ball_path_y   => render_ball_path_y,
            ball_query_idx=> render_ball_idx,
            ball_active   => ball_active,
            ball_color    => ball_color,
            ball_path_pos => ball_path_pos,
            ball_count    => ball_count,
            shooter_x     => to_unsigned(SHOOTER_X, 10),
            shooter_y     => to_unsigned(SHOOTER_Y, 9),
            shooter_angle => shooter_angle,
            current_color => current_color,
            next_color    => next_color,
            flying_active => flying_active,
            flying_x      => flying_x,
            flying_y      => flying_y,
            flying_color  => flying_color,
            game_state    => game_state,
            red           => vga_r_reg,
            green         => vga_g_reg,
            blue          => vga_b_reg
        );
    
    -- Path query multiplexing
    path_query_idx <= render_path_idx;
    
    -- Ball query arbitration:
    -- 1) collision scan while a shot is flying
    -- 2) match remover while evaluating chain
    -- 3) renderer cache update
    ball_query_idx <= coll_query_idx when flying_active = '1' else
                      match_query_idx when (match_busy = '1' or match_enable = '1') else
                      render_ball_idx;

    ----------------------------------------------------------------------------
    -- VGA Output
    ----------------------------------------------------------------------------
    VGA_R <= vga_r_reg;
    VGA_G <= vga_g_reg;
    VGA_B <= vga_b_reg;

    ----------------------------------------------------------------------------
    -- LED Output (Debug/Status)
    ----------------------------------------------------------------------------
    LEDR(5 downto 0) <= std_logic_vector(ball_count);
    LEDR(6) <= flying_active;
    LEDR(7) <= game_active;
    LEDR(8) <= '1' when game_state = STATE_WIN else '0';
    LEDR(9) <= '1' when game_state = STATE_LOSE else '0';

end architecture structural;
