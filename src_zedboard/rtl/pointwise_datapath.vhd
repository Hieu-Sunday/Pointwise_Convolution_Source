library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.pointwise_pkg.all;

entity pointwise_datapath is
    port (
        Clk, Reset                 : in  std_logic;
        out_idx_clr, g_clr         : in  std_logic;
        read_issue, mem_en         : in  std_logic;
        AY_ld, out_idx_eq_4094     : out std_logic;
        write_pending, ay_eq_4094  : out std_logic;
        WXEn     : in  std_logic;
        WXAddr   : in  std_logic_vector(X_ADDR_WIDTH-1 downto 0);
        X_in     : in  std_logic_vector(WORD_WIDTH-1 downto 0);
        WWEn     : in  std_logic;
        WWAddr   : in  std_logic_vector(W_ADDR_WIDTH-1 downto 0);
        W_in     : in  std_logic_vector(WORD_WIDTH-1 downto 0);
        ROEn     : in  std_logic;
        ROAddr   : in  std_logic_vector(Y_ADDR_WIDTH-1 downto 0);
        Data_out : out std_logic_vector(ACC_WIDTH-1 downto 0)
    );
end entity pointwise_datapath;

architecture Structural of pointwise_datapath is
    signal Q_out_idx : std_logic_vector(OUT_IDX_WIDTH-1 downto 0);
    signal Q_g       : std_logic_vector(G_WIDTH-1 downto 0);
    signal AX, Q_AX  : std_logic_vector(X_ADDR_WIDTH-1 downto 0);
    signal AW, Q_AW  : std_logic_vector(W_ADDR_WIDTH-1 downto 0);
    signal AY, AY_wr : std_logic_vector(Y_ADDR_WIDTH-1 downto 0);
    signal XWord, WWord_E, WWord_O : std_logic_vector(WORD_WIDTH-1 downto 0);
    signal Q_ACC_E, Q_ACC_O        : std_logic_vector(ACC_WIDTH-1 downto 0);
    signal out_g_eq_7, ACC_ld, ACC_sel     : std_logic;
    signal AY_ld_i, AY_wr_ld, AY_wr_eq_4094 : std_logic;
    signal write_pending_i : std_logic;

        -- Cac tin hieu quan sat bang ILA
    attribute mark_debug : string;
    attribute mark_debug of write_pending_i, AY_wr, Q_ACC_E, Q_ACC_O : signal is "true";
begin
    U_MAC_PIPELINE_CTRL : entity work.mac_pipeline_ctrl
        port map (
            Clk => Clk, Reset => Reset,
            read_issue => read_issue, out_g_eq_7 => out_g_eq_7,
            ACC_ld => ACC_ld, ACC_sel => ACC_sel,
            AY_ld => AY_ld_i, AY_wr_ld => AY_wr_ld,
            write_pending => write_pending_i
        );

    -- Counter
    U_INC_OUT_IDX : entity work.inc_out_idx
        port map (
            Clk => Clk, out_idx_clr => out_idx_clr,
            read_issue => read_issue, out_g_eq_7 => out_g_eq_7,
            Q_out_idx => Q_out_idx, out_idx_eq_4094 => out_idx_eq_4094
        );
    U_INC_G : entity work.inc_g
        port map (
            Clk => Clk, g_clr => g_clr, read_issue => read_issue,
            Q_g => Q_g, out_g_eq_7 => out_g_eq_7
        );

    -- Address generator
    U_ADDR : entity work.address_generator
        port map (Q_out_idx => Q_out_idx, Q_g => Q_g, AX => AX, AW => AW);
    R_AX : entity work.reg_n
        generic map (WIDTH => X_ADDR_WIDTH)
        port map (Clk => Clk, D => AX, Q => Q_AX);
    R_AW : entity work.reg_n
        generic map (WIDTH => W_ADDR_WIDTH)
        port map (Clk => Clk, D => AW, Q => Q_AW);

    -- AY co the doi sau 8 nhip, RAM Y ghi o nhip 11 nen can them R_AY_WR
    R_AY : entity work.reg_n
        generic map (WIDTH => Y_ADDR_WIDTH)
        port map (Clk => Clk, En => AY_ld_i, D => Q_out_idx, Q => AY);
    R_AY_WR : entity work.reg_n
        generic map (WIDTH => Y_ADDR_WIDTH)
        port map (Clk => Clk, En => AY_wr_ld, D => AY, Q => AY_wr);

    -- Last write detect
    AY_wr_eq_4094 <= '1' when AY_wr = LAST_IDX else '0';
    R_AY_EQ : entity work.reg_n
        generic map (WIDTH => 1)
        port map (Clk => Clk, D(0) => AY_wr_eq_4094, Q(0) => ay_eq_4094);

    -- Input memory
    U_XMEM : entity work.memory_512x32
        port map (
            Clk => Clk, REn => mem_en, RAddr => Q_AX,
            WEn => WXEn, WAddr => WXAddr, Data_in => X_in,
            Data_out => XWord
        );
    U_WMEM : entity work.weight_memory
        port map (
            Clk => Clk, REn => mem_en, RAddr => Q_AW,
            WEn => WWEn, WAddr => WWAddr, Data_in => W_in,
            Data_out_E => WWord_E, Data_out_O => WWord_O
        );

    -- MAC kenh chan va kenh le
    MAC_E : entity work.mac_pipeline
        port map (
            Clk => Clk, ACC_ld => ACC_ld, ACC_sel => ACC_sel,
            WWord => WWord_E, XWord => XWord, Q_ACC => Q_ACC_E
        );
    MAC_O : entity work.mac_pipeline
        port map (
            Clk => Clk, ACC_ld => ACC_ld, ACC_sel => ACC_sel,
            WWord => WWord_O, XWord => XWord, Q_ACC => Q_ACC_O
        );

    -- Output memory
    U_YMEM : entity work.output_feature_memory
        port map (
            Clk => Clk, WOEn => write_pending_i, AY_wr => AY_wr,
            Q_ACC_E => Q_ACC_E, Q_ACC_O => Q_ACC_O,
            ROEn => ROEn, ROAddr => ROAddr, Data_out => Data_out
        );

    AY_ld         <= AY_ld_i;
    write_pending <= write_pending_i;
end architecture Structural;
