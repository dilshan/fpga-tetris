/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

create_clock -name clk_27m -period 37.037 -waveform {0 18.518} [get_ports {clk_27m}]

create_clock -name clk_serial -period 7.936 -waveform {0 3.968} [get_nets {clk_serial}]
create_generated_clock -name clk_pixel -source [get_nets {clk_serial}] -divide_by 5 [get_nets {clk_pixel}]