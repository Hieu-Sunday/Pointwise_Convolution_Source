library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity multiplier_4x4_pipeline is
    generic (
        A_SIGNED : boolean := false;
        B_SIGNED : boolean := false
    );
    port (
        Clk  : in  std_logic;
        A, B : in  std_logic_vector(3 downto 0);
        M    : out std_logic_vector(7 downto 0)
    );
end entity multiplier_4x4_pipeline;

architecture Structural of multiplier_4x4_pipeline is
    signal A_ext          : signed(4 downto 0);
    signal B_low, B_high  : signed(2 downto 0);
    signal ML, MH         : std_logic_vector(7 downto 0);
    signal Q_ML, Q_MH     : std_logic_vector(7 downto 0);
    signal MH_shift       : std_logic_vector(7 downto 0);

    -- Chi nhan bang LUT, khong dung DSP
    attribute use_dsp : string;
    attribute use_dsp of ML, MH : signal is "no";
begin
    -- Them 1 bit dau: so khong dau them 0, so co dau lap lai bit cao nhat
    A_ext  <= signed(A(3) & A) when A_SIGNED else signed('0' & A);
    B_low  <= signed('0' & B(1 downto 0));
    B_high <= signed(B(3) & B(3 downto 2)) when B_SIGNED
              else signed('0' & B(3 downto 2));

    ML <= std_logic_vector(A_ext * B_low);
    MH <= std_logic_vector(A_ext * B_high);

    R_ML : entity work.reg_n
        generic map (WIDTH => 8)
        port map (Clk => Clk, D => ML, Q => Q_ML);
    R_MH : entity work.reg_n
        generic map (WIDTH => 8)
        port map (Clk => Clk, D => MH, Q => Q_MH);

    -- M = ML + MH x 4
    MH_shift <= Q_MH(5 downto 0) & "00";
    Add_M : entity work.adder_signed
        generic map (WIDTH => 8)
        port map (A => Q_ML, B => MH_shift, S => M);
end architecture Structural;
