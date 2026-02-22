--------------------------------------------------------------------------------
-- Path Generator Module
-- CAD Project - Butterfly Escape
-- 
-- Generates and stores the closed curve path for ball movement.
-- Supports both fixed and random path generation.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.butterfly_escape_pkg.all;

entity path_generator is
    port (
        clk         : in  std_logic;
        reset_n     : in  std_logic;
        
        -- Path query interface
        path_index  : in  unsigned(9 downto 0);  -- 0 to PATH_POINTS-1
        path_x      : out unsigned(9 downto 0);  -- X coordinate (0-639)
        path_y      : out unsigned(8 downto 0);  -- Y coordinate (0-479)
        
        -- Random seed for optional random path
        random_seed : in  std_logic_vector(31 downto 0);
        use_random  : in  std_logic;  -- '1' for random path generation
        
        -- Path generation status
        path_ready  : out std_logic
    );
end entity path_generator;

architecture rtl of path_generator is
    
    -- Path lookup table stored in block RAM
    type path_x_rom_t is array (0 to PATH_POINTS-1) of unsigned(9 downto 0);
    type path_y_rom_t is array (0 to PATH_POINTS-1) of unsigned(8 downto 0);
    
    -- Generate a spiral/snake path that covers the screen
    -- This creates a closed loop path
    function generate_spiral_path_x return path_x_rom_t is
        variable path : path_x_rom_t;
        variable segment : integer;
        variable seg_pos : integer;
        variable points_per_segment : integer := PATH_POINTS / 8;
    begin
        for i in 0 to PATH_POINTS-1 loop
            segment := i / points_per_segment;
            seg_pos := i mod points_per_segment;
            
            case segment is
                when 0 => -- Top edge, left to right
                    path(i) := to_unsigned(60 + (seg_pos * 520 / points_per_segment), 10);
                when 1 => -- Right side going down-left
                    path(i) := to_unsigned(580 - (seg_pos * 200 / points_per_segment), 10);
                when 2 => -- Middle right to middle
                    path(i) := to_unsigned(380 - (seg_pos * 60 / points_per_segment), 10);
                when 3 => -- Middle going down-left
                    path(i) := to_unsigned(320 - (seg_pos * 60 / points_per_segment), 10);
                when 4 => -- Lower middle going down
                    path(i) := to_unsigned(260 - (seg_pos * 100 / points_per_segment), 10);
                when 5 => -- Lower left going up
                    path(i) := to_unsigned(160 - (seg_pos * 40 / points_per_segment), 10);
                when 6 => -- Left side going up
                    path(i) := to_unsigned(120 - (seg_pos * 40 / points_per_segment), 10);
                when 7 => -- Top left back to start
                    path(i) := to_unsigned(80 - (seg_pos * 20 / points_per_segment), 10);
                when others =>
                    path(i) := to_unsigned(60, 10);
            end case;
        end loop;
        return path;
    end function;
    
    function generate_spiral_path_y return path_y_rom_t is
        variable path : path_y_rom_t;
        variable segment : integer;
        variable seg_pos : integer;
        variable points_per_segment : integer := PATH_POINTS / 8;
    begin
        for i in 0 to PATH_POINTS-1 loop
            segment := i / points_per_segment;
            seg_pos := i mod points_per_segment;
            
            case segment is
                when 0 => -- Top edge
                    path(i) := to_unsigned(60, 9);
                when 1 => -- Going down
                    path(i) := to_unsigned(60 + (seg_pos * 150 / points_per_segment), 9);
                when 2 => -- Continue down-left
                    path(i) := to_unsigned(210 + (seg_pos * 60 / points_per_segment), 9);
                when 3 => -- Going further down
                    path(i) := to_unsigned(270 + (seg_pos * 80 / points_per_segment), 9);
                when 4 => -- Lower section
                    path(i) := to_unsigned(350 + (seg_pos * 60 / points_per_segment), 9);
                when 5 => -- Going back up
                    path(i) := to_unsigned(410 - (seg_pos * 100 / points_per_segment), 9);
                when 6 => -- Continue up
                    path(i) := to_unsigned(310 - (seg_pos * 150 / points_per_segment), 9);
                when 7 => -- Back to start
                    path(i) := to_unsigned(160 - (seg_pos * 100 / points_per_segment), 9);
                when others =>
                    path(i) := to_unsigned(60, 9);
            end case;
        end loop;
        return path;
    end function;
    
    -- Initialize path with a snake-like pattern
    signal path_x_rom : path_x_rom_t;
    signal path_y_rom : path_y_rom_t;
    
    -- State for path initialization
    type init_state_t is (INIT_IDLE, INIT_FIXED, INIT_RANDOM, INIT_DONE);
    signal init_state : init_state_t := INIT_IDLE;
    signal init_index : unsigned(9 downto 0) := (others => '0');
    
    -- LFSR for random path generation
    signal lfsr_reg : std_logic_vector(31 downto 0) := x"DEADBEEF";
    
    -- Output registers
    signal path_x_reg : unsigned(9 downto 0) := (others => '0');
    signal path_y_reg : unsigned(8 downto 0) := (others => '0');
    signal ready_reg  : std_logic := '0';

    -- Pre-computed fixed path (spiral snake pattern)
    type fixed_path_t is array (0 to 15) of integer;
    constant CTRL_X : fixed_path_t := (60, 580, 580, 500, 400, 200, 100, 100, 200, 400, 500, 400, 200, 100, 60, 60);
    constant CTRL_Y : fixed_path_t := (60, 60, 200, 250, 200, 200, 250, 350, 400, 400, 350, 300, 350, 420, 380, 60);
    constant CTRL_COUNT : integer := 16;
    constant SEGMENT_POINTS : integer := PATH_POINTS / CTRL_COUNT;
    
