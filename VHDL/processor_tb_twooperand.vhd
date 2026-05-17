----------------------------------------------------------------------------------
-- processor_tb_twooperand.vhd
-- Dedicated testbench for TwoOperand.txt.
--
-- The Tcl script sim_twooperand.do assembles TwoOperand.txt, drives IN_PORT
-- values when real IN instructions reach the pipeline, and runs long enough
-- to halt.
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use work.constants_pkg.all;

entity processor_tb_twooperand is
end entity;

architecture sim of processor_tb_twooperand is

    component processor
        port (
            clk        : in  std_logic;
            rst        : in  std_logic;
            intr       : in  std_logic;
            in_port    : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            out_port   : out std_logic_vector(DATA_WIDTH-1 downto 0);
            pc_dbg     : out std_logic_vector(ADDR_WIDTH-1 downto 0);
            sp_dbg     : out std_logic_vector(ADDR_WIDTH-1 downto 0);
            z_dbg, n_dbg, c_dbg : out std_logic;
            r0_dbg, r1_dbg, r2_dbg, r3_dbg : out std_logic_vector(DATA_WIDTH-1 downto 0);
            r4_dbg, r5_dbg, r6_dbg, r7_dbg : out std_logic_vector(DATA_WIDTH-1 downto 0)
        );
    end component;

    constant CLK_PERIOD : time := 10 ns;

    signal clk      : std_logic := '0';
    signal rst      : std_logic := '1';
    signal intr     : std_logic := '0';
    signal in_port  : std_logic_vector(DATA_WIDTH-1 downto 0) := (others => '0');
    signal out_port : std_logic_vector(DATA_WIDTH-1 downto 0);

    signal pc, sp : std_logic_vector(ADDR_WIDTH-1 downto 0);
    signal z_flag, n_flag, c_flag : std_logic;
    signal r0, r1, r2, r3 : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal r4, r5, r6, r7 : std_logic_vector(DATA_WIDTH-1 downto 0);

begin

    clk <= not clk after CLK_PERIOD / 2;

    reset_proc : process
    begin
        rst <= '1';
        intr <= '0';
        wait for 3 * CLK_PERIOD;
        rst <= '0';
        wait;
    end process;

    DUT : processor port map(
        clk      => clk,
        rst      => rst,
        intr     => intr,
        in_port  => in_port,
        out_port => out_port,
        pc_dbg   => pc,
        sp_dbg   => sp,
        z_dbg    => z_flag,
        n_dbg    => n_flag,
        c_dbg    => c_flag,
        r0_dbg   => r0, r1_dbg => r1, r2_dbg => r2, r3_dbg => r3,
        r4_dbg   => r4, r5_dbg => r5, r6_dbg => r6, r7_dbg => r7);

end architecture;
