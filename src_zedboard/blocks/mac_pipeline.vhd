library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.pointwise_pkg.all;

entity mac_pipeline is
    port (
        Clk             : in  std_logic;
        ACC_ld, ACC_sel : in  std_logic;
        WWord, XWord    : in  std_logic_vector(WORD_WIDTH-1 downto 0);
        Q_ACC           : out std_logic_vector(ACC_WIDTH-1 downto 0)
    );
end entity mac_pipeline;

architecture Structural of mac_pipeline is
    signal Q_WWord, Q_XWord : std_logic_vector(WORD_WIDTH-1 downto 0);
    signal P0, P1, P2, P3 : std_logic_vector(PRODUCT_WIDTH-1 downto 0);
    signal Q_P0, Q_P1, Q_P2, Q_P3 : std_logic_vector(PRODUCT_WIDTH-1 downto 0);
    signal P0_ext, P1_ext, P2_ext, P3_ext : std_logic_vector(ADD01_WIDTH-1 downto 0);
    signal S0, S1, Q_S0, Q_S1 : std_logic_vector(ADD01_WIDTH-1 downto 0);
    signal S0_ext, S1_ext, S2, Q_S2 : std_logic_vector(ADD2_WIDTH-1 downto 0);
    signal S2_ext, ACC_mux, S3, Q_ACC_i : std_logic_vector(ACC_CORE_WIDTH-1 downto 0);
begin
    R_WWord : entity work.reg_n
        generic map (WIDTH => WORD_WIDTH)
        port map (Clk => Clk, D => WWord, Q => Q_WWord);
    R_XWord : entity work.reg_n
        generic map (WIDTH => WORD_WIDTH)
        port map (Clk => Clk, D => XWord, Q => Q_XWord);

    U_P0 : entity work.multiplier_pipeline
        port map (Clk => Clk, A => Q_WWord(7 downto 0), B => Q_XWord(7 downto 0), P => P0);
    U_P1 : entity work.multiplier_pipeline
        port map (Clk => Clk, A => Q_WWord(15 downto 8), B => Q_XWord(15 downto 8), P => P1);
    U_P2 : entity work.multiplier_pipeline
        port map (Clk => Clk, A => Q_WWord(23 downto 16), B => Q_XWord(23 downto 16), P => P2);
    U_P3 : entity work.multiplier_pipeline
        port map (Clk => Clk, A => Q_WWord(31 downto 24), B => Q_XWord(31 downto 24), P => P3);

    R_P0 : entity work.reg_n
        generic map (WIDTH => PRODUCT_WIDTH)
        port map (Clk => Clk, D => P0, Q => Q_P0);
    R_P1 : entity work.reg_n
        generic map (WIDTH => PRODUCT_WIDTH)
        port map (Clk => Clk, D => P1, Q => Q_P1);
    R_P2 : entity work.reg_n
        generic map (WIDTH => PRODUCT_WIDTH)
        port map (Clk => Clk, D => P2, Q => Q_P2);
    R_P3 : entity work.reg_n
        generic map (WIDTH => PRODUCT_WIDTH)
        port map (Clk => Clk, D => P3, Q => Q_P3);

    P0_ext <= std_logic_vector(resize(signed(Q_P0), ADD01_WIDTH));
    P1_ext <= std_logic_vector(resize(signed(Q_P1), ADD01_WIDTH));
    P2_ext <= std_logic_vector(resize(signed(Q_P2), ADD01_WIDTH));
    P3_ext <= std_logic_vector(resize(signed(Q_P3), ADD01_WIDTH));

    Add0 : entity work.adder_signed
        generic map (WIDTH => ADD01_WIDTH)
        port map (A => P1_ext, B => P0_ext, S => S0);
    Add1 : entity work.adder_signed
        generic map (WIDTH => ADD01_WIDTH)
        port map (A => P3_ext, B => P2_ext, S => S1);
    R_S0 : entity work.reg_n
        generic map (WIDTH => ADD01_WIDTH)
        port map (Clk => Clk, D => S0, Q => Q_S0);
    R_S1 : entity work.reg_n
        generic map (WIDTH => ADD01_WIDTH)
        port map (Clk => Clk, D => S1, Q => Q_S1);

    S0_ext <= std_logic_vector(resize(signed(Q_S0), ADD2_WIDTH));
    S1_ext <= std_logic_vector(resize(signed(Q_S1), ADD2_WIDTH));
    Add2 : entity work.adder_signed
        generic map (WIDTH => ADD2_WIDTH)
        port map (A => S1_ext, B => S0_ext, S => S2);
    R_S2 : entity work.reg_n
        generic map (WIDTH => ADD2_WIDTH)
        port map (Clk => Clk, D => S2, Q => Q_S2);

    -- Nhom dau cong voi 0, cac nhom sau cong voi tong truoc do
    S2_ext <= std_logic_vector(resize(signed(Q_S2), ACC_CORE_WIDTH));
    mux21_ACC : entity work.mux2_n
        generic map (WIDTH => ACC_CORE_WIDTH)
        port map (A => (others => '0'), B => Q_ACC_i, Sel => ACC_sel, Y => ACC_mux);
    Add3 : entity work.adder_signed
        generic map (WIDTH => ACC_CORE_WIDTH)
        port map (A => S2_ext, B => ACC_mux, S => S3);
    R_ACC : entity work.reg_n
        generic map (WIDTH => ACC_CORE_WIDTH)
        port map (Clk => Clk, En => ACC_ld, D => S3, Q => Q_ACC_i);

    Q_ACC <= std_logic_vector(resize(signed(Q_ACC_i), ACC_WIDTH));
end architecture Structural;
