--------------------------------------------------------------------------------
-- Game Controller Module
-- CAD Project - Butterfly Escape
-- 
-- Top-level game state management and coordination between subsystems.
-- Handles game start, win/lose conditions, and score tracking.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.butterfly_escape_pkg.all;

entity game_controller is
    port (
        clk           : in  std_logic;
        reset_n       : in  std_logic;
        
        -- Frame timing
        frame_tick    : in  std_logic;
        
        -- Game start control
        start_game    : in  std_logic;  -- Button to start/restart
        
        -- Chain status
        chain_full    : in  std_logic;  -- Chain reached path end
        balls_removed : in  unsigned(7 downto 0);
        ball_count    : in  unsigned(5 downto 0);
        
        -- Game state output
        game_state    : out game_state_t;
        game_active   : out std_logic;  -- '1' when playing
        
        -- Score output
        score         : out unsigned(11 downto 0);  -- Max 4095
        
        -- Special ball awards
        award_special1 : out std_logic;  -- Explosion ball (every 5 kills)
        award_special2 : out std_logic;  -- Pierce ball (every 10 kills)
        
        -- Student IDs for display (last 2 digits each)
        student_id1   : in  std_logic_vector(7 downto 0);  -- e.g., "41" = 0x29
        student_id2   : in  std_logic_vector(7 downto 0);  -- e.g., "42" = 0x2A
        
        -- 7-segment output (active low for Altera)
        hex0          : out std_logic_vector(6 downto 0);
        hex1          : out std_logic_vector(6 downto 0);
        hex2          : out std_logic_vector(6 downto 0);
        hex3          : out std_logic_vector(6 downto 0);
        hex4          : out std_logic_vector(6 downto 0);
        hex5          : out std_logic_vector(6 downto 0)
    );
end entity game_controller;

architecture rtl of game_controller is

    -- Internal state
    signal state_reg     : game_state_t := STATE_INIT;
    signal score_reg     : unsigned(11 downto 0) := (others => '0');
    signal prev_removed  : unsigned(7 downto 0) := (others => '0');
    
    -- Special ball tracking
    signal kills_since_sp1 : unsigned(3 downto 0) := (others => '0');
    signal kills_since_sp2 : unsigned(3 downto 0) := (others => '0');
    
    -- Start button edge detection (active high from debouncer)
    signal start_prev    : std_logic := '0';
    
    -- Display mode
    signal show_ids      : std_logic := '1';
    
    -- 7-segment patterns for letters (active low)
    constant SEG_L : std_logic_vector(6 downto 0) := "1000111";  -- L
    constant SEG_O : std_logic_vector(6 downto 0) := "1000000";  -- O (same as 0)
    constant SEG_S : std_logic_vector(6 downto 0) := "0010010";  -- S (same as 5)
    constant SEG_E : std_logic_vector(6 downto 0) := "0000110";  -- E
    constant SEG_B : std_logic_vector(6 downto 0) := "0000011";  -- b
    constant SEG_R : std_logic_vector(6 downto 0) := "0101111";  -- r
    constant SEG_D : std_logic_vector(6 downto 0) := "0100001";  -- d
    constant SEG_BLANK : std_logic_vector(6 downto 0) := "1111111";

