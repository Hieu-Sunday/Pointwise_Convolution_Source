library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity multiplier_pipeline is
    port (
        Clk  : in  std_logic;
        A, B : in  std_logic_vector(7 downto 0);
        P    : out std_logic_vector(15 downto 0)
    );
end entity multiplier_pipeline;

architecture Structural of multiplier_pipeline is
    signal M0, M1, M2, M3         : std_logic_vector(7 downto 0);
    signal Q_M0, Q_M1, Q_M2, Q_M3 : std_logic_vector(7 downto 0);
    signal M0_ext, M1_shift       : std_logic_vector(11 downto 0);
    signal M2_shift               : std_logic_vector(11 downto 0);
    signal M2_ext, M3_shift       : std_logic_vector(15 downto 0);
    signal SL, Q_SL               : std_logic_vector(11 downto 0);
    signal SH, Q_SH, SL_ext       : std_logic_vector(15 downto 0);
begin
    -- 4 bit thap khong dau, 4 bit cao co dau
    U_M0 : entity work.multiplier_4x4_pipeline
        generic map (A_SIGNED => false, B_SIGNED => false)
        port map (Clk => Clk, A => A(3 downto 0), B => B(3 downto 0), M => M0);
    U_M1 : entity work.multiplier_4x4_pipeline
        generic map (A_SIGNED => true, B_SIGNED => false)
        port map (Clk => Clk, A => A(7 downto 4), B => B(3 downto 0), M => M1);
    U_M2 : entity work.multiplier_4x4_pipeline
        generic map (A_SIGNED => false, B_SIGNED => true)
        port map (Clk => Clk, A => A(3 downto 0), B => B(7 downto 4), M => M2);
    U_M3 : entity work.multiplier_4x4_pipeline
        generic map (A_SIGNED => true, B_SIGNED => true)
        port map (Clk => Clk, A => A(7 downto 4), B => B(7 downto 4), M => M3);

    R_M0 : entity work.reg_n
        generic map (WIDTH => 8)
        port map (Clk => Clk, D => M0, Q => Q_M0);
    R_M1 : entity work.reg_n
        generic map (WIDTH => 8)
        port map (Clk => Clk, D => M1, Q => Q_M1);
    R_M2 : entity work.reg_n
        generic map (WIDTH => 8)
        port map (Clk => Clk, D => M2, Q => Q_M2);
    R_M3 : entity work.reg_n
        generic map (WIDTH => 8)
        port map (Clk => Clk, D => M3, Q => Q_M3);

    M0_ext   <= "0000" & Q_M0;
    M1_shift <= Q_M1 & "0000";
    M2_shift <= Q_M2 & "0000";
    M2_ext   <= std_logic_vector(resize(signed(M2_shift), 16));
    M3_shift <= Q_M3 & "00000000";

    Add_SL : entity work.adder_signed
        generic map (WIDTH => 12)
        port map (A => M0_ext, B => M1_shift, S => SL);
    Add_SH : entity work.adder_signed
        generic map (WIDTH => 16)
        port map (A => M2_ext, B => M3_shift, S => SH);

    R_SL : entity work.reg_n
        generic map (WIDTH => 12)
        port map (Clk => Clk, D => SL, Q => Q_SL);
    R_SH : entity work.reg_n
        generic map (WIDTH => 16)
        port map (Clk => Clk, D => SH, Q => Q_SH);

    SL_ext <= std_logic_vector(resize(signed(Q_SL), 16));
    Add_P : entity work.adder_signed
        generic map (WIDTH => 16)
        port map (A => SL_ext, B => Q_SH, S => P);
end architecture Structural;
