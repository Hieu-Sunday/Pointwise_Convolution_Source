library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity weight_memory is
    port (
        Clk        : in  std_logic;
        REn        : in  std_logic;
        RAddr      : in  std_logic_vector(8 downto 0);
        WEn        : in  std_logic;
        WAddr      : in  std_logic_vector(8 downto 0);
        Data_in    : in  std_logic_vector(31 downto 0);
        Data_out_E : out std_logic_vector(31 downto 0);
        Data_out_O : out std_logic_vector(31 downto 0)
    );
end entity weight_memory;

architecture Behavioral of weight_memory is
    type ram_type is array (0 to 255) of std_logic_vector(31 downto 0);
    signal Bank_E, Bank_O : ram_type;
    signal RRow, WRow     : std_logic_vector(7 downto 0);
    signal DW_E, DW_O     : std_logic_vector(31 downto 0);

    attribute rw_addr_collision : string;
    attribute rw_addr_collision of Bank_E, Bank_O : signal is "no";
begin
    -- Bit 3 la bit thap nhat cua kenh ra: 0 ghi bank chan, 1 ghi bank le
    RRow <= RAddr(8 downto 4) & RAddr(2 downto 0);
    WRow <= WAddr(8 downto 4) & WAddr(2 downto 0);

    process (Clk)
    begin
        if rising_edge(Clk) then
            if WEn = '1' then
                if WAddr(3) = '0' then
                    Bank_E(to_integer(unsigned(WRow))) <= Data_in;
                else
                    Bank_O(to_integer(unsigned(WRow))) <= Data_in;
                end if;
            end if;
            if REn = '1' then
                DW_E <= Bank_E(to_integer(unsigned(RRow)));
                DW_O <= Bank_O(to_integer(unsigned(RRow)));
            end if;
            -- R_BRAM_W_E, R_BRAM_W_O: thanh ghi ngo ra co san trong BRAM
            Data_out_E <= DW_E;
            Data_out_O <= DW_O;
        end if;
    end process;
end architecture Behavioral;
