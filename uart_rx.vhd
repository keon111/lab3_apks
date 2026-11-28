library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity uart_rx is
    generic (
        CLK_FREQ  : integer := 50_000_000;
        BAUD_RATE : integer := 115_200
    );
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        rx       : in  std_logic;
        rx_data  : out std_logic_vector(7 downto 0);
        rx_valid : out std_logic;
        rx_error : out std_logic
    );
end entity uart_rx;

architecture rtl of uart_rx is
    constant CLKS_PER_BIT : integer := CLK_FREQ / BAUD_RATE;

    type state_t is (IDLE, START, DATA, STOP);
    signal state   : state_t := IDLE;

    signal rx_sync1, rx_sync2 : std_logic := '1'; -- 2-тригерний синхронізатор (метастабільність)
    signal clk_cnt : integer range 0 to CLKS_PER_BIT - 1 := 0;
    signal bit_idx : integer range 0 to 7 := 0;
    signal shreg   : std_logic_vector(7 downto 0) := (others => '0');
    signal data_o  : std_logic_vector(7 downto 0) := (others => '0');
    signal valid_o : std_logic := '0';
    signal error_o : std_logic := '0';
begin
    rx_data  <= data_o;
    rx_valid <= valid_o;
    rx_error <= error_o;

    process (clk)
    begin
        if rising_edge(clk) then
            -- синхронізація асинхронного входу
            rx_sync1 <= rx;
            rx_sync2 <= rx_sync1;

            valid_o <= '0';
            error_o <= '0';

            if rst = '1' then
                state   <= IDLE;
                clk_cnt <= 0;
                bit_idx <= 0;
            else
                case state is

                    when IDLE =>
                        clk_cnt <= 0;
                        bit_idx <= 0;
                        if rx_sync2 = '0' then      -- виявлено старт-біт
                            state <= START;
                        end if;

                    when START =>                   -- чекаємо середину старт-біта
                        if clk_cnt = (CLKS_PER_BIT - 1) / 2 then
                            if rx_sync2 = '0' then  -- старт-біт підтверджено
                                clk_cnt <= 0;
                                state   <= DATA;
                            else                    -- хибний імпульс
                                state <= IDLE;
                            end if;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;

                    when DATA =>                    -- семплуємо в середині кожного біта
                        if clk_cnt = CLKS_PER_BIT - 1 then
                            clk_cnt        <= 0;
                            shreg(bit_idx) <= rx_sync2;
                            if bit_idx = 7 then
                                bit_idx <= 0;
                                state   <= STOP;
                            else
                                bit_idx <= bit_idx + 1;
                            end if;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;

                    when STOP =>
                        if clk_cnt = CLKS_PER_BIT - 1 then
                            clk_cnt <= 0;
                            state   <= IDLE;
                            if rx_sync2 = '1' then
                                data_o  <= shreg;
                                valid_o <= '1';
                            else
                                error_o <= '1';     -- помилка кадру
                            end if;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;

                end case;
            end if;
        end if;
    end process;
end architecture rtl;
