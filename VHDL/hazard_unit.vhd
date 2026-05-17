
library ieee;
use ieee.std_logic_1164.all;
use work.constants_pkg.all;

entity hazard_unit is
    port (
        -- loaduse detection
        id_rs1       : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
        id_rs2       : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);

        ex1_is_load  : in  std_logic;
        ex1_rd       : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
        ex1_reg_we   : in  std_logic;

        ex2_is_load  : in  std_logic;
        ex2_rd       : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
        ex2_reg_we   : in  std_logic;

        -- structural hazard 
        mem_busy     : in  std_logic;     -- any stage downstream wants the memory

        -- control hazard
        branch_taken : in  std_logic;

        -- outputs
        stall_if     : out std_logic;     -- freeze pc and if/id by zeroing the write enable in if/d
        stall_id     : out std_logic;     -- freeze id/ex1 (inject bubble)
        flush_if_id  : out std_logic;     -- clear if/id
        flush_id_ex1 : out std_logic      -- clear id/ex1
    );
end entity hazard_unit;

architecture rtl of hazard_unit is
    signal load_use_ex1 : std_logic;
    signal load_use_ex2 : std_logic;
    signal load_use     : std_logic;
begin
    load_use_ex1 <= '1' when (ex1_is_load = '1' and ex1_reg_we = '1' and
                              (ex1_rd = id_rs1 or ex1_rd = id_rs2))
                    else '0';

    load_use_ex2 <= '1' when (ex2_is_load = '1' and ex2_reg_we = '1' and
                              (ex2_rd = id_rs1 or ex2_rd = id_rs2))
                    else '0';

    load_use <= load_use_ex1 or load_use_ex2;

    --  whenever there is mem_busy or a load use, freeze (we=0) the pc and the f/d pipeline register 
    stall_if     <= mem_busy or load_use;

   -- now insert a bubble in the d/e pipeline register if there is a load use, this is done by stalling the id/ex1 pipeline register for one cycle and zeroing the control signals in the id/ex1 
   --register so that it becomes a NOP, then when the load instruction reaches ex2 stage the 
   --value will be forwarded from the wb_data to the ex1 stage and the consumer instruction will get the correct value when it reaches ex1 stage without any need to stall for another cycle
   -- mel a5r  sabet el fel pc w if/id w safar el id/ex1
    stall_id     <= load_use or mem_busy;

    -- hena safar el if/id w el id/ex1 brancch 8alat ya3ny
    
    flush_if_id  <= branch_taken;
    flush_id_ex1 <= branch_taken;
end architecture rtl;
