library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity full_adder_1bit is
    port (
        a    : in  std_logic;
        b    : in  std_logic;
        cin  : in  std_logic;
        s    : out std_logic;
        cout : out std_logic
    );
end entity full_adder_1bit;

architecture rtl of full_adder_1bit is
begin
    s    <= a XOR b XOR cin;
    cout <= (a AND b) OR (cin AND (a XOR b));
end architecture rtl;