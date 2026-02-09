--------------------------------------------------------------------------------
-- LFSR Random Number Generator
-- CAD Project - Butterfly Escape
-- 
-- 32-bit maximal length Linear Feedback Shift Register for pseudo-random
-- number generation. Used for ball colors and random path generation.
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity lfsr_random is
    generic (
        -- Initial seed value (must not be all zeros for XNOR version)
        SEED : std_logic_vector(31 downto 0) := x"DEADBEEF"
    );
    port (
        clk       : in  std_logic;
        reset_n   : in  std_logic;
        
        -- Enable signal (advances LFSR each clock when high)
        enable    : in  std_logic;
        
        -- Random output
        random    : out std_logic_vector(31 downto 0);
        
        -- Convenience outputs for common uses
        random_3  : out std_logic_vector(2 downto 0);   -- 3 bits (0-7)
        random_4  : out std_logic_vector(3 downto 0);   -- 4 bits (0-15)
        random_8  : out std_logic_vector(7 downto 0);   -- 8 bits (0-255)
        random_bit: out std_logic                        -- Single random bit
    );
end entity lfsr_random;

architecture rtl of lfsr_random is

    -- LFSR register
    signal lfsr_reg : std_logic_vector(31 downto 0) := SEED;
    
    -- Feedback calculation (XNOR taps at bits 31, 21, 1, 0)
    -- This creates a maximal length sequence of 2^32 - 1 states
    function lfsr32_next(x : std_logic_vector(31 downto 0)) 
        return std_logic_vector is
        variable feedback : std_logic;
    begin
        feedback := x(0) xnor x(1) xnor x(21) xnor x(31);
        return x(30 downto 0) & feedback;
    end function;

begin

    ----------------------------------------------------------------------------
    -- LFSR Update Process
    ----------------------------------------------------------------------------
    process(clk, reset_n)
    begin
        if reset_n = '0' then
            lfsr_reg <= SEED;
        elsif rising_edge(clk) then
            if enable = '1' then
                lfsr_reg <= lfsr32_next(lfsr_reg);
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------
    -- Output Assignments
    ----------------------------------------------------------------------------
    random     <= lfsr_reg;
    random_3   <= lfsr_reg(2 downto 0);
    random_4   <= lfsr_reg(3 downto 0);
    random_8   <= lfsr_reg(7 downto 0);
    random_bit <= lfsr_reg(0);

end architecture rtl;
