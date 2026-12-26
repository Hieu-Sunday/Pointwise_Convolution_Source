library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.pointwise_pkg.all;

entity pointwise_top is
    port (
        Clk, Reset, Start : in std_logic;
        Done : out std_logic;
        WXEn : in std_logic;
        WXAddr : in std_logic_vector(X_ADDR_WIDTH-1 downto 0);
        X_in : in std_logic_vector(WORD_WIDTH-1 downto 0);
        WWEn : in std_logic;
        WWAddr : in std_logic_vector(W_ADDR_WIDTH-1 downto 0);
        W_in : in std_logic_vector(WORD_WIDTH-1 downto 0);
        ROEn : in std_logic;
        ROAddr : in std_logic_vector(Y_ADDR_WIDTH-1 downto 0);
        Data_out : out std_logic_vector(ACC_WIDTH-1 downto 0);
        ReadAllow : in std_logic
    );
end entity pointwise_top;

architecture Structural of pointwise_top is
    signal out_idx_clr, g_clr, read_issue, mem_en : std_logic;
    signal AY_ld, out_idx_eq_4094, write_pending, ay_eq_4094 : std_logic;
begin
    U_CTRL : entity work.pointwise_controller
        port map (
            Clk => Clk, Reset => Reset, Start => Start, ReadAllow => ReadAllow,
            AY_ld => AY_ld, out_idx_eq_4094 => out_idx_eq_4094,
            write_pending => write_pending, ay_eq_4094 => ay_eq_4094,
            out_idx_clr => out_idx_clr, g_clr => g_clr,
            read_issue => read_issue, mem_en => mem_en, Done => Done
        );
    U_DP : entity work.pointwise_datapath
        port map (
            Clk => Clk, Reset => Reset,
            out_idx_clr => out_idx_clr, g_clr => g_clr,
            read_issue => read_issue, mem_en => mem_en,
            AY_ld => AY_ld, out_idx_eq_4094 => out_idx_eq_4094,
            write_pending => write_pending, ay_eq_4094 => ay_eq_4094,
            WXEn => WXEn, WXAddr => WXAddr, X_in => X_in,
            WWEn => WWEn, WWAddr => WWAddr, W_in => W_in,
            ROEn => ROEn, ROAddr => ROAddr, Data_out => Data_out
        );
end architecture Structural;
