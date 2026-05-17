--el file da mes2oul 3an:
--    - El memory elli betet5azen feha el instructions w el data (Von Neumann)
--    - Bet2ra el memory file (mem_init.mem) 3ashan te3'mer el RAM
--    - 3andaha 2 ports:
--        (a) Instruction port ? byet2ra el instruction el 7alya
--        (b) Data port        ? byet2ra/byekteb el data (PUSH/POP/LDD/STD)
--    - El write byet3amel synchronized (3and el clock)
--    - El read byet3amel fi nafs el lahza (asynchronous)
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use ieee.std_logic_textio.all;
use work.constants_pkg.all;

entity memory is
    port (
        clk        : in  std_logic;
        -- instruction port (read-only, full 32-bit instruction word)
        i_addr     : in  std_logic_vector(ADDR_WIDTH-1 downto 0); -- i_addr: el address elli 3ayzen ne2ra minha el instruction
        i_data     : out std_logic_vector(INSTR_WIDTH-1 downto 0);
        -- data port (read/write, full 32 bits)
        d_addr     : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
        d_wdata    : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        d_we       : in  std_logic;
        d_re       : in  std_logic;
        d_rdata    : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end entity memory;


--- El memory 3'bara: array of 4096 words, kol word 32 bit
architecture rtl of memory is
    type mem_array_t is array (0 to MEM_DEPTH-1)
        of std_logic_vector(DATA_WIDTH-1 downto 0);


    -- El function di bete2ra el file "mem_init.mem" w bet7ot
    -- kol line (hex value) fi el memory array.
    impure function init_mem (file_name : string) return mem_array_t is
        file     f   : text; -- el file handle
        variable l   : line; -- kol line f el file
        variable v   : std_logic_vector(DATA_WIDTH-1 downto 0);
        variable m   : mem_array_t := (others => (others => '0')); -- el array kolo zeros
        variable idx : integer := 0;  -- el index el 7ali
        variable status : file_open_status;
    begin

-- Hena benefseta7 el file
        file_open(status, f, file_name, read_mode);
        if status = open_ok then

-- Benedkhol loop netla3 kol line w ne7ot value-ha f el array
            while (not endfile(f)) and (idx < MEM_DEPTH) loop
                readline(f, l);         -- e2ra line wa7da
                if l'length > 0 then    -- msh line fadya
                    hread(l, v);        -- e2ra el hex value
                    m(idx) := v;        -- 7otha f el memory
                    idx := idx + 1;     -- ro7 lel index el gey
                end if;
            end loop;
            file_close(f);
        end if;
        return m;
    end function;

    -- M[0] = reset vector (PC yebda2 mena)
    -- M[1] = interrupt vector (PC yroo7 le hena 3and hardware interrupt)

    signal mem : mem_array_t := init_mem("mem_init.mem");
begin

    -- synchronous data-port write (full 32 bits)
    -- Lama d_we = '1', nebekteb el data fi el memory
    -- El write byet3amel bass 3and rising edge el clock
    -- Da el normal lel PUSH, STD, CALL (byektebu f el memory)
    process(clk)
    begin
        if rising_edge(clk) then
            if d_we = '1' then
                mem(to_integer(unsigned(d_addr))) <= d_wdata; --ekteb
            end if;
        end if;
    end process;

    -- asynchronous reads: instruction and data ports both read full words
    -- Instruction port:
    --   Byet2ra el lower 16 bits bass (el instruction 16-bit)
    --   Min el word el kamla elli 32-bit
    --   i_addr = el PC (Program Counter)
    --
    -- Data port:
    --   Lama d_re = '1': raga3 el 32-bit word el kamla
    --   Lama d_re = '0': raga3 zeros (msh be2ra 7aga)

    i_data  <= mem(to_integer(unsigned(i_addr)))(INSTR_WIDTH-1 downto 0);
    d_rdata <= mem(to_integer(unsigned(d_addr))) when d_re = '1'
               else (others => '0');

end architecture rtl;
