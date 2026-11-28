library ieee;
use ieee.std_logic_1164.all;

entity uart_top is
    generic (
        CLK_FREQ  : integer := 50_000_000;
        BAUD_RATE : integer := 115_200
    );
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        -- передавач
        tx_start : in  std_logic;
        tx_data  : in  std_logic_vector(7 downto 0);
        tx       : out std_logic;
        tx_busy  : out std_logic;
        -- приймач
        rx       : in  std_logic;
        rx_data  : out std_logic_vector(7 downto 0);
        rx_valid : out std_logic;
        rx_error : out std_logic
    );
end entity uart_top;

architecture rtl of uart_top is
begin
    u_tx : entity work.uart_tx
        generic map (CLK_FREQ => CLK_FREQ, BAUD_RATE => BAUD_RATE)
        port map (clk => clk, rst => rst, tx_start => tx_start,
                  tx_data => tx_data, tx => tx, tx_busy => tx_busy);

    u_rx : entity work.uart_rx
        generic map (CLK_FREQ => CLK_FREQ, BAUD_RATE => BAUD_RATE)
        port map (clk => clk, rst => rst, rx => rx,
                  rx_data => rx_data, rx_valid => rx_valid, rx_error => rx_error);
end architecture rtl;
