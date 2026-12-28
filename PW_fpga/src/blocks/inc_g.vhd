library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.pointwise_pkg.all;

entity inc_g is
    port (
        Clk        : in  std_logic;
        g_clr      : in  std_logic;
        read_issue : in  std_logic;
        Q_g        : out std_logic_vector(G_WIDTH-1 downto 0);
        out_g_eq_7 : out std_logic
    );
end entity inc_g;

architecture Structural of inc_g is
    signal Q_g_i, S_g : std_logic_vector(G_WIDTH-1 downto 0);
begin
    S_g <= std_logic_vector(unsigned(Q_g_i) + 1);

    R_g : entity work.reg_n
        generic map (WIDTH => G_WIDTH)
        port map (Clk => Clk, Clr => g_clr, En => read_issue, D => S_g, Q => Q_g_i);

    Q_g        <= Q_g_i;
    out_g_eq_7 <= '1' when Q_g_i = LAST_G else '0';
end architecture Structural;