begin

    ----------------------------------------------------------------------------
    -- Game State Machine
    ----------------------------------------------------------------------------
    process(clk, reset_n)
        variable kills_delta : unsigned(7 downto 0);
    begin
        if reset_n = '0' then
            state_reg <= STATE_INIT;
            score_reg <= (others => '0');
            prev_removed <= (others => '0');
            kills_since_sp1 <= (others => '0');
            kills_since_sp2 <= (others => '0');
            start_prev <= '0';
            show_ids <= '1';
            award_special1 <= '0';
            award_special2 <= '0';
            
        elsif rising_edge(clk) then
            start_prev <= start_game;
            
            -- Default: clear single-cycle signals
            award_special1 <= '0';
            award_special2 <= '0';
            
            case state_reg is
                when STATE_INIT =>
                    -- Show student IDs on 7-segment
                    show_ids <= '1';
                    score_reg <= (others => '0');
                    prev_removed <= (others => '0');
                    kills_since_sp1 <= (others => '0');
                    kills_since_sp2 <= (others => '0');
                    
                    -- Wait for start button (active high from debouncer)
                    if start_game = '1' and start_prev = '0' then
                        state_reg <= STATE_READY;
                    end if;
                
                when STATE_READY =>
                    show_ids <= '0';
                    -- Brief ready state, transition to playing
                    state_reg <= STATE_PLAYING;
                
                when STATE_PLAYING =>
                    -- Update score based on balls removed
                    if balls_removed > prev_removed then
                        kills_delta := balls_removed - prev_removed;
                        score_reg <= score_reg + ("0000" & kills_delta);
                        prev_removed <= balls_removed;
                        
                        -- Track for special ball awards
                        kills_since_sp1 <= kills_since_sp1 + kills_delta(3 downto 0);
                        kills_since_sp2 <= kills_since_sp2 + kills_delta(3 downto 0);
                        
                        -- Award explosion ball every 5 kills
                        if kills_since_sp1 >= SPECIAL_BALL_1 then
                            award_special1 <= '1';
                            -- Safe subtraction with explicit type conversion
                            kills_since_sp1 <= kills_since_sp1 - to_unsigned(SPECIAL_BALL_1, 4);
                        end if;
                        
                        -- Award pierce ball every 10 kills
                        if kills_since_sp2 >= SPECIAL_BALL_2 then
                            award_special2 <= '1';
                            -- Safe subtraction with explicit type conversion
                            kills_since_sp2 <= kills_since_sp2 - to_unsigned(SPECIAL_BALL_2, 4);
                        end if;
                    end if;
                    
                    -- Check win condition
                    if balls_removed >= WIN_SCORE then
                        state_reg <= STATE_WIN;
                    end if;
                    
                    -- Check lose condition
                    if chain_full = '1' then
                        state_reg <= STATE_LOSE;
                    end if;
                
                when STATE_WIN =>
                    -- Display "BOrd" (Win)
                    -- Wait for reset or restart
                    if start_game = '1' and start_prev = '0' then
                        state_reg <= STATE_INIT;
                    end if;
                
                when STATE_LOSE =>
                    -- Display "LOSE"
                    -- Wait for reset or restart
                    if start_game = '1' and start_prev = '0' then
                        state_reg <= STATE_INIT;
                    end if;
                
                when others =>
                    -- Safety fallback
                    state_reg <= STATE_INIT;
                    
            end case;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- 7-Segment Display Control
    ----------------------------------------------------------------------------
    process(state_reg, show_ids, student_id1, student_id2, score_reg)
        variable score_bcd : unsigned(15 downto 0);
        variable digit0, digit1, digit2, digit3 : std_logic_vector(3 downto 0);
    begin
        case state_reg is
            when STATE_INIT | STATE_READY =>
                -- Show student IDs: XX XX (id1 on left, id2 on right)
                hex5 <= to_seven_seg(student_id1(7 downto 4));
                hex4 <= to_seven_seg(student_id1(3 downto 0));
                hex3 <= SEG_BLANK;  -- Separator
                hex2 <= SEG_BLANK;  -- Separator
                hex1 <= to_seven_seg(student_id2(7 downto 4));
                hex0 <= to_seven_seg(student_id2(3 downto 0));
            
            when STATE_PLAYING =>
                -- Show score (rightmost 4 digits)
                -- Simple binary to decimal conversion for first 4 digits
                digit0 := std_logic_vector(score_reg(3 downto 0));
                digit1 := std_logic_vector(score_reg(7 downto 4));
                digit2 := std_logic_vector(score_reg(11 downto 8));
                digit3 := "0000";
                
                hex5 <= SEG_BLANK;
                hex4 <= SEG_BLANK;
                hex3 <= to_seven_seg(digit3);
                hex2 <= to_seven_seg(digit2);
                hex1 <= to_seven_seg(digit1);
                hex0 <= to_seven_seg(digit0);
            
            when STATE_WIN =>
                -- Show "BOrd" (representing Win/Board cleared)
                hex5 <= SEG_B;      -- b
                hex4 <= SEG_O;      -- O
                hex3 <= SEG_R;      -- r
                hex2 <= SEG_D;      -- d
                hex1 <= SEG_BLANK;
                hex0 <= SEG_BLANK;
            
            when STATE_LOSE =>
                -- Show "LOSE"
                hex5 <= SEG_BLANK;
                hex4 <= SEG_BLANK;
                hex3 <= SEG_L;      -- L
                hex2 <= SEG_O;      -- O
                hex1 <= SEG_S;      -- S
                hex0 <= SEG_E;      -- E
            
            when others =>
                -- Safety fallback for synthesis
                hex5 <= SEG_BLANK;
                hex4 <= SEG_BLANK;
                hex3 <= SEG_BLANK;
                hex2 <= SEG_BLANK;
                hex1 <= SEG_BLANK;
                hex0 <= SEG_BLANK;
                
        end case;
    end process;

    ----------------------------------------------------------------------------
    -- Output Assignments
    ----------------------------------------------------------------------------
    game_state  <= state_reg;
    game_active <= '1' when state_reg = STATE_PLAYING else '0';
    score       <= score_reg;

end architecture rtl;
