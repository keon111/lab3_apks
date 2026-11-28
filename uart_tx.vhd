library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity uart_tx is
    generic (
        CLK_FREQ  : integer := 50_000_000;
        BAUD_RATE : integer := 115_200
    );
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        tx_start : in  std_logic;
        tx_data  : in  std_logic_vector(7 downto 0);
        tx       : out std_logic;
        tx_busy  : out std_logic
    );
end entity uart_tx;

architecture rtl of uart_tx is
    -- Кількість тактів clk на один біт (дільник частоти для baud rate)
    constant CLKS_PER_BIT : integer := CLK_FREQ / BAUD_RATE;

    type state_t is (IDLE, START, DATA, STOP);
    signal state   : state_t := IDLE;

    signal clk_cnt : integer range 0 to CLKS_PER_BIT - 1 := 0; -- лічильник тактів біта
    signal bit_idx : integer range 0 to 7 := 0;                -- номер біта, що передається
    signal shreg   : std_logic_vector(7 downto 0) := (others => '0'); -- зсувний регістр даних
    signal tx_reg  : std_logic := '1';                         -- регістр лінії TxD
begin
    tx      <= tx_reg;
    tx_busy <= '0' when state = IDLE else '1';

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state   <= IDLE;
                clk_cnt <= 0;
                bit_idx <= 0;
                tx_reg  <= '1';
            else
                case state is

                    when IDLE =>
                        tx_reg  <= '1';
                        clk_cnt <= 0;
                        bit_idx <= 0;
                        if tx_start = '1' then
                            shreg <= tx_data;   -- фіксуємо дані
                            state <= START;
                        end if;

                    when START =>               -- стартовий біт = '0'
                        tx_reg <= '0';
                        if clk_cnt = CLKS_PER_BIT - 1 then
                            clk_cnt <= 0;
                            state   <= DATA;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;

                    when DATA =>                -- 8 біт даних, LSB першим
                        tx_reg <= shreg(bit_idx);
                        if clk_cnt = CLKS_PER_BIT - 1 then
                            clk_cnt <= 0;
                            if bit_idx = 7 then
                                bit_idx <= 0;
                                state   <= STOP;
                            else
                                bit_idx <= bit_idx + 1;
                            end if;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;

                    when STOP =>                -- стоповий біт = '1'
                        tx_reg <= '1';
                        if clk_cnt = CLKS_PER_BIT - 1 then
                            clk_cnt <= 0;
                            state   <= IDLE;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;

                end case;
            end if;
        end if;
    end process;
end architecture rtl;
