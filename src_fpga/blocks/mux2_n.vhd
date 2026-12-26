library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity mux2_n is
    generic (WIDTH : positive := 8);
    port (
        A   : in  std_logic_vector(WIDTH-1 downto 0);
        B   : in  std_logic_vector(WIDTH-1 downto 0);
        Sel : in  std_logic;
        Y   : out std_logic_vector(WIDTH-1 downto 0)
    );
end entity mux2_n;

architecture Dataflow of mux2_n is
begin
    Y <= A when Sel = '0' else B;
end architecture Dataflow;
