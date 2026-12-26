library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_multiplier_pipeline is
end entity tb_multiplier_pipeline;

architecture Behavioral of tb_multiplier_pipeline is
    constant CLK_PERIOD : time := 4000 ps;
    -- 3 tang thanh ghi: ML/MH, M0..M3, SL/SH
    constant LATENCY    : positive := 3;

    type product_pipe is array (1 to LATENCY) of integer;
    signal expected : product_pipe := (others => 0);
    signal Clk      : std_logic := '0';
    signal A, B     : std_logic_vector(7 downto 0) := (others => '0');
    signal P        : std_logic_vector(15 downto 0);
    signal checking : boolean := false;
    signal sim_done : boolean := false;
begin
    DUT : entity work.multiplier_pipeline
        port map (Clk => Clk, A => A, B => B, P => P);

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

    -- Tich mau cung di qua 3 tang nhu mach that
    process (Clk)
    begin
        if rising_edge(Clk) then
            expected <= to_integer(signed(A)) * to_integer(signed(B)) &
                        expected(1 to LATENCY-1);
        end if;

        if falling_edge(Clk) and checking then
            assert P = std_logic_vector(to_signed(expected(LATENCY), 16))
                report "MULTIPLIER ERROR: EXPECTED " &
                       integer'image(expected(LATENCY)) & ", ACTUAL " &
                       integer'image(to_integer(signed(P)))
                severity failure;
        end if;
    end process;

    process
    begin
        -- Cho so 0 di het pipeline roi moi so sanh
        for cycle in 1 to LATENCY + 1 loop
            wait until falling_edge(Clk);
        end loop;
        checking <= true;

        for a_value in -128 to 127 loop
            for b_value in -128 to 127 loop
                wait until falling_edge(Clk);
                A <= std_logic_vector(to_signed(a_value, 8));
                B <= std_logic_vector(to_signed(b_value, 8));
            end loop;
        end loop;

        for cycle in 1 to LATENCY + 1 loop
            wait until falling_edge(Clk);
        end loop;
        report "ALL MULTIPLIER TESTS PASSED: 65536 PAIRS" severity note;
        sim_done <= true;
        wait;
    end process;
end architecture Behavioral;
