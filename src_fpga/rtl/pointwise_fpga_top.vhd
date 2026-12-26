library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.pointwise_pkg.all;

entity pointwise_fpga_top is
    port (
        Clk        : in  std_logic;
        Reset      : in  std_logic;
        Start      : in  std_logic;
        LoadDone   : out std_logic;
        Done       : out std_logic;
        ROEn       : in  std_logic;
        ROAddr     : in  std_logic_vector(Y_ADDR_WIDTH-1 downto 0);
        Data_out   : out std_logic_vector(ACC_WIDTH-1 downto 0);
        CaseSelect : in  std_logic_vector(1 downto 0);
        ReadAllow  : in  std_logic := '1'
    );
end entity pointwise_fpga_top;

architecture Structural of pointwise_fpga_top is
    -- Chan vao sau khi dong bo
    signal Reset_s, Start_s, ReadAllow_s, ROEn_s : std_logic;
    signal CaseSelect_s : std_logic_vector(1 downto 0);
    signal ROAddr_s     : std_logic_vector(Y_ADDR_WIDTH-1 downto 0);

    signal load_addr, weight_addr : unsigned(X_ADDR_WIDTH-1 downto 0);
    signal loading_w, load_done_i : std_logic;
    signal x_we, w_we             : std_logic;
    signal start_core, read_en    : std_logic;
    signal done_i                 : std_logic;

    -- Dia chi va lenh ghi tre 2 nhip cho bang do tre cua ROM
    signal xa_1, xa_2, wa_1, wa_2 : unsigned(X_ADDR_WIDTH-1 downto 0);
    signal x_we_d, w_we_d         : std_logic_vector(1 downto 0);
    signal load_done_d            : std_logic_vector(2 downto 0);
    signal x_rom_q, x_load        : std_logic_vector(WORD_WIDTH-1 downto 0);
    signal w_rom_q, w_load        : std_logic_vector(WORD_WIDTH-1 downto 0);

    function test_word(
        addr      : natural;
        is_weight : boolean;
        case_id   : natural
    ) return std_logic_vector is
        constant major_index : natural := addr / NUM_GROUP;
        constant first_ci    : natural := (addr mod NUM_GROUP) * NUM_MUL;
        variable word_data   : std_logic_vector(WORD_WIDTH-1 downto 0);
        variable ci          : natural;
        variable value       : integer;
    begin
        for lane in 0 to NUM_MUL-1 loop
            ci := first_ci + lane;

            if case_id = 1 then
                -- Toan gia tri bien: tong lon nhat va nho nhat
                value := -128;
                if is_weight and major_index mod 2 = 1 then
                    value := 127;
                end if;
            elsif case_id = 2 then
                -- Xen ke hai gia tri bien -128 va 127
                value := 127;
                if is_weight and (major_index + ci) mod 3 = 0 then
                    value := -128;
                elsif not is_weight and (major_index + ci) mod 2 = 1 then
                    value := -128;
                end if;
            elsif is_weight then
                value := ((major_index * 11 + ci * 7 + 19) mod 256) - 128;
            elsif case_id = 3 then
                -- Moi pixel chi co mot kenh vao khac 0
                value := 0;
                if ci = major_index mod C_IN then
                    value := ((major_index * 3) mod 256) - 128;
                end if;
            else
                value := ((major_index * 17 + ci * 13 + 3) mod 256) - 128;
            end if;

            word_data((lane+1)*DATA_WIDTH-1 downto lane*DATA_WIDTH) :=
                std_logic_vector(to_signed(value, DATA_WIDTH));
        end loop;

        return word_data;
    end function;

    -- Du lieu kiem tra cua 4 case duoc tinh san va dat trong ROM
    type rom_type is array (0 to 4*X_DEPTH-1) of
        std_logic_vector(WORD_WIDTH-1 downto 0);

    function init_rom(is_weight : boolean) return rom_type is
        variable rom : rom_type;
    begin
        for case_id in 0 to 3 loop
            for addr in 0 to X_DEPTH-1 loop
                rom(case_id*X_DEPTH + addr) := test_word(addr, is_weight, case_id);
            end loop;
        end loop;
        return rom;
    end function;

    signal X_ROM : rom_type := init_rom(false);
    signal W_ROM : rom_type := init_rom(true);
    attribute rom_style : string;
    attribute rom_style of X_ROM, W_ROM : signal is "block";
