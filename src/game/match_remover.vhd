--------------------------------------------------------------------------------
-- Match Remover Module
-- CAD Project - Butterfly Escape
-- 
-- Detects sequences of 3 or more same-colored balls and triggers removal.
-- Operates after a ball is inserted into the chain.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.butterfly_escape_pkg.all;

entity match_remover is
    port (
        clk            : in  std_logic;
        reset_n        : in  std_logic;
        
        -- Trigger match check
        check_enable   : in  std_logic;
        check_index    : in  unsigned(5 downto 0);  -- Where ball was inserted
        
        -- Ball chain query interface
        query_index    : out unsigned(5 downto 0);
        ball_active    : in  std_logic;
        ball_color     : in  ball_color_t;
        ball_count     : in  unsigned(5 downto 0);
        
        -- Remove command output
        remove_enable  : out std_logic;
        remove_start   : out unsigned(5 downto 0);
        remove_count   : out unsigned(3 downto 0);
        
        -- Match statistics
        match_found    : out std_logic;
        match_length   : out unsigned(3 downto 0);
        
        -- Busy status
        busy           : out std_logic
    );
end entity match_remover;

architecture rtl of match_remover is

    -- State machine
    type match_state_t is (
        MATCH_IDLE,
        MATCH_SCAN_LEFT,
        MATCH_SCAN_RIGHT,
        MATCH_EVALUATE,
        MATCH_REMOVE,
        MATCH_CHAIN_CHECK,
        MATCH_DONE
    );
    signal match_state : match_state_t := MATCH_IDLE;
    
    -- Scanning registers
    signal center_index  : unsigned(5 downto 0) := (others => '0');
    signal center_color  : ball_color_t := BALL_NONE;
    signal scan_index    : unsigned(5 downto 0) := (others => '0');
    
    -- Match range
    signal match_start   : unsigned(5 downto 0) := (others => '0');
    signal match_end     : unsigned(5 downto 0) := (others => '0');
    signal match_len     : unsigned(3 downto 0) := (others => '0');
    
    -- Working registers
    signal query_reg     : unsigned(5 downto 0) := (others => '0');
    signal wait_cycles   : unsigned(1 downto 0) := (others => '0');
    
    -- Chain reaction tracking
    signal chain_count   : unsigned(2 downto 0) := (others => '0');
    constant MAX_CHAINS  : unsigned(2 downto 0) := to_unsigned(5, 3);

