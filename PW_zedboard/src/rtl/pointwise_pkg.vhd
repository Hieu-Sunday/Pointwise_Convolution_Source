library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

package pointwise_pkg is
    constant H              : positive := 8;
    constant W              : positive := 8;
    constant C_IN           : positive := 32;
    constant C_OUT          : positive := 64;
    constant NUM_MUL        : positive := 4;
    constant NUM_GROUP      : positive := C_IN / NUM_MUL;

    constant DATA_WIDTH     : positive := 8;
    constant WORD_WIDTH     : positive := DATA_WIDTH * NUM_MUL;
    constant PRODUCT_WIDTH  : positive := 16;
    constant ADD01_WIDTH    : positive := 17;
    constant ADD2_WIDTH     : positive := 18;
    -- Cong 32 tich 16 bit can 16 + 5 = 21 bit
    constant ACC_CORE_WIDTH : positive := 21;
    constant ACC_WIDTH      : positive := 32;

    constant OUT_IDX_WIDTH  : positive := 12;
    constant G_WIDTH        : positive := 3;
    constant X_ADDR_WIDTH   : positive := 9;
    constant W_ADDR_WIDTH   : positive := 9;
    constant Y_ADDR_WIDTH   : positive := 12;

    constant X_DEPTH        : positive := H * W * NUM_GROUP;
    constant W_DEPTH        : positive := C_OUT * NUM_GROUP;
    constant Y_DEPTH        : positive := H * W * C_OUT;

    constant LAST_IDX : std_logic_vector(OUT_IDX_WIDTH-1 downto 0) :=
        std_logic_vector(to_unsigned(Y_DEPTH-2, OUT_IDX_WIDTH));
    constant LAST_G : std_logic_vector(G_WIDTH-1 downto 0) :=
        std_logic_vector(to_unsigned(NUM_GROUP-1, G_WIDTH));
end package pointwise_pkg;