begin

    ----------------------------------------------------------------------------
    -- Path Initialization State Machine
    ----------------------------------------------------------------------------
    process(clk, reset_n)
        variable ctrl_idx : integer;
        variable next_ctrl_idx : integer;
        variable local_t : integer;
        variable x_interp, y_interp : integer;
        variable rand : std_logic_vector(31 downto 0);
    begin
        if reset_n = '0' then
            init_state <= INIT_IDLE;
            init_index <= (others => '0');
            ready_reg <= '0';
            lfsr_reg <= random_seed;
        elsif rising_edge(clk) then
            case init_state is
                when INIT_IDLE =>
                    init_index <= (others => '0');
                    lfsr_reg <= random_seed;
                    if use_random = '1' then
                        init_state <= INIT_RANDOM;
                    else
                        init_state <= INIT_FIXED;
                    end if;
                    ready_reg <= '0';
                
                when INIT_FIXED =>
                    -- Generate fixed spiral path using linear interpolation
                    -- between control points
                    ctrl_idx := to_integer(init_index) / SEGMENT_POINTS;
                    if ctrl_idx >= CTRL_COUNT then
                        ctrl_idx := CTRL_COUNT - 1;
                    end if;
                    next_ctrl_idx := (ctrl_idx + 1) mod CTRL_COUNT;
                    local_t := (to_integer(init_index) mod SEGMENT_POINTS) * 16 / SEGMENT_POINTS;
                    
                    -- Linear interpolation between control points.
                    -- Last segment closes the loop by interpolating from CTRL(15) to CTRL(0).
                    x_interp := CTRL_X(ctrl_idx) + (CTRL_X(next_ctrl_idx) - CTRL_X(ctrl_idx)) * local_t / 16;
                    y_interp := CTRL_Y(ctrl_idx) + (CTRL_Y(next_ctrl_idx) - CTRL_Y(ctrl_idx)) * local_t / 16;
                    
                    -- Clamp to screen bounds
                    if x_interp < 20 then x_interp := 20; end if;
                    if x_interp > 620 then x_interp := 620; end if;
                    if y_interp < 20 then y_interp := 20; end if;
                    if y_interp > 460 then y_interp := 460; end if;
                    
                    path_x_rom(to_integer(init_index)) <= to_unsigned(x_interp, 10);
                    path_y_rom(to_integer(init_index)) <= to_unsigned(y_interp, 9);
                    
                    if init_index = PATH_POINTS - 1 then
                        init_state <= INIT_DONE;
                    else
                        init_index <= init_index + 1;
                    end if;
                
                when INIT_RANDOM =>
                    -- Generate random path with constraints
                    rand := lfsr32(lfsr_reg);
                    lfsr_reg <= rand;
                    
                    -- Use LFSR to add variation to base path
                    ctrl_idx := to_integer(init_index) / SEGMENT_POINTS;
                    if ctrl_idx >= CTRL_COUNT then
                        ctrl_idx := CTRL_COUNT - 1;
                    end if;
                    next_ctrl_idx := (ctrl_idx + 1) mod CTRL_COUNT;
                    local_t := (to_integer(init_index) mod SEGMENT_POINTS) * 16 / SEGMENT_POINTS;
                    
                    x_interp := CTRL_X(ctrl_idx) + (CTRL_X(next_ctrl_idx) - CTRL_X(ctrl_idx)) * local_t / 16;
                    y_interp := CTRL_Y(ctrl_idx) + (CTRL_Y(next_ctrl_idx) - CTRL_Y(ctrl_idx)) * local_t / 16;
                    
                    -- Add random offset (-32 to +31)
                    x_interp := x_interp + to_integer(signed(rand(5 downto 0)));
                    y_interp := y_interp + to_integer(signed(rand(11 downto 6)));
                    
                    -- Clamp to screen bounds
                    if x_interp < 30 then x_interp := 30; end if;
                    if x_interp > 610 then x_interp := 610; end if;
                    if y_interp < 30 then y_interp := 30; end if;
                    if y_interp > 450 then y_interp := 450; end if;
                    
                    path_x_rom(to_integer(init_index)) <= to_unsigned(x_interp, 10);
                    path_y_rom(to_integer(init_index)) <= to_unsigned(y_interp, 9);
                    
                    if init_index = PATH_POINTS - 1 then
                        init_state <= INIT_DONE;
                    else
                        init_index <= init_index + 1;
                    end if;
                
                when INIT_DONE =>
                    ready_reg <= '1';
                    -- Stay in done state until reset
                
                when others =>
                    -- Safety fallback
                    init_state <= INIT_IDLE;
                    
            end case;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Path Lookup (Registered for timing)
    ----------------------------------------------------------------------------
    process(path_index, path_x_rom, path_y_rom)
    begin
        if to_integer(path_index) < PATH_POINTS then
            path_x_reg <= path_x_rom(to_integer(path_index));
            path_y_reg <= path_y_rom(to_integer(path_index));
        else
            path_x_reg <= (others => '0');
            path_y_reg <= (others => '0');
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Output Assignments
    ----------------------------------------------------------------------------
    path_x     <= path_x_reg;
    path_y     <= path_y_reg;
    path_ready <= ready_reg;

end architecture rtl;