begin
    U_SYNC_CTRL : entity work.sync_n
        generic map (WIDTH => 6)
        port map (
            Clk => Clk,
            D(0) => Reset,   D(1) => Start,   D(2) => ReadAllow,
            D(3) => ROEn,    D(5 downto 4) => CaseSelect,
            Q(0) => Reset_s, Q(1) => Start_s, Q(2) => ReadAllow_s,
            Q(3) => ROEn_s,  Q(5 downto 4) => CaseSelect_s
        );
    U_SYNC_ADDR : entity work.sync_n
        generic map (WIDTH => Y_ADDR_WIDTH)
        port map (Clk => Clk, D => ROAddr, Q => ROAddr_s);

    LoadDone   <= load_done_d(2);
    Done       <= done_i;
    start_core <= Start_s and load_done_d(2);
    read_en    <= ROEn_s and done_i;

    -- Case 3 nap X truoc, sau do nap W theo thu tu dia chi nguoc
    x_we <= not load_done_i and not loading_w;
    w_we <= not load_done_i and loading_w when CaseSelect_s = "11"
            else not load_done_i;
    weight_addr <= not load_addr when CaseSelect_s = "11" else load_addr;

    process (Clk)
    begin
        if rising_edge(Clk) then
            if Reset_s = '1' then
                load_addr   <= (others => '0');
                loading_w   <= '0';
                load_done_i <= '0';
            elsif load_done_i = '0' then
                load_addr <= load_addr + 1;
                if load_addr = X_DEPTH - 1 then
                    if CaseSelect_s = "11" and loading_w = '0' then
                        loading_w <= '1';
                    else
                        load_done_i <= '1';
                    end if;
                end if;
            end if;
        end if;
    end process;

    process (Clk)
    begin
        if rising_edge(Clk) then
            x_rom_q <= X_ROM(to_integer(unsigned(CaseSelect_s) & load_addr));
            w_rom_q <= W_ROM(to_integer(unsigned(CaseSelect_s) & weight_addr));
            x_load  <= x_rom_q;
            w_load  <= w_rom_q;
            xa_1    <= load_addr;
            xa_2    <= xa_1;
            wa_1    <= weight_addr;
            wa_2    <= wa_1;
        end if;
    end process;

    R_X_WE : entity work.shift_reg
        generic map (WIDTH => 2)
        port map (Clk => Clk, Clr => Reset_s, D => x_we, Q => x_we_d);
    R_W_WE : entity work.shift_reg
        generic map (WIDTH => 2)
        port map (Clk => Clk, Clr => Reset_s, D => w_we, Q => w_we_d);
    -- LoadDone len sau khi tu cuoi cung da nam trong RAM
    R_LOAD_DONE : entity work.shift_reg
        generic map (WIDTH => 3)
        port map (Clk => Clk, Clr => Reset_s, D => load_done_i, Q => load_done_d);

    U_CORE : entity work.pointwise_top
        port map (
            Clk       => Clk,
            Reset     => Reset_s,
            Start     => start_core,
            ReadAllow => ReadAllow_s,
            Done      => done_i,
            WXEn      => x_we_d(1),
            WXAddr    => std_logic_vector(xa_2),
            X_in      => x_load,
            WWEn      => w_we_d(1),
            WWAddr    => std_logic_vector(wa_2),
            W_in      => w_load,
            ROEn      => read_en,
            ROAddr    => ROAddr_s,
            Data_out  => Data_out
        );
end architecture Structural;
