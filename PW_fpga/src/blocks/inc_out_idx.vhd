library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.pointwise_pkg.all;

entity inc_out_idx is
    port (
        Clk             : in  std_logic;
        out_idx_clr     : in  std_logic;
        read_issue      : in  std_logic;
        out_g_eq_7      : in  std_logic;
        Q_out_idx       : out std_logic_vector(OUT_IDX_WIDTH-1 downto 0);
        out_idx_eq_4094 : out std_logic
    );
end entity inc_out_idx;

architecture Structural of inc_out_idx is
    signal Q_out_idx_i, S_out_idx : std_logic_vector(OUT_IDX_WIDTH-1 downto 0);
    signal out_idx_ld, D_last_idx : std_logic;
begin
    -- Tang 2 vi hai MAC tinh cung luc kenh chan va kenh le
    S_out_idx  <= std_logic_vector(unsigned(Q_out_idx_i) + 2);
    out_idx_ld <= read_issue and out_g_eq_7;

    R_out_idx : entity work.reg_n
        generic map (WIDTH => OUT_IDX_WIDTH)
        port map (Clk => Clk, Clr => out_idx_clr, En => out_idx_ld,
                  D => S_out_idx, Q => Q_out_idx_i);

    -- Chot tre 1 nhip van dung vi out_idx giu nguyen it nhat 8 nhip
    D_last_idx <= '1' when Q_out_idx_i = LAST_IDX else '0';
    R_last_idx : entity work.reg_n
        generic map (WIDTH => 1)
        port map (Clk => Clk, D(0) => D_last_idx, Q(0) => out_idx_eq_4094);

    Q_out_idx <= Q_out_idx_i;
end architecture Structural;
