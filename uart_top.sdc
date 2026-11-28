# Тактовий сигнал 50 МГц (період 20 нс). Fmax буде знайдено відносно цього обмеження.
create_clock -name clk -period 20.000 [get_ports {clk}]
derive_clock_uncertainty
