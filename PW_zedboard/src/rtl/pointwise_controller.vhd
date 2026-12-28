library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity pointwise_controller is
    port (
        Clk, Reset, Start, ReadAllow : in  std_logic;
        AY_ld, out_idx_eq_4094       : in  std_logic;
        write_pending, ay_eq_4094    : in  std_logic;
        out_idx_clr, g_clr           : out std_logic;
        read_issue, mem_en           : out std_logic;
        Done                         : out std_logic
    );
end entity pointwise_controller;

architecture Behavioral of pointwise_controller is
    signal busy, idle, reading, done_i : std_logic;
    signal start_run : std_logic;
begin
    start_run   <= not busy and not done_i and Start;
    out_idx_clr <= idle;
    g_clr       <= idle;
    mem_en      <= busy;
    read_issue  <= reading and ReadAllow;
    Done        <= done_i;

    process (Clk)
    begin
        if rising_edge(Clk) then
            if Reset = '1' then
                busy    <= '0';
                idle    <= '1';
                reading <= '0';
                done_i  <= '0';
            elsif start_run = '1' then
                busy    <= '1';
                idle    <= '0';
                reading <= '1';
            elsif busy = '1' then
                -- Da doc nhom cuoi: ngung doc, pipeline van chay tiep
                if AY_ld = '1' and out_idx_eq_4094 = '1' then
                    reading <= '0';
                end if;
                -- Da ghi cap cuoi vao RAM Y
                if write_pending = '1' and ay_eq_4094 = '1' then
                    busy   <= '0';
                    idle   <= '1';
                    done_i <= '1';
                end if;
            elsif Start = '0' then
                done_i <= '0';
            end if;
        end if;
    end process;
end architecture Behavioral;