begin

    ----------------------------------------------------------------------------
    -- Match Detection State Machine
    -- Scans left and right from insertion point to find matching colors
    ----------------------------------------------------------------------------
    process(clk, reset_n)
        variable current_len : unsigned(3 downto 0);
    begin
        if reset_n = '0' then
            match_state <= MATCH_IDLE;
            center_index <= (others => '0');
            center_color <= BALL_NONE;
            scan_index <= (others => '0');
            match_start <= (others => '0');
            match_end <= (others => '0');
            match_len <= (others => '0');
            remove_enable <= '0';
            remove_start <= (others => '0');
            remove_count <= (others => '0');
            match_found <= '0';
            match_length <= (others => '0');
            busy <= '0';
            query_reg <= (others => '0');
            wait_cycles <= (others => '0');
            chain_count <= (others => '0');
            
        elsif rising_edge(clk) then
            -- Default single-cycle signals
            remove_enable <= '0';
            match_found <= '0';
            
            case match_state is
                when MATCH_IDLE =>
                    busy <= '0';
                    chain_count <= (others => '0');
                    
                    if check_enable = '1' then
                        busy <= '1';
                        center_index <= check_index;
                        scan_index <= check_index;
                        match_start <= check_index;
                        match_end <= check_index;
                        query_reg <= check_index;
                        wait_cycles <= "11";  -- Wait for query result
                        match_state <= MATCH_SCAN_LEFT;
                    end if;
                
                when MATCH_SCAN_LEFT =>
                    if wait_cycles > 0 then
                        wait_cycles <= wait_cycles - 1;
                        
                        -- First query gets center color
                        if wait_cycles = "01" and query_reg = center_index then
                            center_color <= ball_color;
                        end if;
                    else
                        -- Check if current ball matches center
                        if ball_active = '1' and ball_color = center_color then
                            match_start <= scan_index;
                            
                            -- Continue scanning left
                            if scan_index > 0 then
                                scan_index <= scan_index - 1;
                                query_reg <= scan_index - 1;
                                wait_cycles <= "10";
                            else
                                -- Reached beginning, scan right
                                scan_index <= center_index;
                                query_reg <= center_index + 1;
                                wait_cycles <= "10";
                                match_state <= MATCH_SCAN_RIGHT;
                            end if;
                        else
                            -- No more matches, scan right
                            scan_index <= center_index;
                            query_reg <= center_index + 1;
                            wait_cycles <= "10";
                            match_state <= MATCH_SCAN_RIGHT;
                        end if;
                    end if;
                    
                    -- Initialize scan from center-1
                    if match_state = MATCH_SCAN_LEFT and wait_cycles = "10" and scan_index = center_index then
                        if center_index > 0 then
                            scan_index <= center_index - 1;
                            query_reg <= center_index - 1;
                        else
                            -- Can't go left, go right
                            query_reg <= center_index + 1;
                            match_state <= MATCH_SCAN_RIGHT;
                        end if;
                    end if;
                
                when MATCH_SCAN_RIGHT =>
                    if wait_cycles > 0 then
                        wait_cycles <= wait_cycles - 1;
                    else
                        -- Check if current ball matches
                        if ball_active = '1' and ball_color = center_color then
                            match_end <= scan_index;
                            
                            -- Continue scanning right
                            if scan_index < ball_count - 1 then
                                scan_index <= scan_index + 1;
                                query_reg <= scan_index + 1;
                                wait_cycles <= "10";
                            else
                                -- Reached end
                                match_state <= MATCH_EVALUATE;
                            end if;
                        else
                            -- No more matches
                            match_state <= MATCH_EVALUATE;
                        end if;
                    end if;
                    
                    -- Initialize right scan
                    if match_state = MATCH_SCAN_RIGHT and wait_cycles = "10" and scan_index = center_index then
                        if center_index < ball_count - 1 then
                            scan_index <= center_index + 1;
                        else
                            match_state <= MATCH_EVALUATE;
                        end if;
                    end if;
                
                when MATCH_EVALUATE =>
                    -- Calculate match length (truncate to 4 bits, max 15)
                    current_len := (match_end(3 downto 0) - match_start(3 downto 0)) + 1;
                    match_len <= current_len;
                    
                    if current_len >= 3 then
                        -- Found a match of 3 or more!
                        match_found <= '1';
                        match_length <= current_len;
                        match_state <= MATCH_REMOVE;
                    else
                        match_state <= MATCH_DONE;
                    end if;
                
                when MATCH_REMOVE =>
                    -- Trigger ball removal
                    remove_enable <= '1';
                    remove_start <= match_start;
                    remove_count <= match_len;
                    
                    -- Check for chain reactions
                    if chain_count < MAX_CHAINS then
                        chain_count <= chain_count + 1;
                        match_state <= MATCH_CHAIN_CHECK;
                    else
                        match_state <= MATCH_DONE;
                    end if;
                
                when MATCH_CHAIN_CHECK =>
                    -- After removal, check if new matches formed
                    -- The balls will have shifted, so check around the removal point
                    wait_cycles <= "11";
                    
                    -- New center is where removed balls started
                    if match_start < ball_count then
                        center_index <= match_start;
                        query_reg <= match_start;
                        match_start <= match_start;
                        match_end <= match_start;
                        match_state <= MATCH_SCAN_LEFT;
                    else
                        match_state <= MATCH_DONE;
                    end if;
                
                when MATCH_DONE =>
                    busy <= '0';
                    match_state <= MATCH_IDLE;
                
                when others =>
                    -- Safety fallback
                    match_state <= MATCH_IDLE;
                    
            end case;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Query Output
    ----------------------------------------------------------------------------
    query_index <= query_reg;

end architecture rtl;
