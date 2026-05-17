library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.constants_pkg.all;

entity processor is
    port (
        clk        : in  std_logic;
        rst        : in  std_logic;
        intr       : in  std_logic;
        in_port    : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        out_port   : out std_logic_vector(DATA_WIDTH-1 downto 0);
        -- debug taps
        pc_dbg     : out std_logic_vector(ADDR_WIDTH-1 downto 0);
        sp_dbg     : out std_logic_vector(ADDR_WIDTH-1 downto 0);
        z_dbg      : out std_logic;
        n_dbg      : out std_logic;
        c_dbg      : out std_logic;
        r0_dbg     : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r1_dbg     : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r2_dbg     : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r3_dbg     : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r4_dbg     : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r5_dbg     : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r6_dbg     : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r7_dbg     : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end entity processor;

architecture rtl of processor is

    ------------------------------------------------------------------
    -- Component declarations
    ------------------------------------------------------------------
    component memory
        port (
            clk     : in  std_logic;
            i_addr  : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
            i_data  : out std_logic_vector(INSTR_WIDTH-1 downto 0);
            d_addr  : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
            d_wdata : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            d_we    : in  std_logic;
            d_re    : in  std_logic;
            d_rdata : out std_logic_vector(DATA_WIDTH-1 downto 0)
        );
    end component;

    component register_file
        port (
            clk     : in  std_logic;
            rst     : in  std_logic;
            we      : in  std_logic;
            w_addr  : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
            w_data  : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            we2     : in  std_logic;
            w2_addr : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
            w2_data : in  std_logic_vector(DATA_WIDTH-1 downto 0);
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
    end component;

    component alu
        port (
            a       : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            b       : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            op      : in  std_logic_vector(3 downto 0);
            cin     : in  std_logic;
            y       : out std_logic_vector(DATA_WIDTH-1 downto 0);
            z_out   : out std_logic;
            n_out   : out std_logic;
            c_out   : out std_logic;
            flag_en : out std_logic
        );
    end component;

    component control_unit
        port (
            --khadt el entity bta3t el control unit copy paste hena 
            opcode        : in  std_logic_vector(4 downto 0);
            reg_we        : out std_logic;
            wb_sel        : out std_logic_vector(1 downto 0);
            alu_op        : out std_logic_vector(3 downto 0);
            alu_b_sel     : out std_logic;
            mem_re        : out std_logic;
            mem_we        : out std_logic;
            mem_addr_sel  : out std_logic_vector(1 downto 0);
            mem_wdata_sel : out std_logic;
            sp_inc        : out std_logic;
            sp_dec        : out std_logic;
            is_branch     : out std_logic;
            is_uncond     : out std_logic;
            branch_cond   : out std_logic_vector(1 downto 0);
            is_call       : out std_logic;
            is_ret        : out std_logic;
            is_rti        : out std_logic;
            is_int        : out std_logic;
            is_halt       : out std_logic;
            uses_imm      : out std_logic;
            is_in         : out std_logic;
            is_out        : out std_logic;
            is_swap       : out std_logic;
            is_setc       : out std_logic
        );
    end component;

    component forwarding_unit
        port (
            id_rs1 : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
            id_rs2 : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
            ex2_we : in  std_logic;
            ex2_rd : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
            mem_we : in  std_logic;
            mem_rd : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
            wb_we  : in  std_logic;
            wb_rd  : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
            fwd_a  : out std_logic_vector(1 downto 0);
            fwd_b  : out std_logic_vector(1 downto 0)
        );
    end component;

    component hazard_unit
        port (
            id_rs1       : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
            id_rs2       : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
            ex1_is_load  : in  std_logic;
            ex1_rd       : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
            ex1_reg_we   : in  std_logic;
            ex2_is_load  : in  std_logic;
            ex2_rd       : in  std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
            ex2_reg_we   : in  std_logic;
            mem_busy     : in  std_logic;
            branch_taken : in  std_logic;
            stall_if     : out std_logic;
            stall_id     : out std_logic;
            flush_if_id  : out std_logic;
            flush_id_ex1 : out std_logic
        );
    end component;

    component branch_predictor
        generic ( PRED_BITS : integer := 4 );
        port (
            clk, rst      : in  std_logic;
            lookup_pc     : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
            predict_taken : out std_logic;
            predict_tgt   : out std_logic_vector(ADDR_WIDTH-1 downto 0);
            upd_valid     : in  std_logic;
            upd_pc        : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
            upd_taken     : in  std_logic;
            upd_tgt       : in  std_logic_vector(ADDR_WIDTH-1 downto 0)
        );
    end component;
    -- Architectural state    
    signal pc         : unsigned(ADDR_WIDTH-1 downto 0) := (others => '0');
    signal sp         : unsigned(ADDR_WIDTH-1 downto 0) := (others => '1'); -- 2^12-1
    signal z_flag, n_flag, c_flag : std_logic := '0';

    -- interrupt bookkeeping
    type intr_state_t is (INTR_IDLE, INTR_PUSH, INTR_FETCH_VEC, INTR_FETCH_VEC_ALT, INTR_GO);
    signal intr_state   : intr_state_t := INTR_IDLE;
    signal intr_pending : std_logic := '0'; --interupt gy mn bara '1' lw feh
    signal intr_active  : std_logic := '0'; --fe interupt already mtakhodsh wahed tany
    signal flags_saved_z, flags_saved_n, flags_saved_c : std_logic := '0';
    signal reset_done   : std_logic := '0';  -- becomes 1 after cycle-1 reset-vector load
    signal intr_saved_pc: unsigned(ADDR_WIDTH-1 downto 0) := (others => '0'); -- el address el byrg3lo baad interupts

    

    -- Memory wires memory has 2 ports instruction and data
    
    signal mem_iaddr, mem_daddr : std_logic_vector(ADDR_WIDTH-1 downto 0); -- mem_iadder anhy address afetch el instruction from / anhy address to read/write data
    signal mem_idata            : std_logic_vector(INSTR_WIDTH-1 downto 0); -- 16 bit el reg3o
    signal mem_dwdata, mem_drdata : std_logic_vector(DATA_WIDTH-1 downto 0); -- 32 to write drdata el 32 el reg3o mn pop LDD etc
    signal mem_dwe, mem_dre : std_logic; --write enable and read enable

    ---------------------------------

---------------------------------
    -- IF stage
    ------------------------------------------------------------------
    signal if_instr      : std_logic_vector(INSTR_WIDTH-1 downto 0); -- this is equal to mem[pc]
    signal if_pc_plus_1  : unsigned(ADDR_WIDTH-1 downto 0); -- if pc is 20 then this is 21 for goo stuff simplicity
    signal if_is_branch  : std_logic;            -- quick decode: is this a branch opcode
    signal pc_next       : unsigned(ADDR_WIDTH-1 downto 0); -- final pc address including plus and branch resolution like finale 

    -- branch-predictor wires NOTE: theese do not deal at all with misprediction only wethear TAKEN, NOT TAKEN wethear taken is wrong or not taken is right
    signal bp_predict_taken : std_logic;
    signal bp_predict_tgt   : std_logic_vector(ADDR_WIDTH-1 downto 0);
    signal bp_upd_valid     : std_logic;
    signal bp_upd_pc        : std_logic_vector(ADDR_WIDTH-1 downto 0);
    signal bp_upd_taken     : std_logic;
    signal bp_upd_tgt       : std_logic_vector(ADDR_WIDTH-1 downto 0);

    -- mispredict detection at EX2: signed by whether prediction matched outcome
    signal mispredict       : std_logic; -- so did i mispredict or no for the flushing

    ------------------------------------------------------------------
    -- IF/ID register
    ------------------------------------------------------------------
    signal ifid_valid    : std_logic := '0'; -- 0 at reset and nop
    signal ifid_instr    : std_logic_vector(INSTR_WIDTH-1 downto 0) := (others => '0');
    signal ifid_imm      : std_logic_vector(IMM_WIDTH-1 downto 0)   := (others => '0');
    signal ifid_pc_plus_1: unsigned(ADDR_WIDTH-1 downto 0)          := (others => '0');
    signal ifid_bp_pred  : std_logic := '0'; -- jump or no
    signal ifid_bp_tgt   : std_logic_vector(ADDR_WIDTH-1 downto 0) := (others => '0'); -- jmp where
    signal ifid_br_pc    : std_logic_vector(ADDR_WIDTH-1 downto 0) := (others => '0'); --what ws the jump instruction

    ------------------------------------------------------------------
    -- ID stage signals
    ------------------------------------------------------------------
    signal id_opcode   : std_logic_vector(4 downto 0);-- el 5 bit instruction hal de add wala sub 
    signal id_rdst, id_rs1, id_rs2 : std_logic_vector(REG_ADDR_WIDTH-1 downto 0);-- destination source 1 w source2 register number 
    signal id_read_addr1, id_read_addr2 : std_logic_vector(REG_ADDR_WIDTH-1 downto 0);-- el actual address sent by to the register file ports 
    signal id_imm      : std_logic_vector(IMM_WIDTH-1 downto 0);-- el 16 bit immediate value from the instruction 
    signal id_int_index_imm : std_logic_vector(IMM_WIDTH-1 downto 0);-- immediate value used specifically for interrupt indexing 
    signal id_rdata1, id_rdata2 : std_logic_vector(DATA_WIDTH-1 downto 0);-- the actual 32-bit data values read out of the register file 
    -- control outputs
    -- These signals come out of the Control Unit and will be passed into the next stage.
    signal c_reg_we       : std_logic;
    signal c_wb_sel       : std_logic_vector(1 downto 0);
    signal c_alu_op       : std_logic_vector(3 downto 0);
    signal c_alu_b_sel    : std_logic;
    signal c_mem_re       : std_logic;
    signal c_mem_we       : std_logic;
    signal c_mem_addr_sel : std_logic_vector(1 downto 0);
    signal c_mem_wdata_sel: std_logic;
    signal c_sp_inc       : std_logic;
    signal c_sp_dec       : std_logic;
    signal c_is_branch    : std_logic;
    signal c_is_uncond    : std_logic;
    signal c_branch_cond  : std_logic_vector(1 downto 0);
    signal c_is_call      : std_logic;
    signal c_is_ret       : std_logic;
    signal c_is_rti       : std_logic;
    signal c_is_int       : std_logic;
    signal c_is_halt      : std_logic;
    signal c_uses_imm     : std_logic;
    signal c_is_in        : std_logic;
    signal c_is_out       : std_logic;
    signal c_is_swap      : std_logic;
    signal c_is_setc      : std_logic;

    ------------------------------------------------------------------
    -- ID/EX1 register
    ------------------------------------------------------------------
    type id_ex1_t is record -- used record for better oorganization treating the 
    -- pieline register as a whole block as it should
        valid        : std_logic;
        opcode       : std_logic_vector(4 downto 0);
        rdst, rs1, rs2 : std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
        rdata1, rdata2 : std_logic_vector(DATA_WIDTH-1 downto 0);
        imm          : std_logic_vector(IMM_WIDTH-1 downto 0);
        pc_plus_1    : unsigned(ADDR_WIDTH-1 downto 0);
        -- control
        reg_we       : std_logic;
        wb_sel       : std_logic_vector(1 downto 0);
        alu_op       : std_logic_vector(3 downto 0);
        alu_b_sel    : std_logic;-- either immediate or rdata2
        mem_re       : std_logic;
        mem_we       : std_logic;
        mem_addr_sel : std_logic_vector(1 downto 0);
        mem_wdata_sel: std_logic;
        sp_inc       : std_logic;
        sp_dec       : std_logic;
        is_branch    : std_logic; -- is this insrtuction brqanch?
        is_uncond    : std_logic; -- is it uncoditional?
        branch_cond  : std_logic_vector(1 downto 0); -- 2 bits to decide on what flag to check
        is_call      : std_logic;
        is_ret       : std_logic;
        is_rti       : std_logic;
        is_int       : std_logic;
        is_in        : std_logic;
        is_out       : std_logic;
        is_swap      : std_logic;
        is_setc      : std_logic;
        -- branch-predictor info (for mispredict detection and BTB update)
        bp_pred      : std_logic;                                   -- predicted taken?
        bp_tgt       : std_logic_vector(ADDR_WIDTH-1 downto 0);     -- predicted target
        br_pc        : std_logic_vector(ADDR_WIDTH-1 downto 0);     -- PC of this instr
    end record;
    -- we create an instance of the recc as an oobj whenevr i wanna clear the pipeline instead of bloofing wires
    constant id_ex1_zero : id_ex1_t := ( 
        valid => '0', opcode => (others=>'0'),
        rdst => (others=>'0'), rs1 => (others=>'0'), rs2 => (others=>'0'),
        rdata1 => (others=>'0'), rdata2 => (others=>'0'),
        imm => (others=>'0'), pc_plus_1 => (others=>'0'),
        reg_we=>'0', wb_sel=>"00", alu_op=>ALU_NOP, alu_b_sel=>'0',
        mem_re=>'0', mem_we=>'0', mem_addr_sel=>"00", mem_wdata_sel=>'0',
        sp_inc=>'0', sp_dec=>'0',
        is_branch=>'0', is_uncond=>'0', branch_cond=>"11",
        is_call=>'0', is_ret=>'0', is_rti=>'0', is_int=>'0',
        is_in=>'0', is_out=>'0', is_swap=>'0', is_setc=>'0',
        bp_pred=>'0', bp_tgt=>(others=>'0'), br_pc=>(others=>'0'));
    signal idex1 : id_ex1_t := id_ex1_zero;

    ------------------------------------------------------------------
    -- EX1 stage signals
    ------------------------------------------------------------------
    signal fwd_a_sel, fwd_b_sel : std_logic_vector(1 downto 0);
    signal ex1_opA, ex1_opB_pre, ex1_opB : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal ex1_alu_y             : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal ex1_z, ex1_n, ex1_c, ex1_flag_en : std_logic;
    signal ex1_imm_ext           : std_logic_vector(DATA_WIDTH-1 downto 0);

    ------------------------------------------------------------------
    -- EX1/EX2 register
    ------------------------------------------------------------------
    type ex1_ex2_t is record
        valid      : std_logic;
        opcode     : std_logic_vector(4 downto 0);
        rdst, rs1, rs2 : std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
        alu_y      : std_logic_vector(DATA_WIDTH-1 downto 0);
        rs1_val    : std_logic_vector(DATA_WIDTH-1 downto 0); -- used for STD/PUSH data, SWAP
        rs2_val    : std_logic_vector(DATA_WIDTH-1 downto 0);
        imm        : std_logic_vector(IMM_WIDTH-1 downto 0);
        pc_plus_1  : unsigned(ADDR_WIDTH-1 downto 0);
        z_new, n_new, c_new, flag_en : std_logic;
        reg_we     : std_logic;
        wb_sel     : std_logic_vector(1 downto 0);
        mem_re     : std_logic;
        mem_we     : std_logic;
        mem_addr_sel : std_logic_vector(1 downto 0);
        mem_wdata_sel: std_logic;
        sp_inc     : std_logic;
        sp_dec     : std_logic;
        is_branch  : std_logic;
        is_uncond  : std_logic;
        branch_cond: std_logic_vector(1 downto 0);
        is_call    : std_logic;
        is_ret     : std_logic;
        is_rti     : std_logic;
        is_int     : std_logic;
        is_in      : std_logic;
        is_out     : std_logic;
        is_swap    : std_logic;
        is_setc    : std_logic;
        bp_pred    : std_logic;
        bp_tgt     : std_logic_vector(ADDR_WIDTH-1 downto 0);
        br_pc      : std_logic_vector(ADDR_WIDTH-1 downto 0);
    end record;
    constant ex1_ex2_zero : ex1_ex2_t := (
        valid=>'0', opcode=>(others=>'0'),
        rdst=>(others=>'0'), rs1=>(others=>'0'), rs2=>(others=>'0'),
        alu_y=>(others=>'0'), rs1_val=>(others=>'0'), rs2_val=>(others=>'0'),
        imm=>(others=>'0'), pc_plus_1=>(others=>'0'),
        z_new=>'0', n_new=>'0', c_new=>'0', flag_en=>'0',
        reg_we=>'0', wb_sel=>"00", mem_re=>'0', mem_we=>'0',
        mem_addr_sel=>"00", mem_wdata_sel=>'0',
        sp_inc=>'0', sp_dec=>'0',
        is_branch=>'0', is_uncond=>'0', branch_cond=>"11",
        is_call=>'0', is_ret=>'0', is_rti=>'0', is_int=>'0',
        is_in=>'0', is_out=>'0', is_swap=>'0', is_setc=>'0',
        bp_pred=>'0', bp_tgt=>(others=>'0'), br_pc=>(others=>'0'));
    signal ex1ex2 : ex1_ex2_t := ex1_ex2_zero;

    ------------------------------------------------------------------
    -- EX2 stage signals
    ------------------------------------------------------------------
    signal ex2_branch_taken : std_logic; -- calculated actually not bp
    signal ex2_branch_tgt   : unsigned(ADDR_WIDTH-1 downto 0); -- actual target calculated
    signal ex2_mem_addr     : std_logic_vector(ADDR_WIDTH-1 downto 0);-- memory address calculated for ldr/str

    ------------------------------------------------------------------
    -- EX2/MEM register
    ------------------------------------------------------------------
    type ex2_mem_t is record
        valid       : std_logic;
        opcode      : std_logic_vector(4 downto 0);
        rdst, rs1, rs2 : std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
        alu_y       : std_logic_vector(DATA_WIDTH-1 downto 0);
        rs1_val     : std_logic_vector(DATA_WIDTH-1 downto 0);
        rs2_val     : std_logic_vector(DATA_WIDTH-1 downto 0);
        mem_addr    : std_logic_vector(ADDR_WIDTH-1 downto 0);
        pc_plus_1   : unsigned(ADDR_WIDTH-1 downto 0);
        imm         : std_logic_vector(IMM_WIDTH-1 downto 0); -- needed by INT for vector lookup
        reg_we      : std_logic;
        wb_sel      : std_logic_vector(1 downto 0);
        mem_re      : std_logic;
        mem_we      : std_logic;
        mem_wdata_sel : std_logic;
        is_in       : std_logic;
        is_out      : std_logic;
        is_swap     : std_logic;
        is_ret      : std_logic;
        is_rti      : std_logic;
        is_int      : std_logic;                              -- promoted from EX1/EX2 so MEM can do vector fetch
    end record;
    constant ex2_mem_zero : ex2_mem_t := (
        valid=>'0', opcode=>(others=>'0'),
        rdst=>(others=>'0'), rs1=>(others=>'0'), rs2=>(others=>'0'),
        alu_y=>(others=>'0'), rs1_val=>(others=>'0'), rs2_val=>(others=>'0'),
        mem_addr=>(others=>'0'), pc_plus_1=>(others=>'0'),
        imm=>(others=>'0'),
        reg_we=>'0', wb_sel=>"00", mem_re=>'0', mem_we=>'0',
        mem_wdata_sel=>'0', is_in=>'0', is_out=>'0', is_swap=>'0',
        is_ret=>'0', is_rti=>'0', is_int=>'0');
    signal ex2mem : ex2_mem_t := ex2_mem_zero;

    ------------------------------------------------------------------
    -- MEM stage signals
    ------------------------------------------------------------------
    signal mem_rdata_ext : std_logic_vector(DATA_WIDTH-1 downto 0);

    ------------------------------------------------------------------
    -- MEM/WB register
    ------------------------------------------------------------------
    type mem_wb_t is record
        valid   : std_logic;
        opcode  : std_logic_vector(4 downto 0);
        rdst, rs1, rs2 : std_logic_vector(REG_ADDR_WIDTH-1 downto 0);
        alu_y   : std_logic_vector(DATA_WIDTH-1 downto 0);
        mem_rd  : std_logic_vector(DATA_WIDTH-1 downto 0);
        rs1_val : std_logic_vector(DATA_WIDTH-1 downto 0);
        rs2_val : std_logic_vector(DATA_WIDTH-1 downto 0);  -- for SWAP: Rdst's OLD value
        in_val  : std_logic_vector(DATA_WIDTH-1 downto 0);
        reg_we  : std_logic;
        wb_sel  : std_logic_vector(1 downto 0);
        is_in   : std_logic;
        is_swap : std_logic;
    end record;
    constant mem_wb_zero : mem_wb_t := (
        valid=>'0', opcode=>(others=>'0'),
        rdst=>(others=>'0'), rs1=>(others=>'0'), rs2=>(others=>'0'),
        alu_y=>(others=>'0'), mem_rd=>(others=>'0'),
        rs1_val=>(others=>'0'), rs2_val=>(others=>'0'),
        in_val=>(others=>'0'),
        reg_we=>'0', wb_sel=>"00", is_in=>'0', is_swap=>'0');
    signal memwb : mem_wb_t := mem_wb_zero;

    -- WB stage signal 
    signal wb_data : std_logic_vector(DATA_WIDTH-1 downto 0);

    ------------------------------------------------------------------
    -- Hazard signals
    ------------------------------------------------------------------
    signal stall_if, stall_id, flush_if_id, flush_id_ex1 : std_logic;
    signal mem_busy : std_logic;
    signal ex1_is_load : std_logic;
    signal ex2_is_load : std_logic;

    -- halted state
    signal halted : std_logic := '0';

    -- input-port capture latch (registered so WB gets a stable value)
    signal in_port_lat : std_logic_vector(DATA_WIDTH-1 downto 0) := (others => '0');


    signal memwb_swap_we : std_logic;

begin

    --  Top-level wires to memory

    U_MEM : memory port map(
        clk => clk,
        i_addr => mem_iaddr, i_data => mem_idata, --  el addres el hfetch fe
        d_addr => mem_daddr, d_wdata => mem_dwdata,
        d_we => mem_dwe, d_re => mem_dre, d_rdata => mem_drdata);

    --  IF stage
   
    if_instr     <= mem_idata;  -- el hyrg3 mn memory da byb2a current instruction in IF stage
    if_pc_plus_1 <= pc + 1;

    if_is_branch <= '1' when (if_instr(31 downto 27) = OP_JZ   or
                              if_instr(31 downto 27) = OP_JN   or
                              if_instr(31 downto 27) = OP_JC   or
                              if_instr(31 downto 27) = OP_JMP  or
                              if_instr(31 downto 27) = OP_CALL)
                    else '0';

  
    mem_iaddr <= std_logic_vector(unsigned(ex2mem.imm(ADDR_WIDTH-1 downto 0)) + to_unsigned(2, ADDR_WIDTH))
                 when (ex2mem.valid = '1' and ex2mem.is_int = '1')
                 else std_logic_vector(pc);

    -- 2-bit dynamic branch predictor with BTB (bonus feature)
    U_BP : branch_predictor
        generic map ( PRED_BITS => 4 )
        port map (
            clk => clk, rst => rst,
            lookup_pc     => std_logic_vector(pc),
            predict_taken => bp_predict_taken,
            predict_tgt   => bp_predict_tgt,
            upd_valid     => bp_upd_valid,
            upd_pc        => bp_upd_pc,
            upd_taken     => bp_upd_taken,
            upd_tgt       => bp_upd_tgt
        );

    --==============================================================
    --  ID stage: decode + register file + control unit
    --==============================================================
    -- this is the heart of decode  stage
    id_opcode <= ifid_instr(31 downto 27);--extract 5-bit opcode
    id_rdst   <= ifid_instr(26 downto 24);-- by  extract el destination register 
    id_rs1    <= ifid_instr(23 downto 21);-- by extract el source register 1 
    id_rs2    <= ifid_instr(20 downto 18);--by extract el source register  2
    id_imm    <= ifid_imm;-- pass el 16-bit constant number 
    
    id_int_index_imm <= (0 => (ifid_instr(0) or id_rdst(0)), others => '0');-- handle interrupts, it looks at bit 0 or rdst field to decide which interrupt to trigger 


    id_read_addr1 <= id_rdst when (id_opcode = OP_NOT or id_opcode = OP_INC or
                                   id_opcode = OP_SWAP)-- use rdst as source for single-op inst
                     else id_rdst when ((id_opcode = OP_OUT or id_opcode = OP_PUSH) and
                                        id_rs1 = "000")-- safety check for push operations 
                     else id_rs1;-- default read from source 1 field 
-- logic to decide the second register to read 
    id_read_addr2 <= id_rs2 when ((id_opcode = OP_MOV or id_opcode = OP_SWAP) and
                                  id_rs2 /= "000")--for mov/swap , check lw rs2 is being used wala laa
                     else id_rs1 when (id_opcode = OP_MOV or id_opcode = OP_SWAP)
                     else id_rs2; -- default read from source 2 field 

    -- el signal btmake sure the second write is enabled fe hala en el instruction valid 
    memwb_swap_we <= memwb.is_swap and memwb.valid;

    U_RF : register_file port map(
        clk => clk, rst => rst,
        we => memwb.reg_we, w_addr => memwb.rdst, w_data => wb_data,
        we2 => memwb_swap_we,
        w2_addr => memwb.rs2, w2_data => memwb.rs1_val,
        r_addr1 => id_read_addr1, r_addr2 => id_read_addr2,
        r_data1 => id_rdata1, r_data2 => id_rdata2,
        r0_out => r0_dbg, r1_out => r1_dbg, r2_out => r2_dbg, r3_out => r3_dbg,
        r4_out => r4_dbg, r5_out => r5_dbg, r6_out => r6_dbg, r7_out => r7_dbg);

    U_CU : control_unit port map(
        opcode => id_opcode,
        reg_we => c_reg_we, wb_sel => c_wb_sel,
        alu_op => c_alu_op, alu_b_sel => c_alu_b_sel,
        mem_re => c_mem_re, mem_we => c_mem_we,
        mem_addr_sel => c_mem_addr_sel, mem_wdata_sel => c_mem_wdata_sel,
        sp_inc => c_sp_inc, sp_dec => c_sp_dec,
        is_branch => c_is_branch, is_uncond => c_is_uncond,
        branch_cond => c_branch_cond,
        is_call => c_is_call, is_ret => c_is_ret,
        is_rti => c_is_rti, is_int => c_is_int, is_halt => c_is_halt,
        uses_imm => c_uses_imm,
        is_in => c_is_in, is_out => c_is_out,
        is_swap => c_is_swap, is_setc => c_is_setc);

    --==============================================================
    --  Forwarding / hazard units
    --==============================================================
    U_FWD : forwarding_unit port map(
        id_rs1 => idex1.rs1, id_rs2 => idex1.rs2,
        ex2_we => ex1ex2.reg_we, ex2_rd => ex1ex2.rdst,
        mem_we => ex2mem.reg_we, mem_rd => ex2mem.rdst,
        wb_we  => memwb.reg_we,  wb_rd  => memwb.rdst,
        fwd_a  => fwd_a_sel, fwd_b => fwd_b_sel);

    ex1_is_load <= (idex1.mem_re or idex1.is_in) and idex1.reg_we;    -- LDD, POP, IN in EX1
    ex2_is_load <= (ex1ex2.mem_re or ex1ex2.is_in) and ex1ex2.reg_we; -- LDD, POP, IN in EX2
    -- Structural hazard :
    -- the IF port and the MEM port are logically the same physical RAM.
    -- Whenever the MEM stage (or the interrupt FSM) issues a read or write,
    -- IF cannot fetch that cycle.  Assert mem_busy so the hazard unit stalls
    -- IF and inserts a bubble into ID/EX1 next cycle.  The instruction currently
    -- in IF/ID still proceeds to ID normally; only the new fetch is delayed.
    mem_busy <= '1' when ex2mem.mem_re = '1' or ex2mem.mem_we = '1'
                       or intr_state = INTR_PUSH
                       or intr_state = INTR_FETCH_VEC
                       or intr_state = INTR_FETCH_VEC_ALT
                else '0';

    -- Mispredict = actual outcome XOR the prediction recorded at fetch.
    -- If the dynamic predictor guessed right (taken match / not-taken match)
    -- Note: RET/RTI also have bp_pred=0 because the BTB cannot learn memory-
    -- sourced targets; they are handled by the taken-but-not-predicted path.
    -- A prediction is wrong if the direction is wrong
    mispredict <= '1' when ex1ex2.valid = '1' and ex1ex2.is_branch = '1' and
                           ((ex2_branch_taken /= ex1ex2.bp_pred) or
                            (ex2_branch_taken = '1' and ex1ex2.bp_pred = '1' and
                             ex1ex2.bp_tgt /= ex1ex2.imm(ADDR_WIDTH-1 downto 0)))
                  else '0';


                  
    bp_upd_valid <= ex1ex2.valid and ex1ex2.is_branch and
                    (not ex1ex2.is_ret) and (not ex1ex2.is_rti) and
                    (not ex1ex2.is_int);
    bp_upd_pc    <= ex1ex2.br_pc;
    bp_upd_taken <= ex2_branch_taken;
    bp_upd_tgt   <= ex1ex2.imm(ADDR_WIDTH-1 downto 0);

    U_HZ : hazard_unit port map(
        id_rs1 => id_read_addr1, id_rs2 => id_read_addr2,
        ex1_is_load => ex1_is_load,
        ex1_rd => idex1.rdst, ex1_reg_we => idex1.reg_we,
        ex2_is_load => ex2_is_load,
        ex2_rd => ex1ex2.rdst, ex2_reg_we => ex1ex2.reg_we,
        mem_busy => mem_busy,
        branch_taken => mispredict,          -- flush only on mispredict
        stall_if => stall_if, stall_id => stall_id,
        flush_if_id => flush_if_id, flush_id_ex1 => flush_id_ex1);

  
    --  ex1 stage: alu and forwarding muxes
    -- extend immediate value to full data width for ALU operations
    ex1_imm_ext <= std_logic_vector(resize(unsigned(idex1.imm), DATA_WIDTH))
                   when idex1.opcode = OP_LDM
                   else std_logic_vector(resize(signed(idex1.imm), DATA_WIDTH));

    -- Forward operands with one extra case beyond the normal single-dest
    -- forwarding unit: SWAP writes both Rdst and Rs2, and the Rs2 value is
    -- carried in rs1_val rather than alu_y.
    process(idex1, ex1ex2, ex2mem, memwb, wb_data, fwd_a_sel)
        variable primary_stage : integer range 1 to 4;
        variable swap_stage    : integer range 1 to 4;
        variable swap_value    : std_logic_vector(DATA_WIDTH-1 downto 0);
    begin
        primary_stage := 4;
        swap_stage    := 4;
        swap_value    := (others => '0');

        case fwd_a_sel is
            when "01" =>
                ex1_opA <= ex1ex2.alu_y;
                primary_stage := 1;
            when "10" =>
                ex1_opA <= ex2mem.alu_y;
                primary_stage := 2;
            when "11" =>
                ex1_opA <= wb_data;
                primary_stage := 3;
            when others =>
                ex1_opA <= idex1.rdata1;
        end case;

        if ex1ex2.valid = '1' and ex1ex2.is_swap = '1' and ex1ex2.rs2 = idex1.rs1 then
            swap_stage := 1;
            swap_value := ex1ex2.rs1_val;
        elsif ex2mem.valid = '1' and ex2mem.is_swap = '1' and ex2mem.rs2 = idex1.rs1 then
            swap_stage := 2;
            swap_value := ex2mem.rs1_val;
        elsif memwb.valid = '1' and memwb.is_swap = '1' and memwb.rs2 = idex1.rs1 then
            swap_stage := 3;
            swap_value := memwb.rs1_val;
        end if;

        if swap_stage < primary_stage then
            ex1_opA <= swap_value;
        end if;
    end process;

    process(idex1, ex1ex2, ex2mem, memwb, wb_data, fwd_b_sel)
        variable primary_stage : integer range 1 to 4;
        variable swap_stage    : integer range 1 to 4;
        variable swap_value    : std_logic_vector(DATA_WIDTH-1 downto 0);
    begin
        primary_stage := 4;
        swap_stage    := 4;
        swap_value    := (others => '0');

        case fwd_b_sel is
            when "01" =>
                ex1_opB_pre <= ex1ex2.alu_y;
                primary_stage := 1;
            when "10" =>
                ex1_opB_pre <= ex2mem.alu_y;
                primary_stage := 2;
            when "11" =>
                ex1_opB_pre <= wb_data;
                primary_stage := 3;
            when others =>
                ex1_opB_pre <= idex1.rdata2;
        end case;

        if ex1ex2.valid = '1' and ex1ex2.is_swap = '1' and ex1ex2.rs2 = idex1.rs2 then
            swap_stage := 1;
            swap_value := ex1ex2.rs1_val;
        elsif ex2mem.valid = '1' and ex2mem.is_swap = '1' and ex2mem.rs2 = idex1.rs2 then
            swap_stage := 2;
            swap_value := ex2mem.rs1_val;
        elsif memwb.valid = '1' and memwb.is_swap = '1' and memwb.rs2 = idex1.rs2 then
            swap_stage := 3;
            swap_value := memwb.rs1_val;
        end if;

        if swap_stage < primary_stage then
            ex1_opB_pre <= swap_value;
        end if;
    end process;

-- select between register operand and immediate value 
    ex1_opB <= ex1_imm_ext when idex1.alu_b_sel = '1' else ex1_opB_pre;
    -- execute ALU operation using selected operands
    U_ALU : alu port map(
        a => ex1_opA, b => ex1_opB, op => idex1.alu_op, cin => c_flag,
        y => ex1_alu_y,
        z_out => ex1_z, n_out => ex1_n, c_out => ex1_c,
        flag_en => ex1_flag_en);


    --  EX2 stage: branch resolution + memory address calc

    process(ex1ex2, z_flag, n_flag, c_flag)
    begin
        ex2_branch_taken <= '0';
        if ex1ex2.valid = '1' and ex1ex2.is_branch = '1' then
            if ex1ex2.is_uncond = '1' then
                ex2_branch_taken <= '1';
            else
                case ex1ex2.branch_cond is
                    when "00" => ex2_branch_taken <= z_flag;
                    when "01" => ex2_branch_taken <= n_flag;
                    when "10" => ex2_branch_taken <= c_flag;
                    when others => ex2_branch_taken <= '1';
                end case;
            end if;
        end if;
    end process;


    process(ex1ex2)
    begin
        ex2_branch_tgt <= unsigned(ex1ex2.imm(ADDR_WIDTH-1 downto 0)); --branch target address
    end process;


    process(ex1ex2, sp)
    begin
        case ex1ex2.mem_addr_sel is
            when "00" =>
                ex2_mem_addr <= ex1ex2.alu_y(ADDR_WIDTH-1 downto 0); --data address 
            when "01" =>
                if ex1ex2.sp_inc = '1' then
                    ex2_mem_addr <= std_logic_vector(sp + 1); --stack -> pop/ret/rti ba2ra mn +1 ashan dlw f empty slot
                else
                    ex2_mem_addr <= std_logic_vector(sp); --push/call/int bakteb fl current then decrement
                end if;
            when others =>
                ex2_mem_addr <= (others => '0');
        end case;
    end process;


  
    -- Data Address (d_addr): men feen?
    -- Priority:
    --   1. INTR_PUSH: → SP (3ashan nekteb el saved PC 3al stack)
    --   2. INTR_FETCH_VEC: → M[1] (ne2ra el vector mn address 1)
    --   3. INTR_FETCH_VEC_ALT: → M[2] (fallback)
    --   4. Normal: → el address elli el EX2 7asbaha
   
    mem_daddr <= std_logic_vector(sp)
                 when intr_state = INTR_PUSH
                 else std_logic_vector(to_unsigned(1, ADDR_WIDTH))
                 when intr_state = INTR_FETCH_VEC
                 else std_logic_vector(to_unsigned(2, ADDR_WIDTH))
                 when intr_state = INTR_FETCH_VEC_ALT
                 else ex2mem.mem_addr;

   
    -- Read Enable (d_re)
    -- Be2ra lama: e7na bne2ra el interrupt vector
    --             aw el instruction nafsha 3ayza te2ra (LDD/POP/RET)
  
    mem_dre <= '1' when intr_state = INTR_FETCH_VEC
               else '1' when intr_state = INTR_FETCH_VEC_ALT
               else ex2mem.mem_re;

   
    -- Write Enable (d_we)
    -- Nekteb lama: e7na fi INTR_PUSH (nekteb el saved PC 3al stack)
    --              aw el instruction 3ayza tekteb (PUSH/STD/CALL)
 
    mem_dwe <= '1' when intr_state = INTR_PUSH
               else ex2mem.mem_we;


    -- Data to Write (d_wdata): eh elli hanektebu?
    -- Priority:
    --   1. INTR_PUSH     → el saved PC (el PC elli hanraga3 leeh ba3d RTI)
    --   2. mem_wdata_sel → PC+1 (lel CALL/INT: nekteb el return address)
    --   3. OP_STD        → rs2_val (el register elli 3ayzen ne7otoh f el memory)
    --   4. gheer keda    → rs1_val (default, lel PUSH)
   
    mem_dwdata <= std_logic_vector(resize(intr_saved_pc, DATA_WIDTH))
                  when intr_state = INTR_PUSH
                  else std_logic_vector(resize(ex2mem.pc_plus_1, DATA_WIDTH))
                  when ex2mem.mem_wdata_sel = '1'
                  else ex2mem.rs2_val
                  when ex2mem.opcode = OP_STD
                  else ex2mem.rs1_val;

    -- El read data: byet3'ir mn el memory mbaasheratan (32 bit kamla)
    mem_rdata_ext <= mem_drdata;

    --  writeback stage: mux back into register file
    process(memwb)
    begin
        case memwb.wb_sel is
            when "00" => wb_data <= memwb.alu_y;-- write alu result back to register
            when "01" => wb_data <= memwb.mem_rd; -- write data loaded from memory
            when "10" => wb_data <= memwb.in_val; -- write value received from input port
            when others => wb_data <= memwb.rs1_val; -- alternative write source used for SWAP instruction
        end case;
    end process;

    --==============================================================
    --  Sequential: pipeline registers, PC, SP, flags, interrupts
    --==============================================================
    process(clk, rst)
        variable target     : unsigned(ADDR_WIDTH-1 downto 0);
        variable sp_next    : unsigned(ADDR_WIDTH-1 downto 0);
    begin
        if rst = '1' then
            pc           <= (others => '0');
            sp           <= (others => '1');
            z_flag       <= '0';
            n_flag       <= '0';
            c_flag       <= '0';
            halted       <= '0';
            intr_pending <= '0';
            intr_active  <= '0';
            intr_state   <= INTR_IDLE;
            intr_saved_pc<= (others => '0');
            reset_done   <= '0';
            ifid_valid   <= '0';
            ifid_instr   <= (others => '0');
            ifid_imm     <= (others => '0');
            ifid_pc_plus_1 <= (others => '0');
            idex1        <= id_ex1_zero;
            ex1ex2       <= ex1_ex2_zero;
            ex2mem       <= ex2_mem_zero;
            memwb        <= mem_wb_zero;
            in_port_lat  <= (others => '0');
            ifid_bp_pred <= '0';
            ifid_bp_tgt  <= (others => '0');
            ifid_br_pc   <= (others => '0');
            out_port     <= (others => '0');

        elsif rising_edge(clk) then

            -- latch input port so IN instruction always sees a stable value
            in_port_lat <= in_port;

            ------------------------------------------------------------
            -- Interrupt: latch incoming pulse
            ------------------------------------------------------------
            if intr = '1' then
                intr_pending <= '1';
            end if;

            ------------------------------------------------------------
            -- Reset-vector boot: first cycle after reset, PC comes from M[0]
            ------------------------------------------------------------
            if reset_done = '0' then
                pc <= unsigned(mem_idata(ADDR_WIDTH-1 downto 0));
                reset_done <= '1';
                -- nothing fetched yet, keep pipeline empty
                ifid_valid <= '0';
                idex1      <= id_ex1_zero;
                ex1ex2     <= ex1_ex2_zero;
                ex2mem     <= ex2_mem_zero;
                memwb      <= mem_wb_zero;
            else

                ----------------------------------------------------------
                --  MEM → WB
                ----------------------------------------------------------
                memwb.valid   <= ex2mem.valid;
                memwb.opcode  <= ex2mem.opcode;
                memwb.rdst    <= ex2mem.rdst;
                memwb.rs1     <= ex2mem.rs1;
                memwb.rs2     <= ex2mem.rs2;
                memwb.alu_y   <= ex2mem.alu_y;
                memwb.mem_rd  <= mem_rdata_ext;
                memwb.rs1_val <= ex2mem.rs1_val;
                memwb.rs2_val <= ex2mem.rs2_val;   -- for SWAP companion
                memwb.in_val  <= in_port_lat;
                memwb.reg_we  <= ex2mem.reg_we;
                memwb.wb_sel  <= ex2mem.wb_sel;
                memwb.is_in   <= ex2mem.is_in;
                memwb.is_swap <= ex2mem.is_swap;

                ----------------------------------------------------------
                --  EX2 → MEM
                ----------------------------------------------------------
                ex2mem.valid        <= ex1ex2.valid;
                ex2mem.opcode       <= ex1ex2.opcode;
                ex2mem.rdst         <= ex1ex2.rdst;
                ex2mem.rs1          <= ex1ex2.rs1;
                ex2mem.rs2          <= ex1ex2.rs2;
                ex2mem.alu_y        <= ex1ex2.alu_y;
                ex2mem.rs1_val      <= ex1ex2.rs1_val;
                ex2mem.rs2_val      <= ex1ex2.rs2_val;
                ex2mem.mem_addr     <= ex2_mem_addr;
                ex2mem.pc_plus_1    <= ex1ex2.pc_plus_1;
                ex2mem.imm          <= ex1ex2.imm;             -- carry imm to MEM (used by INT vector lookup)
                ex2mem.reg_we       <= ex1ex2.reg_we;
                ex2mem.wb_sel       <= ex1ex2.wb_sel;
                ex2mem.mem_re       <= ex1ex2.mem_re;
                ex2mem.mem_we       <= ex1ex2.mem_we;
                ex2mem.mem_wdata_sel<= ex1ex2.mem_wdata_sel;
                ex2mem.is_in        <= ex1ex2.is_in;
                ex2mem.is_out       <= ex1ex2.is_out;
                ex2mem.is_swap      <= ex1ex2.is_swap;
                ex2mem.is_ret       <= ex1ex2.is_ret;
                ex2mem.is_rti       <= ex1ex2.is_rti;
                ex2mem.is_int       <= ex1ex2.is_int;          -- so MEM stage can do M[imm+2] vector lookup

                ----------------------------------------------------------
                --  EX1 → EX2  (capture ALU result + flags)
                --  A branch resolved in EX2 must also kill the younger
                --  instruction currently in EX1; otherwise it can still
                --  write back after IF/ID and ID/EX1 were flushed.
                ----------------------------------------------------------
                if flush_id_ex1 = '1' then
                    ex1ex2 <= ex1_ex2_zero;
                else
                    ex1ex2.valid        <= idex1.valid;
                    ex1ex2.opcode       <= idex1.opcode;
                    ex1ex2.rdst         <= idex1.rdst;
                    ex1ex2.rs1          <= idex1.rs1;
                    ex1ex2.rs2          <= idex1.rs2;     -- needed by SWAP's companion-port write and STD's data-reg
                    ex1ex2.alu_y        <= ex1_alu_y;
                    ex1ex2.rs1_val      <= ex1_opA;
                    ex1ex2.rs2_val      <= ex1_opB_pre;   -- non-imm forwarded value
                    ex1ex2.imm          <= idex1.imm;
                    ex1ex2.pc_plus_1    <= idex1.pc_plus_1;
                    ex1ex2.z_new        <= ex1_z;
                    ex1ex2.n_new        <= ex1_n;
                    ex1ex2.c_new        <= ex1_c;
                    ex1ex2.flag_en      <= ex1_flag_en and idex1.valid;
                    ex1ex2.reg_we       <= idex1.reg_we;
                    ex1ex2.wb_sel       <= idex1.wb_sel;
                    ex1ex2.mem_re       <= idex1.mem_re;
                    ex1ex2.mem_we       <= idex1.mem_we;
                    ex1ex2.mem_addr_sel <= idex1.mem_addr_sel;
                    ex1ex2.mem_wdata_sel<= idex1.mem_wdata_sel;
                    ex1ex2.sp_inc       <= idex1.sp_inc;
                    ex1ex2.sp_dec       <= idex1.sp_dec;
                    ex1ex2.is_branch    <= idex1.is_branch;
                    ex1ex2.is_uncond    <= idex1.is_uncond;
                    ex1ex2.branch_cond  <= idex1.branch_cond;
                    ex1ex2.is_call      <= idex1.is_call;
                    ex1ex2.is_ret       <= idex1.is_ret;
                    ex1ex2.is_rti       <= idex1.is_rti;
                    ex1ex2.is_int       <= idex1.is_int;
                    ex1ex2.is_in        <= idex1.is_in;
                    ex1ex2.is_out       <= idex1.is_out;
                    ex1ex2.is_swap      <= idex1.is_swap;
                    ex1ex2.is_setc      <= idex1.is_setc;
                    ex1ex2.bp_pred      <= idex1.bp_pred;
                    ex1ex2.bp_tgt       <= idex1.bp_tgt;
                    ex1ex2.br_pc        <= idex1.br_pc;
                end if;

                ----------------------------------------------------------
                --  Flags: updated at the EX1 latch point (when flag_en).
                --  Gated by flush_id_ex1 / halted / interrupt-FSM activity
                --  so that a wrong-path instruction (flushed because an
                --  older branch was taken) does NOT corrupt the CCR.
                --
                --  Per spec, only specific opcodes are allowed to touch each
                --  flag.  Decoding from idex1.opcode (rather than from
                --  alu_op) keeps internal ALU re-use (e.g. LDD/STD/LDM use
                --  the adder/mover internally) from polluting Z/N/C.
                --    * Z, N updated by : NOT, INC, ADD, SUB, AND, IADD
                --    * C    updated by : ADD, SUB, INC, IADD, SETC
                --    * taken conditional branches consume/clear their tested
                --      flag, matching the TA branch trace comments.
                ----------------------------------------------------------
                if ex1ex2.valid = '1' and ex1ex2.is_branch = '1' and
                   ex1ex2.is_uncond = '0' and ex2_branch_taken = '1' and
                   halted = '0' and intr_state = INTR_IDLE then
                    case ex1ex2.branch_cond is
                        when "00" => z_flag <= '0';
                        when "01" => n_flag <= '0';
                        when "10" => c_flag <= '0';
                        when others => null;
                    end case;
                end if;

                if idex1.valid = '1' and flush_id_ex1 = '0' and halted = '0' and
                   intr_state = INTR_IDLE then
                    -- Z and N
                    if idex1.opcode = OP_NOT  or idex1.opcode = OP_INC or
                       idex1.opcode = OP_ADD  or idex1.opcode = OP_SUB or
                       idex1.opcode = OP_AND  or idex1.opcode = OP_IADD then
                        z_flag <= ex1_z;
                        n_flag <= ex1_n;
                    end if;
                    -- C
                    if idex1.opcode = OP_ADD  or idex1.opcode = OP_SUB or
                       idex1.opcode = OP_INC  or idex1.opcode = OP_IADD or
                       idex1.opcode = OP_SETC then
                        c_flag <= ex1_c;
                    end if;
                end if;

                ----------------------------------------------------------
                --  ID  ID/EX1  (with stall / flush / halt support) pipline registers gates between stages 
                ----------------------------------------------------------
                --decides what to send to the alu stage
                --lw aayezen ne3ml flush  aw lw el halt is hit 
                if flush_id_ex1 = '1' or
                   (c_is_halt = '1' and ifid_valid = '1') or
                   halted = '1' then
                    idex1 <= id_ex1_zero;                --  emla el registers b zer0 (nop)
                    --lw ha n stall ashan el instruction el fatet mkhlstsh 
                elsif stall_id = '1' then
                    idex1 <= id_ex1_zero;                -- insert a bubble
                    --lw haga gher el fato pass everything from decode ll execute
                else
                    idex1.valid        <= ifid_valid;
                    idex1.opcode       <= id_opcode;
                    idex1.rdst         <= id_rdst;
                    idex1.rs1          <= id_read_addr1;
                    idex1.rs2          <= id_read_addr2;
                    idex1.rdata1       <= id_rdata1;
                    idex1.rdata2       <= id_rdata2;
                    if c_is_int = '1' then
                        idex1.imm      <= id_int_index_imm;-- use interrupt-specific address
                    else
                        idex1.imm      <= id_imm; -- use standard 16-bit constant 
                    end if;
                    --Control signals bn combine el control bit bel ifid_valid
                    --ashan mnktbsh fel memory lw el instruction is bubble
                    idex1.pc_plus_1    <= ifid_pc_plus_1;
                    idex1.reg_we       <= c_reg_we and ifid_valid;
                    idex1.wb_sel       <= c_wb_sel;
                    idex1.alu_op       <= c_alu_op;
                    idex1.alu_b_sel    <= c_alu_b_sel;
                    idex1.mem_re       <= c_mem_re and ifid_valid;
                    idex1.mem_we       <= c_mem_we and ifid_valid;
                    idex1.mem_addr_sel <= c_mem_addr_sel;
                    idex1.mem_wdata_sel<= c_mem_wdata_sel;
                    idex1.sp_inc       <= c_sp_inc and ifid_valid;
                    idex1.sp_dec       <= c_sp_dec and ifid_valid;
                    --signals for branch resolution unit 
                    idex1.is_branch    <= c_is_branch and ifid_valid;
                    idex1.is_uncond    <= c_is_uncond;
                    idex1.branch_cond  <= c_branch_cond;
                    idex1.is_call      <= c_is_call;
                    idex1.is_ret       <= c_is_ret;
                    idex1.is_rti       <= c_is_rti;
                    idex1.is_int       <= c_is_int;
                    idex1.is_in        <= c_is_in;
                    --special flags 
                    idex1.is_out       <= c_is_out;
                    idex1.is_swap      <= c_is_swap;
                    idex1.is_setc      <= c_is_setc;
                    --by pass el guesses el ma3mola fel fetch to be verified later 
                    idex1.bp_pred      <= ifid_bp_pred;
                    idex1.bp_tgt       <= ifid_bp_tgt;
                    idex1.br_pc        <= ifid_br_pc;
                end if;

                ----------------------------------------------------------
                --  IF -> IF/ID  (with stall / flush / halt /
                --               interrupt drain)
                --
                --  Priority of actions on IF/ID:
                --   flush_if_id  : clear (branch mispredict)
                --   stall_if due to load-use : FREEZE IF/ID (hold contents,
                --                              do NOT invalidate - the
                --                              consumer must stay parked)
                --   halt / INT drain / INT FSM active : bubble IF/ID
                --   otherwise : fetch new instruction word
                ----------------------------------------------------------
                if flush_if_id = '1' then
                    --lw ehna mispredict a branch flush el enta feh asap set kolo l zero 
                    -- instruction in fetch ashan dh wrong path 
                    ifid_valid     <= '0';--  khaly el instruction invalid
                    ifid_instr     <= (others => '0');-- wipe el instruction bit
                    ifid_imm       <= (others => '0');
                    ifid_pc_plus_1 <= (others => '0');
                    ifid_bp_pred   <= '0';
                    ifid_bp_tgt    <= (others => '0');
                    ifid_br_pc     <= (others => '0');
                    --stall-> pause button 
                elsif stall_if = '1' and
                      halted = '0' and
                      (c_is_halt = '0' or ifid_valid = '0') and
                      intr_pending = '0' and
                      intr_state = INTR_IDLE then
                        --stall happened 

                    null;--bt hold el register current value  so the same instruction stays in the decode for another cycle
                    -- bubble priority 3 
                elsif halted = '1' or
                      (c_is_halt = '1' and ifid_valid = '1') or
                      (intr_pending = '1' and intr_active = '0') or
                      intr_state /= INTR_IDLE then
                        -- lw el cpu busy or halted bnclear el if/id register to insert bubble 
                    ifid_valid     <= '0';
                    ifid_instr     <= (others => '0');
                    ifid_imm       <= (others => '0');
                    ifid_pc_plus_1 <= (others => '0');
                    ifid_bp_pred   <= '0';
                    ifid_bp_tgt    <= (others => '0');
                    ifid_br_pc     <= (others => '0');
                    -- priority 4 normal fetch 
                else
                --lw mafesh stalls aw flushes , grab el instruction mn el memory , fetch byb3t el new instructions ll decode  hakml el process 3ady 
                    ifid_instr     <= if_instr;-- load el raw instruction bits contain the op code 
                    ifid_imm       <= if_instr(IMM_WIDTH-1 downto 0); -- extract el immediate field 
                    ifid_pc_plus_1 <= if_pc_plus_1;-- pass the incremented pc 
                    ifid_br_pc     <= std_logic_vector(pc);-- recored the current pc for branch unit 
                    ifid_valid     <= '1';-- mark this as a real instruction 

          --- lw el fetch 2al en feh branching 
                    if if_is_branch = '1' then -- lw el guess =1 yb2a hanbranch lw 0 hanstay 
                        ifid_bp_pred <= bp_predict_taken;
                        ifid_bp_tgt  <= bp_predict_tgt; -- hanbranch feen
                    else
                        ifid_bp_pred <= '0';
                        ifid_bp_tgt  <= (others => '0');
                    end if;
                end if;

                ----------------------------------------------------------
                --  PC update priority:
                --    1. Interrupt service FSM (highest)
                --    2. RET/RTI target from MEM stage
                --    3. Immediate branch taken in EX2
                --    4. HLT freeze
                --    5. Stall-IF freeze
                --    6. PC + 1
                ----------------------------------------------------------
                case intr_state is

                when INTR_IDLE =>
                   
                    if intr_pending = '1' and
                       (halted = '1' or
                        (ifid_valid = '0' and idex1.valid = '0' and
                         ex1ex2.valid = '0' and ex2mem.valid = '0' and
                         memwb.valid = '0')) then
                        flags_saved_z <= z_flag;
                        flags_saved_n <= n_flag;
                        flags_saved_c <= c_flag;
                        -- Save the PC of the next instruction to execute.
                        intr_saved_pc <= pc;
                        intr_state    <= INTR_PUSH;
                        intr_pending  <= '0';
                    else
                        -- normal PC flow below
                        if ex2mem.valid = '1' and
                           (ex2mem.is_ret = '1' or ex2mem.is_rti = '1') then
                            pc <= unsigned(mem_drdata(ADDR_WIDTH-1 downto 0));
                            if ex2mem.is_rti = '1' then
                                z_flag <= flags_saved_z;
                                n_flag <= flags_saved_n;
                                c_flag <= flags_saved_c;
                                intr_active <= '0';
                            end if;
                        elsif ex2mem.valid = '1' and ex2mem.is_int = '1' then
                            -- Software INT: push PC+1 already issued via the
                            -- normal MEM-write path; vector is read here via
                            -- the hijacked instruction port (mem_iaddr override
                            -- above).  Spec: PC <- M[index + 2]; flags saved
                            
                            pc            <= unsigned(mem_idata(ADDR_WIDTH-1 downto 0));
                            flags_saved_z <= z_flag;
                            flags_saved_n <= n_flag;
                            flags_saved_c <= c_flag;
                            intr_active   <= '1';
                        elsif mispredict = '1' and
                              ex1ex2.is_ret = '0' and ex1ex2.is_rti = '0' and
                              ex1ex2.is_int = '0' then
                            -- Branch mispredict resolved at EX2.  Two directions:
                            --   (a) actual taken, predicted not-taken   -> go to imm
                            --   (b) actual not-taken, predicted taken   -> go to fall-through
                            if ex2_branch_taken = '1' then
                                pc <= unsigned(ex1ex2.imm(ADDR_WIDTH-1 downto 0));
                            else
                                pc <= unsigned(ex1ex2.pc_plus_1(ADDR_WIDTH-1 downto 0));
                            end if;
                            if ex1ex2.is_int = '1' then
                                flags_saved_z <= z_flag;
                                flags_saved_n <= n_flag;
                                flags_saved_c <= c_flag;
                            end if;
                        elsif c_is_halt = '1' and ifid_valid = '1' then
                            halted <= '1';
                        elsif halted = '1' then
                            null;
                        elsif stall_if = '1' then
                            null;
                        elsif intr_pending = '1' and intr_active = '0' then
                            null;   -- freeze PC while draining for interrupt
                        elsif if_is_branch = '1' and bp_predict_taken = '1' then
                            -- Dynamic BP redirect for a predicted-taken branch.
                            -- The packed immediate is already in this instruction
                            -- word, so the target fetch can begin next cycle.
                            pc <= unsigned(bp_predict_tgt);
                        else
                            pc <= pc + 1;
                        end if;
                    end if;

   -- INTR_PUSH: Nekteb el saved PC 3ala el stack
    
                when INTR_PUSH =>
                    -- write-cycle on memory port: M[SP] <= saved PC, SP--
                    sp <= sp - 1;
                    intr_state <= INTR_FETCH_VEC;
    -- INTR_FETCH_VEC: Ne2ra el interrupt vector mn M[1]
    -- (el interrupt handler address meen?)
                when INTR_FETCH_VEC =>
                    -- read-cycle: d_addr=1, mem_drdata valid this cycle
                    if mem_drdata = x"00000000" then
                        -- The PDF specifies M[1] for hardware interrupts.
                        -- The TA sample places the handler vector at M[2], so
                        -- use M[2] only as a compatibility fallback when M[1]
                        -- is empty.
                        intr_state <= INTR_FETCH_VEC_ALT;
                    else
                        pc <= unsigned(mem_drdata(ADDR_WIDTH-1 downto 0));
                        intr_active  <= '1';
                        halted       <= '0';        -- wake from HLT
                        ifid_valid   <= '0';
                        idex1        <= id_ex1_zero;
                        ex1ex2       <= ex1_ex2_zero;
                        ex2mem       <= ex2_mem_zero;
                        intr_state   <= INTR_GO;
                    end if;
 -- INTR_FETCH_VEC_ALT: Fallback → e2ra mn M[2]
                when INTR_FETCH_VEC_ALT =>
                    pc <= unsigned(mem_drdata(ADDR_WIDTH-1 downto 0));
                    intr_active  <= '1';
                    halted       <= '0';
                    ifid_valid   <= '0';
                    idex1        <= id_ex1_zero;
                    ex1ex2       <= ex1_ex2_zero;
                    ex2mem       <= ex2_mem_zero;
                    intr_state   <= INTR_GO;

                when INTR_GO =>
                    intr_state <= INTR_IDLE;
                end case;
-- El SP byet7addet fi kol cycle 3'aeer fi el interrupt cycles
-- (3ashan el interrupt 3ando SP decrement khass beeh fi INTR_PUSH)
               
    if intr_state = INTR_IDLE then
        -- Bass hena bensha3'al el SP el 3adi (msh fi interrupt)
        sp_next := sp;                    -- ebda2 b el SP el 7ali

        if ex1ex2.sp_dec = '1' then
            -- PUSH / CALL / INT: SP--
            sp_next := sp - 1;
        elsif ex1ex2.sp_inc = '1' then
            -- POP / RET / RTI: SP++
            sp_next := sp + 1;
        end if;

        sp <= sp_next;                    -- 7addet el SP el geded
    end if;
    -- lama msh fi INTR_IDLE: el interrupt howa elli 3'ayer el SP
    -- (INTR_PUSH 3amalna sp-- fo2)

               
                if ex1ex2.valid = '1' and ex1ex2.is_out = '1' then
                    out_port <= ex1ex2.rs1_val;
                end if;

           
            end if;    -- reset_done
        end if;       -- rising_edge
    end process;


    --  Debug outputs
  
    pc_dbg <= std_logic_vector(pc);
    sp_dbg <= std_logic_vector(sp);
    z_dbg  <= z_flag;
    n_dbg  <= n_flag;
    c_dbg  <= c_flag;

end architecture rtl;
