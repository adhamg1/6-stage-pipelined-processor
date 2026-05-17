
library ieee;
use ieee.std_logic_1164.all;
use work.constants_pkg.all;

entity forwarding_unit is
    port (
        id_rs1        : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0); --
        id_rs2        : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
-- ordered 3ashan law load r1 ba3diha add r1 ba3dha rad mn r1
        ex2_we        : in  std_logic;
        ex2_rd        : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);

        mem_we        : in  std_logic;
        mem_rd        : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);

        wb_we         : in  std_logic;
        wb_rd         : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);

        fwd_a         : out std_logic_vector(1 downto 0);
        fwd_b         : out std_logic_vector(1 downto 0)
    );
end entity forwarding_unit;

architecture rtl of forwarding_unit is
begin
    process(id_rs1, id_rs2,
            ex2_we, ex2_rd, mem_we, mem_rd, wb_we, wb_rd)
    begin
        -- default = no forwarding
        fwd_a <= "00";
        fwd_b <= "00";

        -- operand A  (rsrc1)
        if ex2_we = '1' and ex2_rd = id_rs1 then
            fwd_a <= "01";
        elsif mem_we = '1' and mem_rd = id_rs1 then
            fwd_a <= "10";
        elsif wb_we = '1' and wb_rd = id_rs1 then
            fwd_a <= "11";
        end if;

        -- operand B  (rsrc2)
        if ex2_we = '1' and ex2_rd = id_rs2 then
            fwd_b <= "01";
        elsif mem_we = '1' and mem_rd = id_rs2 then
            fwd_b <= "10";
        elsif wb_we = '1' and wb_rd = id_rs2 then
            fwd_b <= "11";
        end if;
    end process;
end architecture rtl;
