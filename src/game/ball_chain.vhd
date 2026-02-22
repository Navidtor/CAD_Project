--------------------------------------------------------------------------------
-- Ball Chain Management Module
-- CAD Project - Butterfly Escape
-- 
-- Manages the chain of balls moving along the path.
-- Handles ball insertion, removal, and chain compression.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.butterfly_escape_pkg.all;

entity ball_chain is
    port (
        clk           : in  std_logic;
        reset_n       : in  std_logic;
        
        -- Game control
        game_active   : in  std_logic;
        frame_tick    : in  std_logic;  -- Advance chain each frame
        
        -- Random number for new ball colors
        random_bits   : in  std_logic_vector(2 downto 0);
        
        -- Ball insertion from shooter
        insert_enable : in  std_logic;
        insert_index  : in  unsigned(5 downto 0);  -- Position to insert (0-63)
        insert_color  : in  ball_color_t;
        
        -- Match removal control
        remove_enable : in  std_logic;
        remove_start  : in  unsigned(5 downto 0);  -- Start index of match
        remove_count  : in  unsigned(3 downto 0);  -- Number of balls to remove
        
        -- Special ball effects
        special_explosion : in  std_logic;  -- Explode radius around hit
        special_pierce    : in  std_logic;  -- Remove balls behind hit
        explosion_center  : in  unsigned(5 downto 0);
        
        -- Chain state output
        ball_count    : out unsigned(5 downto 0);  -- Current number of balls
        chain_head    : out unsigned(9 downto 0);  -- Head position on path
        chain_full    : out std_logic;             -- Chain reached end
        
        -- Ball query interface (for rendering and collision)
        query_index   : in  unsigned(5 downto 0);
        query_active  : out std_logic;
        query_color   : out ball_color_t;
        query_path_pos: out unsigned(9 downto 0);  -- Position on path
        
        -- Score tracking
        balls_removed : out unsigned(7 downto 0)   -- Total balls removed
    );
end entity ball_chain;

architecture rtl of ball_chain is

    -- Ball chain storage
    type ball_active_array is array (0 to MAX_BALLS-1) of std_logic;
    type ball_color_array is array (0 to MAX_BALLS-1) of ball_color_t;
    type ball_pos_array is array (0 to MAX_BALLS-1) of unsigned(9 downto 0);
    
    signal active_reg   : ball_active_array := (others => '0');
    signal color_reg    : ball_color_array := (others => BALL_NONE);
    signal path_pos_reg : ball_pos_array := (others => (others => '0'));
    
    -- Chain management
    signal count_reg     : unsigned(5 downto 0) := (others => '0');
    signal head_pos_reg  : unsigned(9 downto 0) := (others => '0');
    signal spawn_timer   : unsigned(7 downto 0) := (others => '0');
    signal removed_reg   : unsigned(7 downto 0) := (others => '0');
    
    -- State machine for chain operations
    type chain_state_t is (
        CHAIN_IDLE,
        CHAIN_SPAWN,
        CHAIN_MOVE,
        CHAIN_INSERT,
        CHAIN_REMOVE,
        CHAIN_COMPRESS,
        CHAIN_SPECIAL
    );
    signal chain_state : chain_state_t := CHAIN_IDLE;
    
    -- Working registers for operations
    signal op_index : unsigned(5 downto 0) := (others => '0');
    signal op_count : unsigned(3 downto 0) := (others => '0');
    
    -- Ball spacing on path (in path units)
    constant BALL_SPACING : unsigned(9 downto 0) := to_unsigned(8, 10);
    constant CHAIN_SPEED_U : unsigned(9 downto 0) := to_unsigned(CHAIN_SPEED, 10);
    constant PATH_END_POS  : unsigned(9 downto 0) := to_unsigned(PATH_POINTS - 1, 10);

