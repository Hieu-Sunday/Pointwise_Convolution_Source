library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.pointwise_pkg.all;

entity address_generator is
    port (
        Q_out_idx : in  std_logic_vector(OUT_IDX_WIDTH-1 downto 0);
        Q_g       : in  std_logic_vector(G_WIDTH-1 downto 0);
        AX        : out std_logic_vector(X_ADDR_WIDTH-1 downto 0);
        AW        : out std_logic_vector(W_ADDR_WIDTH-1 downto 0)
    );
end entity address_generator;

architecture Dataflow of address_generator is
begin
    AX <= Q_out_idx(11 downto 6) & Q_g;
    AW <= Q_out_idx(5 downto 0) & Q_g;
end architecture Dataflow;
