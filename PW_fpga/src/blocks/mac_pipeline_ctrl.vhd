library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity mac_pipeline_ctrl is
    port (
        Clk, Reset             : in  std_logic;
        read_issue, out_g_eq_7 : in  std_logic;
        ACC_ld, ACC_sel        : out std_logic;
        AY_ld, AY_wr_ld        : out std_logic;
        write_pending          : out std_logic
    );
end entity mac_pipeline_ctrl;

architecture Structural of mac_pipeline_ctrl is
    signal valid, last      : std_logic_vector(9 downto 0);
    signal AY_ld_i, Q_first : std_logic;
    signal D_wr_pd          : std_logic;
begin
    AY_ld_i <= read_issue and out_g_eq_7;

    -- valid: nhip nay co du lieu that, last: day la nhom g = 7
    Valid10bit_SHL : entity work.shift_reg
        generic map (WIDTH => 10)
        port map (Clk => Clk, Clr => Reset, D => read_issue, Q => valid);
    Last10bit_SHL : entity work.shift_reg
        generic map (WIDTH => 10)
        port map (Clk => Clk, Clr => Reset, D => AY_ld_i, Q => last);

    -- R_ACC_first: Reset dat len 1 de nhom dau tien bat dau tong moi
    process (Clk)
    begin
        if rising_edge(Clk) then
            if Reset = '1' then
                Q_first <= '1';
            elsif valid(9) = '1' then
                Q_first <= last(9);
            end if;
        end if;
    end process;

    D_wr_pd <= valid(9) and last(9);
    R_write_pend : entity work.reg_n
        generic map (WIDTH => 1)
        port map (Clk => Clk, Clr => Reset, D(0) => D_wr_pd, Q(0) => write_pending);

    ACC_ld   <= valid(9);
    ACC_sel  <= not Q_first;
    AY_ld    <= AY_ld_i;
    AY_wr_ld <= last(6);
end architecture Structural;