begin

    ----------------------------------------------------------------------------
    -- Main Chain State Machine
    ----------------------------------------------------------------------------
    process(clk, reset_n)
        variable next_color : ball_color_t;
        variable temp_active : ball_active_array;
        variable temp_color : ball_color_array;
        variable temp_pos : ball_pos_array;
        variable write_idx : integer;
        variable tail_idx : integer;
        variable insert_idx : integer;
    begin
        if reset_n = '0' then
            -- Reset all state
            for i in 0 to MAX_BALLS-1 loop
                active_reg(i) <= '0';
                color_reg(i) <= BALL_NONE;
                path_pos_reg(i) <= (others => '0');
            end loop;
            count_reg <= (others => '0');
            head_pos_reg <= (others => '0');
            spawn_timer <= (others => '0');
            removed_reg <= (others => '0');
            chain_state <= CHAIN_IDLE;
            op_index <= (others => '0');
            op_count <= (others => '0');
            
        elsif rising_edge(clk) then
            case chain_state is
                when CHAIN_IDLE =>
                    if game_active = '1' then
                        if frame_tick = '1' then
                            chain_state <= CHAIN_MOVE;
                        elsif insert_enable = '1' then
                            chain_state <= CHAIN_INSERT;
                            op_index <= insert_index;
                        elsif remove_enable = '1' then
                            chain_state <= CHAIN_REMOVE;
                            op_index <= remove_start;
                            op_count <= remove_count;
                        elsif special_explosion = '1' or special_pierce = '1' then
                            chain_state <= CHAIN_SPECIAL;
                            op_index <= explosion_center;
                        end if;
                    end if;
                
                when CHAIN_MOVE =>
                    -- Move all balls forward on the path
                    temp_pos := path_pos_reg;
                    for i in 0 to MAX_BALLS-1 loop
                        if active_reg(i) = '1' then
                            -- Saturate at path end so out-of-range indexing never occurs.
                            if temp_pos(i) >= PATH_END_POS then
                                temp_pos(i) := PATH_END_POS;
                            elsif temp_pos(i) + CHAIN_SPEED_U >= PATH_END_POS then
                                temp_pos(i) := PATH_END_POS;
                            else
                                temp_pos(i) := temp_pos(i) + CHAIN_SPEED_U;
                            end if;
                        end if;
                    end loop;
                    
                    -- Keep ball spacing when front balls stall near the end of path.
                    for i in 1 to MAX_BALLS-1 loop
                        if active_reg(i) = '1' and active_reg(i-1) = '1' then
                            if temp_pos(i) + BALL_SPACING > temp_pos(i-1) then
                                if temp_pos(i-1) > BALL_SPACING then
                                    temp_pos(i) := temp_pos(i-1) - BALL_SPACING;
                                else
                                    temp_pos(i) := (others => '0');
                                end if;
                            end if;
                        end if;
                    end loop;
                    
                    -- Commit updated positions.
                    for i in 0 to MAX_BALLS-1 loop
                        path_pos_reg(i) <= temp_pos(i);
                    end loop;
                    
                    -- Update head position
                    if count_reg > 0 then
                        head_pos_reg <= temp_pos(0);
                    end if;
                    
                    -- Check spawn timer
                    if spawn_timer >= SPAWN_INTERVAL then
                        spawn_timer <= (others => '0');
                        chain_state <= CHAIN_SPAWN;
                    else
                        spawn_timer <= spawn_timer + 1;
                        chain_state <= CHAIN_IDLE;
                    end if;
                
                when CHAIN_SPAWN =>
                    -- Add new ball at the tail of the chain.
                    if count_reg < MAX_BALLS then
                        -- Generate random color (1-4)
                        case random_bits(1 downto 0) is
                            when "00" => next_color := BALL_RED;
                            when "01" => next_color := BALL_GREEN;
                            when "10" => next_color := BALL_BLUE;
                            when others => next_color := BALL_YELLOW;
                        end case;
                        
                        -- Add to end of chain
                        active_reg(to_integer(count_reg)) <= '1';
                        color_reg(to_integer(count_reg)) <= next_color;
                        
                        if count_reg = 0 then
                            path_pos_reg(to_integer(count_reg)) <= (others => '0');
                        else
                            tail_idx := to_integer(count_reg) - 1;
                            if path_pos_reg(tail_idx) > BALL_SPACING then
                                path_pos_reg(to_integer(count_reg)) <= path_pos_reg(tail_idx) - BALL_SPACING;
                            else
                                path_pos_reg(to_integer(count_reg)) <= (others => '0');
                            end if;
                        end if;
                        
                        count_reg <= count_reg + 1;
                    end if;
                    chain_state <= CHAIN_IDLE;
                
                when CHAIN_INSERT =>
                    -- Insert a ball at the specified position
                    -- Shift all balls from insert point to end
                    if count_reg < MAX_BALLS then
                        insert_idx := to_integer(op_index);
                        if insert_idx > to_integer(count_reg) then
                            insert_idx := to_integer(count_reg);
                        end if;
                        
                        -- Shift balls after insertion point
                        for i in MAX_BALLS-1 downto 1 loop
                            if i > insert_idx then
                                active_reg(i) <= active_reg(i-1);
                                color_reg(i) <= color_reg(i-1);
                                path_pos_reg(i) <= path_pos_reg(i-1);
                            end if;
                        end loop;
                        
                        -- Insert new ball
                        active_reg(insert_idx) <= '1';
                        color_reg(insert_idx) <= insert_color;
                        
                        -- Position between neighbors
                        if insert_idx > 0 then
                            path_pos_reg(insert_idx) <= path_pos_reg(insert_idx - 1);
                        else
                            path_pos_reg(insert_idx) <= head_pos_reg;
                        end if;
                        
                        count_reg <= count_reg + 1;
                    end if;
                    chain_state <= CHAIN_IDLE;
                
                when CHAIN_REMOVE =>
                    -- Remove specified number of balls starting at op_index
                    if op_count > 0 then
                        -- Mark balls as inactive
                        for i in 0 to MAX_BALLS-1 loop
                            if i >= to_integer(op_index) and 
                               i < to_integer(op_index) + to_integer(op_count) and
                               i < to_integer(count_reg) then
                                active_reg(i) <= '0';
                            end if;
                        end loop;
                        
                        removed_reg <= removed_reg + ("0000" & op_count);
                        chain_state <= CHAIN_COMPRESS;
                    else
                        chain_state <= CHAIN_IDLE;
                    end if;
                
                when CHAIN_COMPRESS =>
                    -- Compress the chain by removing gaps
                    temp_active := active_reg;
                    temp_color := color_reg;
                    temp_pos := path_pos_reg;
                    
                    -- Compact array: remove inactive entries
                    write_idx := 0;
                    for i in 0 to MAX_BALLS-1 loop
                        if temp_active(i) = '1' then
                            active_reg(write_idx) <= '1';
                            color_reg(write_idx) <= temp_color(i);
                            path_pos_reg(write_idx) <= temp_pos(i);
                            write_idx := write_idx + 1;
                        end if;
                    end loop;
                    
                    -- Clear remaining slots
                    for i in 0 to MAX_BALLS-1 loop
                        if i >= write_idx then
                            active_reg(i) <= '0';
                            color_reg(i) <= BALL_NONE;
                            path_pos_reg(i) <= (others => '0');
                        end if;
                    end loop;
                    
                    count_reg <= to_unsigned(write_idx, 6);
                    chain_state <= CHAIN_IDLE;
                
                when CHAIN_SPECIAL =>
                    -- Handle special ball effects
                    if special_explosion = '1' then
                        -- Remove 3 balls centered on hit point
                        for i in 0 to MAX_BALLS-1 loop
                            if i >= to_integer(op_index) - 1 and 
                               i <= to_integer(op_index) + 1 and
                               active_reg(i) = '1' then
                                active_reg(i) <= '0';
                            end if;
                        end loop;
                        removed_reg <= removed_reg + 3;
                    elsif special_pierce = '1' then
                        -- Remove 6 balls behind hit point
                        for i in 0 to MAX_BALLS-1 loop
                            if i >= to_integer(op_index) and 
                               i < to_integer(op_index) + 6 and
                               active_reg(i) = '1' then
                                active_reg(i) <= '0';
                            end if;
                        end loop;
                        removed_reg <= removed_reg + 6;
                    end if;
                    chain_state <= CHAIN_COMPRESS;
                
                when others =>
                    -- Safety fallback
                    chain_state <= CHAIN_IDLE;
                
            end case;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Ball Query Output
    ----------------------------------------------------------------------------
    process(query_index, active_reg, color_reg, path_pos_reg)
    begin
        if to_integer(query_index) < MAX_BALLS then
            query_active <= active_reg(to_integer(query_index));
            query_color <= color_reg(to_integer(query_index));
            query_path_pos <= path_pos_reg(to_integer(query_index));
        else
            query_active <= '0';
            query_color <= BALL_NONE;
            query_path_pos <= (others => '0');
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Output Assignments
    ----------------------------------------------------------------------------
    ball_count <= count_reg;
    chain_head <= head_pos_reg;
    -- Lose only when the path head is at the end and no room remains for new balls.
    chain_full <= '1' when count_reg = to_unsigned(MAX_BALLS, count_reg'length) and
                           head_pos_reg >= PATH_END_POS else '0';
    balls_removed <= removed_reg;

end architecture rtl;
