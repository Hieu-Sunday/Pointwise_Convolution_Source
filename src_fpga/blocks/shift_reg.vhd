library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity shift_reg is
    generic (WIDTH : positive := 10);
    port (
        Clk : in  std_logic;
        Clr : in  std_logic;
        D   : in  std_logic;
        Q   : out std_logic_vector(WIDTH-1 downto 0)
    );
end entity shift_reg;

architecture Behavioral of shift_reg is
    signal Q_i : std_logic_vector(WIDTH-1 downto 0);
begin
    process (Clk)
    begin
        if rising_edge(Clk) then
            if Clr = '1' then
                Q_i <= (others => '0');
            else
                Q_i <= Q_i(WIDTH-2 downto 0) & D;
            end if;
        end if;
    end process;

    Q <= Q_i;
end architecture Behavioral;
