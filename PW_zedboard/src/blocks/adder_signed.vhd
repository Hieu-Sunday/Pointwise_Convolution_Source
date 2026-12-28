library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity adder_signed is
    generic (WIDTH : positive := 17);
    port (
        A : in  std_logic_vector(WIDTH-1 downto 0);
        B : in  std_logic_vector(WIDTH-1 downto 0);
        S : out std_logic_vector(WIDTH-1 downto 0)
    );
end entity adder_signed;

architecture Dataflow of adder_signed is
begin
    S <= std_logic_vector(signed(A) + signed(B));
end architecture Dataflow;
