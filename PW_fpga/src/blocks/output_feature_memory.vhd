library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity output_feature_memory is
    port (
        Clk      : in  std_logic;
        WOEn     : in  std_logic;
        AY_wr    : in  std_logic_vector(11 downto 0);
        Q_ACC_E  : in  std_logic_vector(31 downto 0);
        Q_ACC_O  : in  std_logic_vector(31 downto 0);
        ROEn     : in  std_logic;
        ROAddr   : in  std_logic_vector(11 downto 0);
        Data_out : out std_logic_vector(31 downto 0)
    );
end entity output_feature_memory;

architecture Behavioral of output_feature_memory is
    type ram_type is array (0 to 2047) of std_logic_vector(31 downto 0);
    signal Bank_E, Bank_O : ram_type;
    signal Read_E, Read_O : std_logic_vector(31 downto 0);
    signal Read_bank      : std_logic;

    attribute ram_style : string;
    attribute ram_style of Bank_E, Bank_O : signal is "block";
    attribute rw_addr_collision : string;
    attribute rw_addr_collision of Bank_E, Bank_O : signal is "no";
begin
    process (Clk)
    begin
        if rising_edge(Clk) then
            if WOEn = '1' then
                Bank_E(to_integer(unsigned(AY_wr(11 downto 1)))) <= Q_ACC_E;
                Bank_O(to_integer(unsigned(AY_wr(11 downto 1)))) <= Q_ACC_O;
            end if;
            if ROEn = '1' then
                Read_E    <= Bank_E(to_integer(unsigned(ROAddr(11 downto 1))));
                Read_O    <= Bank_O(to_integer(unsigned(ROAddr(11 downto 1))));
                Read_bank <= ROAddr(0);
            end if;
        end if;
    end process;

    Data_out <= Read_E when Read_bank = '0' else Read_O;
end architecture Behavioral;
