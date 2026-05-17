--el control unit fully combinational no clock w pure decoders generate all the control signal 
library ieee;
use ieee.std_logic_1164.all;
use work.constants_pkg.all;

entity control_unit is
    port (
        opcode       : in  std_logic_vector(4 downto 0); -- no3 el instruction hal hya jz or add
        -- register-file control
        reg_we       : out std_logic;                   -- lw ba2et equal 1 dh m3anah en hya hat save el result fel register fel wb 
        
        wb_sel       : out std_logic_vector(1 downto 0); -- btkhtar what to save  00=alu mem=01 in port=10 11=Rsrc1
        -- ALU
        alu_op       : out std_logic_vector(3 downto 0);--bt2ol ll alu eh el math el te3mlo add wala sub 
        alu_b_sel    : out std_logic;                   -- lw equal zero use register value w lw equal 1 use immediate numbers in code
        -- memory
        mem_re       : out std_logic; --1 means we are reading from ram (load/pop)
        mem_we       : out std_logic; -- 1 means we writing in ram (store/push)
        -- address source for MEM: 00=Rsrc1+off, 01=SP, 10=PC (for CALL/INT return)
        mem_addr_sel : out std_logic_vector(1 downto 0);-- tbos feen  alu result(00) stack pointer lw (01),pc(10)
        -- data source for MEM write: 0=Rsrc1 (value), 1=PC+1 (for CALL/INT)
        mem_wdata_sel: out std_logic;--what to save  register value(0) or return address (1) 
        sp_inc       : out std_logic;                   -- post-increment SP (POP/RET/RTI)
        sp_dec       : out std_logic;                   -- pre-decrement  SP (PUSH/CALL/INT)
        -- branch / flow
        is_branch    : out std_logic;                   --1 for  any conditional like jz /unconditional like jmp
        is_uncond    : out std_logic;                   -- JMP / CALL / RET / RTI / INT
        branch_cond  : out std_logic_vector(1 downto 0);-- which flag to check  00=Z 01=N 10=C 11=always
        is_call      : out std_logic; -- active for subroutine calls w bt call el instruction indecator
        is_ret       : out std_logic; -- return instruction indicator 
        is_rti       : out std_logic; -- rti instruction indicator
        is_int       : out std_logic;
        is_halt      : out std_logic; -- stops the clk wel proccesor 
        uses_imm     : out std_logic; -- bt2ol ll fetch stage ehna 3ayezen 16-bit number following the opcode
        is_in        : out std_logic; -- in instruction indicator 
        is_out       : out std_logic;-- out instruction indicator 
        is_swap      : out std_logic;-- special flag for the swap instruction 
        is_setc      : out std_logic
    );
end entity control_unit;

