library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.constants_pkg.all;

entity register_file is
    port (
        clk     : in  std_logic; 
        rst     : in  std_logic;
        --write ports are synch but read are async for bypass 
        -- primary write port (ALU / memory / IN writeback)
        we      : in  std_logic;
        w_addr  : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
        w_data  : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        -- secondary write port (SWAP companion)
        we2     : in  std_logic;
        w2_addr : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
        w2_data : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        -- two async read ports
        r_addr1 : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
        r_addr2 : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
        r_data1 : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r_data2 : out std_logic_vector(DATA_WIDTH-1 downto 0);
    
        r0_out  : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r1_out  : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r2_out  : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r3_out  : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r4_out  : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r5_out  : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r6_out  : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r7_out  : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end entity register_file;

architecture rtl of register_file is
    type reg_array_t is array (0 to 7) of std_logic_vector(DATA_WIDTH-1 downto 0);
    signal regs : reg_array_t := (others => (others => '0'));
begin
    process(clk, rst)
    begin
        if rst = '1' then
            regs <= (others => (others => '0'));
        elsif rising_edge(clk) then
            -- secondary port first, then primary so primary is higher priority
            -- law fe collision
            if we2 = '1' then
                regs(to_integer(unsigned(w2_addr))) <= w2_data;
            end if;
            if we = '1' then
                regs(to_integer(unsigned(w_addr))) <= w_data;
            end if;
        end if;
    end process;

    -- law ha read haga bytktb feha delwaaty fa bypass w hot data fel read aalatol
    r_data1 <= w_data  when (we  = '1' and w_addr  = r_addr1) else
               w2_data when (we2 = '1' and w2_addr = r_addr1) else
               regs(to_integer(unsigned(r_addr1)));
    r_data2 <= w_data  when (we  = '1' and w_addr  = r_addr2) else
               w2_data when (we2 = '1' and w2_addr = r_addr2) else
               regs(to_integer(unsigned(r_addr2)));

    r0_out <= regs(0); r1_out <= regs(1); r2_out <= regs(2); r3_out <= regs(3);
    r4_out <= regs(4); r5_out <= regs(5); r6_out <= regs(6); r7_out <= regs(7);

end architecture rtl;

