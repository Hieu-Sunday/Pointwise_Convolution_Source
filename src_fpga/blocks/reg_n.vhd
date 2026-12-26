library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity reg_n is
    generic (WIDTH : positive := 8);
    port (
        Clk : in  std_logic;
        Clr : in  std_logic := '0';
        En  : in  std_logic := '1';
        D   : in  std_logic_vector(WIDTH-1 downto 0);
        Q   : out std_logic_vector(WIDTH-1 downto 0)
    );
end entity reg_n;

architecture Behavioral of reg_n is
begin
    process (Clk)
    begin
        if rising_edge(Clk) then
            if Clr = '1' then
                Q <= (others => '0');
            elsif En = '1' then
                Q <= D;
            end if;
        end if;
    end process;
end architecture Behavioral;
