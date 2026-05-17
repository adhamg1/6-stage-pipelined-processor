
-- 2-bit counter dynamic branch predictor 
-- Target-address calculation happens in the
-- Fetch stage so that predicted-taken branches redirect PC one cycle earlier
-- 
--
-- ------------
--   PRED_ENTRIES = 16  (indexed by PC[3:0] of the branch instruction)
--   Each entry stores:
--     extended 12-bit target address
--      2-bit saturating counter:
--         00 = Strongly Not-Taken
--         01 = Weakly   Not-Taken
--         10 = Weakly   Taken
--         11 = Strongly Taken
--     1-bit valid bit (entry has been allocated)
--
-- ---------
--   On Fetch (i_pc):      lookup entry; predict = valid & state[1]
--                         return target if predicted taken
--   On Update (EX2):      update counter toward actual direction;
--                         target if branch was taken
--

----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.constants_pkg.all;

entity branch_predictor is
    generic (
        PRED_BITS : integer := 4   -- 2^PRED_BITS = number of BTB entries
    );
    port (
        clk          : in  std_logic;
        rst          : in  std_logic;

        -- Fetch-stage lookup
        lookup_pc    : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
        predict_taken: out std_logic;
        predict_tgt  : out std_logic_vector(ADDR_WIDTH-1 downto 0);

        -- EX2-stage update
        upd_valid    : in  std_logic;                                 -- are we gon update? like was the instruction resolved a branch?
        upd_pc       : in  std_logic_vector(ADDR_WIDTH-1 downto 0);   -- PC branch currently resolved ie i am resolving if or no branched and the instr is 5 for examlpe so this is the address of this instr
        upd_taken    : in  std_logic;                                 -- ok so it wasa branch udate is 1 ok the pc address was 25 ok now did we branch so i update states or no?
        upd_tgt      : in  std_logic_vector(ADDR_WIDTH-1 downto 0)    -- wethear yes or no what was the branch target like 100 if yes 50 if yes to store in target table 
    );
end entity branch_predictor;

architecture rtl of branch_predictor is
    type target_arr_t is array (0 to 2**PRED_BITS-1) 
        of std_logic_vector(ADDR_WIDTH-1 downto 0);
    type state_arr_t  is array (0 to 2**PRED_BITS-1)
        of std_logic_vector(1 downto 0);

    signal targets : target_arr_t := (others => (others => '0'));
    signal states  : state_arr_t  := (others => "01");   -- start Weakly NT
    signal valids  : std_logic_vector(2**PRED_BITS-1 downto 0)-- a branxh entry is valid if updated 
                   := (others => '0');

    -- lookup index
    signal lu_idx  : integer range 0 to 2**PRED_BITS-1;-- used in fetch (lookup_pc) 
    signal up_idx  : integer range 0 to 2**PRED_BITS-1; -- used in ex2 (update_pc)
begin

    lu_idx <= to_integer(unsigned(lookup_pc(PRED_BITS-1 downto 0))); -- used in fetch how? the pc goes into it, we put it into the array extracting a single entry
    up_idx <= to_integer(unsigned(upd_pc(PRED_BITS-1 downto 0))); -- used in ex2 same but for update how? goes into the array of target to choose or update the target for a single entry

    -- fetch stage prediction (combinational)
    predict_taken <= valids(lu_idx) and states(lu_idx)(1);-- fi ma m3nah tbos 3al lookup w shoof hal hya valid? tab tamam w bos 3al msb lel states, law 1 zy el 3asl ah w not ll address, law zero fokkak emshy 3ala c+1
    predict_tgt   <= targets(lu_idx); -- gameel enta oltly not? tab ro7ly f nafs el entry shoof el target w ro7lo 3alatool

    -- keda ba2a ana 7attlak w 7asbtlak, law clk aw rst gat han update el gowa el predictor
    -- 
    process(clk, rst)
        variable s : unsigned(1 downto 0);
    begin
        if rst = '1' then
            targets <= (others => (others => '0'));
            states  <= (others => "01");
            valids  <= (others => '0');
        elsif rising_edge(clk) then
            if upd_valid = '1' then
                -- update 2-bit saturating counter
                s := unsigned(states(up_idx));
                if upd_taken = '1' then
                    if s /= "11" then s := s + 1; end if;
                    -- allocate / refresh target entry
                    targets(up_idx) <= upd_tgt;
                    valids(up_idx)  <= '1';
                else
                    if s /= "00" then s := s - 1; end if;
                end if;
                states(up_idx) <= std_logic_vector(s);
            end if;
        end if;
    end process;

end architecture rtl;
