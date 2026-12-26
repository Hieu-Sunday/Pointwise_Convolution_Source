library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.pointwise_pkg.all;

entity tb_pointwise_fpga_top is
end entity;

architecture Behavioral of tb_pointwise_fpga_top is
    -- Component nay dung de gan voi netlist Verilog khi mo phong timing
    component pointwise_fpga_top is
        port (
            Clk, Reset, Start : in  std_logic;
            LoadDone, Done    : out std_logic;
            ROEn              : in  std_logic;
            ROAddr            : in  std_logic_vector(Y_ADDR_WIDTH-1 downto 0);
            Data_out          : out std_logic_vector(ACC_WIDTH-1 downto 0);
            CaseSelect        : in  std_logic_vector(1 downto 0);
            ReadAllow         : in  std_logic
        );
    end component;

    -- Phai trung voi chu ky trong timing_constraint.xdc
    constant CLK_PERIOD  : time := 4000 ps;
    -- Doi chan vao xa thoi diem lay mau cua D-FF tai chan
    constant INPUT_DELAY : time := 2900 ps;

    constant READ_GROUP_COUNT : positive := (Y_DEPTH / 2) * NUM_GROUP;
    -- So nhip du phong cho mach dong bo, pipeline va tre qua chan
    constant IO_CYCLES          : positive := 24;
    constant MAX_RUN_CYCLES     : positive := READ_GROUP_COUNT + 2 * IO_CYCLES;
    constant READ_SETTLE_CYCLES : positive := 11;

    type case_list_t is array (natural range <>) of natural;
    constant CASES : case_list_t(0 to 3) := (0, 1, 2, 3);

    signal Clk, Start, ROEn : std_logic := '0';
    signal Reset, ReadAllow : std_logic := '1';
    signal LoadDone, Done   : std_logic;
    signal ROAddr     : std_logic_vector(Y_ADDR_WIDTH-1 downto 0) := (others => '0');
    signal Data_out   : std_logic_vector(ACC_WIDTH-1 downto 0);
    signal CaseSelect : std_logic_vector(1 downto 0) := "00";
    signal sim_done   : boolean := false;

    function expected_output(addr, case_id : natural) return integer is
        constant pixel       : natural := addr / C_OUT;
        constant out_channel : natural := addr mod C_OUT;
        variable x, w, total : integer := 0;
    begin
        for ci in 0 to C_IN-1 loop
            x := (pixel * 17 + ci * 13 + 3) mod 256 - 128;
            w := (out_channel * 11 + ci * 7 + 19) mod 256 - 128;

            if case_id = 1 then
                x := -128;
                w := -128 + 255 * (out_channel mod 2);
            elsif case_id = 2 then
                x := 127 - 255 * ((pixel + ci) mod 2);
                w := 127;
                if (out_channel + ci) mod 3 = 0 then
                    w := -128;
                end if;
            elsif case_id = 3 then
                x := 0;
                if ci = pixel mod C_IN then
                    x := (pixel * 3) mod 256 - 128;
                end if;
            end if;

            total := total + x * w;
        end loop;
        return total;
    end function;
