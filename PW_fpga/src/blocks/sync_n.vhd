library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Dong bo chan vao voi Clk bang 3 D-FF noi tiep, D-FF dau dat ngay tai chan
entity sync_n is
    generic (WIDTH : positive := 1);
    port (
        Clk : in  std_logic;
        D   : in  std_logic_vector(WIDTH-1 downto 0);
        Q   : out std_logic_vector(WIDTH-1 downto 0)
    );
end entity sync_n;

architecture Behavioral of sync_n is
    signal Q1, Q2, Q3 : std_logic_vector(WIDTH-1 downto 0);
    attribute IOB : string;
    attribute IOB of Q1 : signal is "TRUE";
    attribute ASYNC_REG : string;
    attribute ASYNC_REG of Q1, Q2, Q3 : signal is "TRUE";
begin
    process (Clk)
    begin
        if rising_edge(Clk) then
            Q1 <= D;
            Q2 <= Q1;
            Q3 <= Q2;
        end if;
    end process;

    Q <= Q3;
end architecture Behavioral;
