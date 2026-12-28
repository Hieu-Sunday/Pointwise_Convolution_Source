library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.pointwise_pkg.all;

entity pointwise_zedboard_top is
    port (
        Clk : in std_logic
    );
end entity pointwise_zedboard_top;

architecture Structural of pointwise_zedboard_top is
    component clk_wiz_0 is
        port (
            clk_out1 : out std_logic;
            clk_out2 : out std_logic;
            locked   : out std_logic;
            clk_in1  : in  std_logic
        );
    end component;

    component vio_0 is
        port (
            clk        : in  std_logic;
            probe_in0  : in  std_logic_vector(0 downto 0);
            probe_in1  : in  std_logic_vector(0 downto 0);
            probe_in2  : in  std_logic_vector(31 downto 0);
            probe_out0 : out std_logic_vector(0 downto 0);
            probe_out1 : out std_logic_vector(0 downto 0);
            probe_out2 : out std_logic_vector(0 downto 0);
            probe_out3 : out std_logic_vector(0 downto 0);
            probe_out4 : out std_logic_vector(1 downto 0);
            probe_out5 : out std_logic_vector(11 downto 0)
        );
    end component;

    -- Clk_core: xung nhip cua loi, doi tan so trong Clocking Wizard
    -- Clk_vio : xung nhip cua VIO, luon giu 100 MHz
    signal Clk_core, Clk_vio : std_logic;

    signal Reset, Start, ReadAllow, ROEn : std_logic;
    signal LoadDone, Done : std_logic;
    signal CaseSelect : std_logic_vector(1 downto 0);
    signal ROAddr     : std_logic_vector(Y_ADDR_WIDTH-1 downto 0);
    signal Data_out   : std_logic_vector(ACC_WIDTH-1 downto 0);
begin
    U_CLK : clk_wiz_0
        port map (
            clk_out1 => Clk_core,
            clk_out2 => Clk_vio,
            locked   => open,
            clk_in1  => Clk
        );

    U_VIO : vio_0
        port map (
            clk           => Clk_vio,
            probe_in0(0)  => LoadDone,
            probe_in1(0)  => Done,
            probe_in2     => Data_out,
            probe_out0(0) => Reset,
            probe_out1(0) => Start,
            probe_out2(0) => ReadAllow,
            probe_out3(0) => ROEn,
            probe_out4    => CaseSelect,
            probe_out5    => ROAddr
        );

    U_FPGA_TOP : entity work.pointwise_fpga_top
        port map (
            Clk        => Clk_core,
            Reset      => Reset,
            Start      => Start,
            LoadDone   => LoadDone,
            Done       => Done,
            ROEn       => ROEn,
            ROAddr     => ROAddr,
            Data_out   => Data_out,
            CaseSelect => CaseSelect,
            ReadAllow  => ReadAllow
        );
end architecture Structural;