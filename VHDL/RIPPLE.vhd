library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ripple_adder is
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
end entity ripple_adder;

architecture structural of ripple_adder is

    component full_adder_1bit is
        port (
            a    : in  std_logic;
            b    : in  std_logic;
            cin  : in  std_logic;
            s    : out std_logic;
            cout : out std_logic
        );
    end component;

    
    signal temp : std_logic_vector(N downto 0);

begin

    temp(0) <= cin;
    loop1 : for i in 0 to N-1 generate
        fx : full_adder_1bit
            port map (
                a    => a(i),
                b    => b(i),
                cin  => temp(i), -- carry from previous stage
                s    => s(i),
                cout => temp(i+1) -- carry to next stage
            );
    end generate;

    -- Final carry out
    cout <= temp(N);

end architecture structural;