begin
    DUT : pointwise_fpga_top
        port map (
            Clk        => Clk,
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

    stimulus : process
        variable case_id : natural;
        variable random  : natural := 1;

        procedure tick(count : positive := 1) is
        begin
            for cycle in 1 to count loop
                wait until rising_edge(Clk);
            end loop;
            wait for INPUT_DELAY;
        end procedure;

        procedure check(condition : boolean; message : string) is
        begin
            assert condition
                report "Case " & integer'image(case_id) & ": " & message
                severity failure;
        end procedure;

        procedure apply_reset is
        begin
            CaseSelect <= std_logic_vector(to_unsigned(case_id, 2));
            Reset      <= '1';
            Start      <= '0';
            ReadAllow  <= '1';
            ROEn       <= '0';
            tick(IO_CYCLES);
            check(LoadDone = '0' and Done = '0', "Reset failed");
            Reset <= '0';
        end procedure;

        procedure wait_load_done is
        begin
            for cycle in 1 to X_DEPTH + W_DEPTH + IO_CYCLES loop
                tick;
                exit when LoadDone = '1';
            end loop;
            check(LoadDone = '1', "Load timeout");
        end procedure;

        -- Chay khong ngat doc phai mat it nhat READ_GROUP_COUNT nhip
        procedure wait_done(toggle_start : boolean := false) is
            variable run_cycles : natural := 0;
        begin
            while Done /= '1' and run_cycles < MAX_RUN_CYCLES loop
                -- Start doi luc dang chay thi mach phai bo qua
                if toggle_start and run_cycles = 1000 then
                    Start <= '0';
                elsif toggle_start and run_cycles = 1010 then
                    Start <= '1';
                end if;
                tick;
                run_cycles := run_cycles + 1;
            end loop;
            check(Done = '1', "Done timeout");
            check(run_cycles >= READ_GROUP_COUNT, "Done too early");
        end procedure;

        procedure pause_reads(cycles : positive) is
        begin
            ReadAllow <= '0';
            for cycle in 1 to cycles loop
                tick;
                check(Done = '0', "Done while reading is paused");
            end loop;
            ReadAllow <= '1';
        end procedure;

        procedure clear_done is
        begin
            Start <= '0';
            tick(IO_CYCLES);
            check(Done = '0', "Done did not clear");
        end procedure;

        procedure read_one(addr : natural) is
            constant expected : integer := expected_output(addr, case_id);
        begin
            ROAddr <= std_logic_vector(to_unsigned(addr, Y_ADDR_WIDTH));
            tick(READ_SETTLE_CYCLES);
            check(Data_out = std_logic_vector(to_signed(expected, ACC_WIDTH)),
                  "mismatch at address " & integer'image(addr) &
                  ", expected " & integer'image(expected));
        end procedure;

        procedure read_all(descending : boolean := false) is
        begin
            ROEn <= '1';
            for i in 0 to Y_DEPTH-1 loop
                if descending then
                    read_one(Y_DEPTH-1 - i);
                else
                    read_one(i);
                end if;
            end loop;

            -- ROEn = 0 thi Data_out giu nguyen du ROAddr doi
            ROEn <= '0';
            tick(IO_CYCLES);
            ROAddr <= not ROAddr;
            tick(IO_CYCLES);
            check(Data_out = std_logic_vector(to_signed(expected_output(
                  to_integer(unsigned(not ROAddr)), case_id), ACC_WIDTH)),
                  "Data_out changed while ROEn = 0");
        end procedure;
    begin
        -- Cho global reset cua netlist nha ra
        wait for 200 ns;
        tick;

        for idx in CASES'range loop
            case_id := CASES(idx);
            apply_reset;

            case case_id is
                when 0 =>
                    -- Reset khi dang nap du lieu
                    tick(100);
                    apply_reset;
                    wait_load_done;

                    -- Reset khi dang tinh
                    Start <= '1';
                    tick(100);
                    apply_reset;
                    wait_load_done;

                    -- Ngat doc truoc nhom dau tien
                    ReadAllow <= '0';
                    tick(IO_CYCLES);
                    Start <= '1';
                    pause_reads(2 * IO_CYCLES);

                    -- Ngat 1, 2, ..., 16 nhip, moi lan cach nhau 9 nhip doc
                    -- nen dung lan luot tai du 8 nhom g
                    for length in 1 to 16 loop
                        tick(NUM_GROUP + 1);
                        pause_reads(length);
                    end loop;

                    -- Ngat khi chi con nhom cuoi cung chua doc
                    tick(READ_GROUP_COUNT - 16 * (NUM_GROUP + 1) - 1);
                    pause_reads(3 * IO_CYCLES);
                    for cycle in 1 to IO_CYCLES loop
                        tick;
                        exit when Done = '1';
                    end loop;
                    check(Done = '1', "Done timeout after pauses");
                    read_all;

                when 1 =>
                    -- Bat Start truoc khi nap xong va giu nguyen
                    Start <= '1';
                    wait_load_done;
                    wait_done;

                    -- Start van bang 1 thi Done giu nguyen, khong chay lai
                    tick(100);
                    check(Done = '1', "Done must hold while Start = 1");
                    read_all(descending => true);

                    -- Reset khi Done dang bang 1
                    apply_reset;
                    wait_load_done;

                when 2 =>
                    -- Xung Start khi chua nap xong phai bi bo qua
                    Start <= '1';
                    tick(3);
                    Start <= '0';
                    wait_load_done;
                    tick(100);

                    -- Ngat doc ngau nhien trong ca lan chay
                    Start <= '1';
                    for cycle in 1 to 3 * READ_GROUP_COUNT loop
                        random := (random * 1103 + 12345) mod 65536;
                        if random / 256 < 80 then
                            ReadAllow <= '0';
                        else
                            ReadAllow <= '1';
                        end if;
                        tick;
                        exit when Done = '1';
                    end loop;
                    check(Done = '1', "Done timeout with random pauses");
                    ReadAllow <= '1';
                    read_all;

                when others =>
                    wait_load_done;

                    -- Xung Start 1 nhip: Done chi len 1 nhip roi tu ha
                    Start <= '1';
                    tick;
                    Start <= '0';
                    wait_done;
                    tick;
                    check(Done = '0', "Done must clear after one clock");

                    -- Chay lai khong reset, Start doi giua luc dang chay
                    Start <= '1';
                    wait_done(toggle_start => true);
                    read_all;
            end case;

            clear_done;
            report "CASE " & integer'image(case_id) & " PASS | " &
                   integer'image(Y_DEPTH) & " outputs checked" severity note;
        end loop;

        report "CORE PASS | " & integer'image(CASES'length) & " cases | " &
               integer'image(CASES'length * Y_DEPTH) &
               " outputs checked | clock period " & time'image(CLK_PERIOD)
               severity note;

        sim_done <= true;
        wait;
    end process;
end architecture;
