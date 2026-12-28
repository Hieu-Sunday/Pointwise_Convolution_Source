library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity memory_512x32 is
    port (
        Clk      : in  std_logic;
        REn      : in  std_logic;
        RAddr    : in  std_logic_vector(8 downto 0);
        WEn      : in  std_logic;
        WAddr    : in  std_logic_vector(8 downto 0);
        Data_in  : in  std_logic_vector(31 downto 0);
        Data_out : out std_logic_vector(31 downto 0)
    );
end entity memory_512x32;

architecture Behavioral of memory_512x32 is
    type ram_type is array (0 to 511) of std_logic_vector(31 downto 0);
    signal RAM : ram_type;
    signal DX  : std_logic_vector(31 downto 0);

    -- Khong doc va ghi cung luc nen BRAM chay duoc o tan so cao nhat
    attribute rw_addr_collision : string;
    attribute rw_addr_collision of RAM : signal is "no";
begin
    process (Clk)
    begin
        if rising_edge(Clk) then
            if WEn = '1' then
                RAM(to_integer(unsigned(WAddr))) <= Data_in;
            end if;
            if REn = '1' then
                DX <= RAM(to_integer(unsigned(RAddr)));
            end if;
            -- R_BRAM_X: thanh ghi ngo ra co san trong BRAM
            Data_out <= DX;
        end if;
    end process;
end architecture Behavioral;
