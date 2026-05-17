library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.constants_pkg.all;

entity alu is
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
end entity alu;

architecture structural of alu is
    component ripple_adder is
        generic (
            N : integer := 32
        );
        port (
            a    : in  std_logic_vector(N-1 downto 0);
            b    : in  std_logic_vector(N-1 downto 0);
            cin  : in  std_logic;
            s    : out std_logic_vector(N-1 downto 0);
            cout : out std_logic
        );
    end component;

    signal zeros  : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal sub_b  : std_logic_vector(DATA_WIDTH-1 downto 0);

    signal add_s  : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal sub_s  : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal inc_s  : std_logic_vector(DATA_WIDTH-1 downto 0);

    signal add_c  : std_logic;
    signal sub_c  : std_logic;
    signal inc_c  : std_logic;

    signal res     : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal carry   : std_logic;
    signal upd_flg : std_logic;
begin
    zeros <= (others => '0');-- constant zero vector for incrementer and other uses
    sub_b <= not b;

    u_add : ripple_adder
        generic map (
            N => DATA_WIDTH
        )
        port map (
            a    => a,
            b    => b,
            cin  => '0',
            s    => add_s,
            cout => add_c
        );

    u_sub : ripple_adder
        generic map (
            N => DATA_WIDTH
        )
        port map (
            a    => a,
            b    => sub_b,
            cin  => '1',
            s    => sub_s,
            cout => sub_c
        );

    u_inc : ripple_adder
        generic map (
            N => DATA_WIDTH
        )
        port map (
            a    => a,
            b    => zeros,
            cin  => '1',
            s    => inc_s,
            cout => inc_c
        );

    with op select
        res <=
            add_s   when ALU_ADD,
            sub_s   when ALU_SUB,
            a and b when ALU_AND,
            not a   when ALU_NOT,
            inc_s   when ALU_INC,
            b       when ALU_MOV,
            a       when ALU_SETC,
            add_s   when ALU_IADD,
            a       when others;

    with op select
        carry <=
            add_c when ALU_ADD,
            sub_c when ALU_SUB,
            cin   when ALU_AND,
            cin   when ALU_NOT,
            inc_c when ALU_INC,
            cin   when ALU_MOV,
            '1'   when ALU_SETC,
            add_c when ALU_IADD,
            cin   when others;

    upd_flg <= '0' when (op = ALU_MOV or op = ALU_NOP) else '1';

    y       <= res;
    z_out   <= '1' when res = std_logic_vector(to_unsigned(0, DATA_WIDTH)) else '0';
    n_out   <= res(DATA_WIDTH-1);
    c_out   <= carry;
    flag_en <= upd_flg;
end architecture structural;
