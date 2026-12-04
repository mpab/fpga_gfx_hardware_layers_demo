// Project F Library - Simple Colour Lookup Table
// (C)2022 Will Green, open source hardware released under the MIT License
// Learn more at https://projectf.io

`default_nettype none
`timescale 1ns / 1ps

module clut_simple #(
    parameter logic [3:0] CIDXW = 4'd4,  // colour index width (bits)
    parameter logic [0:0] INIT_PAL = 1'd0,  // load the palette ROM
    parameter string F_PAL = ""  // init file for colour palette
) (
    input  wire logic                                 write_clk,   // write clock
    input  wire logic                                 read_clk,    // read clock
    input  wire logic                                 we,          // write enable
    input  wire logic [                    CIDXW-1:0] cidx_write,  // colour index to write
    input  wire logic [                    CIDXW-1:0] cidx_read,   // colour index to read
    input  wire logic [globals_pkg::CHAN_x3_BITS-1:0] colr_in,     // write colour
    output logic      [globals_pkg::CHAN_x3_BITS-1:0] colr_out     // read colour
);

  localparam logic [15:0] DEPTH = 16'(1 << CIDXW);

  bram_sdp #(
      .WIDTH(globals_pkg::CHAN_x3_BITS),
      .DEPTH(DEPTH),
      .INIT_PAL(INIT_PAL),
      .INIT_F(F_PAL)
  ) bram_clut (
      .write_clk,
      .read_clk,
      .we,
      .addr_write(cidx_write),
      .addr_read(cidx_read),
      .data_in(colr_in),
      .data_out(colr_out)
  );
endmodule
