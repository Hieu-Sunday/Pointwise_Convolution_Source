library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.pointwise_pkg.all;

entity tb_mac_pipeline is
end entity tb_mac_pipeline;

architecture Behavioral of tb_mac_pipeline is
    constant CLK_PERIOD : time := 4000 ps;
    -- Tu luc dua X, W vao den canh ACC chot du lieu do: 8 nhip
    constant ACC_STAGE  : positive := 7;
    constant SUM_COUNT  : positive := 2000;

    signal Clk             : std_logic := '0';
    signal ACC_ld, ACC_sel : std_logic := '0';
    signal XWord, WWord    : std_logic_vector(WORD_WIDTH-1 downto 0) := (others => '0');
    signal Q_ACC           : std_logic_vector(ACC_WIDTH-1 downto 0);

    -- Mo hinh dieu khien: ld_in, first_in di cung X, W va tre 7 nhip
    signal ld_in, first_in   : std_logic := '0';
    signal ld_pipe, sel_pipe : std_logic_vector(ACC_STAGE-1 downto 0) := (others => '0');

    -- Mo hinh ket qua
    type sum_pipe is array (0 to ACC_STAGE-1) of integer;
    signal group_sum    : sum_pipe := (others => 0);
    signal expected_acc : integer := 0;
    signal started      : boolean := false;
    signal sim_done     : boolean := false;
begin
    DUT : entity work.mac_pipeline
        port map (
            Clk     => Clk,
            ACC_ld  => ACC_ld,
            ACC_sel => ACC_sel,
            XWord   => XWord,
            WWord   => WWord,
            Q_ACC   => Q_ACC
        );

    process
    begin
        while not sim_done loop
            Clk <= '0';
            wait for CLK_PERIOD / 2;
            Clk <= '1';
            wait for CLK_PERIOD - CLK_PERIOD / 2;
        end loop;
        wait;
    end process;

    ACC_ld  <= ld_pipe(ACC_STAGE-1);
    ACC_sel <= sel_pipe(ACC_STAGE-1);

    process (Clk)
        variable total : integer;
    begin
        if rising_edge(Clk) then
            total := 0;
            for lane in 0 to NUM_MUL-1 loop
                total := total + to_integer(signed(XWord(lane*8+7 downto lane*8)))
                               * to_integer(signed(WWord(lane*8+7 downto lane*8)));
            end loop;
            group_sum <= total & group_sum(0 to ACC_STAGE-2);
            ld_pipe   <= ld_pipe(ACC_STAGE-2 downto 0) & ld_in;
            sel_pipe  <= sel_pipe(ACC_STAGE-2 downto 0) & not first_in;

            if ACC_ld = '1' then
                started <= true;
                if ACC_sel = '0' then
                    expected_acc <= group_sum(ACC_STAGE-1);
                else
                    expected_acc <= expected_acc + group_sum(ACC_STAGE-1);
                end if;
            end if;
        end if;

        -- So sanh o moi nhip, ke ca nhip ACC_ld = 0 thi ACC phai giu nguyen
        if falling_edge(Clk) and started then
            assert Q_ACC = std_logic_vector(to_signed(expected_acc, ACC_WIDTH))
                report "MAC ERROR: EXPECTED " & integer'image(expected_acc) &
                       ", ACTUAL " & integer'image(to_integer(signed(Q_ACC)))
                severity failure;
        end if;
    end process;

    process
        variable random : natural := 1;

        impure function next_byte return std_logic_vector is
        begin
            random := (random * 1103 + 12345) mod 65536;
            return std_logic_vector(to_unsigned(random / 256, 8));
        end function;
    begin
        for sum in 0 to SUM_COUNT-1 loop
            for g in 0 to NUM_GROUP-1 loop
                -- Chen nhip trong ngau nhien voi du lieu rac
                loop
                    wait until falling_edge(Clk);
                    for lane in 0 to NUM_MUL-1 loop
                        XWord(lane*8+7 downto lane*8) <= next_byte;
                        WWord(lane*8+7 downto lane*8) <= next_byte;
                    end loop;
                    ld_in    <= '0';
                    first_in <= '0';
                    exit when unsigned(next_byte) >= 64;
                end loop;

                ld_in <= '1';
                if g = 0 then
                    first_in <= '1';
                end if;

                -- Hai tong dau dung gia tri bien de thu do rong 21 bit
                if sum = 0 then
                    XWord <= x"80808080";
                    WWord <= x"80808080";
                elsif sum = 1 then
                    XWord <= x"80808080";
                    WWord <= x"7F7F7F7F";
                end if;
            end loop;
        end loop;

        wait until falling_edge(Clk);
        ld_in <= '0';
        for cycle in 1 to ACC_STAGE + 3 loop
            wait until falling_edge(Clk);
        end loop;
        report "MAC PASS | " & integer'image(SUM_COUNT) & " sums checked"
            severity note;
        sim_done <= true;
        wait;
    end process;
end architecture Behavioral;