architecture rtl of control_unit is
begin
    process(opcode)
    begin
        -- safe defaults (behave like NOP) 
        -- BT PREVENT EL LATCHES WEL UNDEFINED OUTPUTS 
        reg_we        <= '0'; --BY DEFAULT MATKTBESH HAGA FEL REGISTER FILE 
        wb_sel        <= "00"; -- EL DEFAULT WRITE BACK SOURCE HOWA EL ALU
        alu_op        <= ALU_NOP; -- DEFAULT alu operatiion nop 
        alu_b_sel     <= '0'; -- el default second alu operand howa el register 
        mem_re        <= '0';-- def no memory read 
        mem_we        <= '0'; -- def no mem read 
        mem_addr_sel  <= "00"; --def memory address howa el alu result 
        mem_wdata_sel <= '0'; -- def memory write data = register value 
        sp_inc        <= '0'; -- no sp inc
        sp_dec        <= '0'; --  no sp dec
        is_branch     <= '0'; -- no to branch 
        is_uncond     <= '0';-- el default conditional 
        branch_cond   <= "11";-- default branch condition = always 
        is_call       <= '0'; -- default not call 
        is_ret        <= '0';-- default not return 
        is_rti        <= '0';
        is_int        <= '0';
        is_halt       <= '0';
        uses_imm      <= '0';-- default instruction does not use immediate
        is_in         <= '0';
        is_out        <= '0';
        is_swap       <= '0';
        is_setc       <= '0';

        case opcode is
            when OP_NOP  => null;--no operation , processor by3dy el pc 
            
            when OP_HLT  => is_halt <= '1'; -- dh el halt processor execution 
            when OP_SETC => is_setc <= '1';  alu_op <= ALU_SETC;-- khaly el carry flag b zero 
            when OP_NOT  => reg_we <= '1';   alu_op <= ALU_NOT;-- matktbtsh el result fel register file 
            when OP_INC  => reg_we <= '1';   alu_op <= ALU_INC;--add 1 w write  to rf 

            when OP_OUT  => is_out <= '1'; -- send register value to o/p port
            when OP_IN   => reg_we <= '1';   wb_sel <= "10";   is_in <= '1';--save el input data fel rf 

            when OP_MOV  => reg_we <= '1';   alu_op <= ALU_MOV; -- copy value from  reg ll tanya 
            when OP_SWAP => reg_we <= '1';   alu_op <= ALU_MOV; is_swap <= '1'; -- switch 2 regs values

            when OP_ADD  => reg_we <= '1';   alu_op <= ALU_ADD;-- add and write to reg file 
            when OP_SUB  => reg_we <= '1';   alu_op <= ALU_SUB;-- sub and write to reg file 
            when OP_AND  => reg_we <= '1';   alu_op <= ALU_AND;-- and w write to reg file 

            when OP_IADD => reg_we <= '1';   alu_op <= ALU_IADD; alu_b_sel <= '1'; uses_imm <= '1';-- zawd an immediate value to a register 

            when OP_PUSH => mem_we <= '1';   mem_addr_sel <= "01"; sp_dec <= '1';--push yaane e3ml sp  decrement w use sp as an address w write to a memory 
            when OP_POP  => reg_we <= '1';   mem_re <= '1'; mem_addr_sel <= "01"; sp_inc <= '1';-- pop  use sp address w read from memory w write fel rg file w e3ml increment ll sp 
                            wb_sel <= "01";-- source for wb is memory 

            when OP_LDM  => reg_we <= '1';   alu_op <= ALU_MOV; alu_b_sel <= '1'; uses_imm <= '1';-- load immediate w move the number to  a register 
            when OP_LDD  => reg_we <= '1';   alu_op <= ALU_IADD; alu_b_sel <= '1'; uses_imm <= '1';--load data w calculate address (reg+Imm) read el memory w rite to reg file 
                            mem_re <= '1';   wb_sel <= "01";
            when OP_STD  => alu_op <= ALU_IADD; alu_b_sel <= '1'; uses_imm <= '1';-- store data  w ehsb (imm+reg) w ektb el register value to memory 
                            mem_we <= '1';   mem_addr_sel <= "00";

            when OP_JZ   => is_branch <= '1'; branch_cond <= "00"; uses_imm <= '1';-- jump conditional if zer0(00)
            when OP_JN   => is_branch <= '1'; branch_cond <= "01"; uses_imm <= '1';-- if negative(01)
            when OP_JC   => is_branch <= '1'; branch_cond <= "10"; uses_imm <= '1';-- if carry (10)
            when OP_JMP  => is_branch <= '1'; is_uncond <= '1'; uses_imm <= '1';-- uncondictional jump 

            when OP_CALL => is_branch <= '1'; is_uncond <= '1'; is_call <= '1'; uses_imm <= '1';-- save pc+1  to stack (push yaane) -> sp down ashan push ->jump to immediate address 
                            mem_we <= '1';  mem_addr_sel <= "01"; mem_wdata_sel <= '1';
                            sp_dec <= '1';
            when OP_RET  => is_branch <= '1'; is_uncond <= '1'; is_ret <= '1';-- get return address from the stack (pop)-> sp increment -> jump back to that address                           
              mem_re <= '1';  mem_addr_sel <= "01"; sp_inc <= '1';
            when OP_INT  => is_branch <= '1'; is_uncond <= '1'; is_int <= '1';--interrupt handling zy el call wel return bas ll system interrupts 
                            mem_we <= '1';  mem_addr_sel <= "01"; mem_wdata_sel <= '1';
                            sp_dec <= '1';
            when OP_RTI  => is_branch <= '1'; is_uncond <= '1'; is_rti <= '1';
                            mem_re <= '1';  mem_addr_sel <= "01"; sp_inc <= '1';

            when others  => null;-- by handle el invalid op codes 
        end case;
    end process;
end architecture rtl;
