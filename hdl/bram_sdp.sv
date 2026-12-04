// Project F Library - Simple Dual-Port Block RAM
// (C)2022 Will Green, Open source hardware released under the MIT License
// Learn more at https://projectf.io

`default_nettype none
`timescale 1ns / 1ps

module bram_sdp #(
    parameter logic [5:0] WIDTH = 6'd8,
    parameter logic [15:0] DEPTH = 16'd256,
    parameter logic [0:0] INIT_PAL = 1'd0,
    parameter string INIT_F = "",
    parameter integer ADDRW = $clog2(DEPTH)
) (
    input  wire logic             write_clk,   // write clock (port a)
    input  wire logic             read_clk,    // read clock (port b)
    input  wire logic             we,          // write enable (port a)
    input  wire logic [ADDRW-1:0] addr_write,  // write address (port a)
    input  wire logic [ADDRW-1:0] addr_read,   // read address (port b)
    input  wire logic [WIDTH-1:0] data_in,     // data in (port a)
    output logic      [WIDTH-1:0] data_out     // data out (port b)
);
  logic [WIDTH-1:0] memory[DEPTH];

  initial begin
    if (INIT_PAL) begin
      $display("Load init file '%s' into bram_sdp.", INIT_F);
      $readmemh("sweetie16_4b_0.mem", memory);
    end
  end

  // Port A: Sync Write
  always_ff @(posedge write_clk) begin
    if (we) memory[addr_write] <= data_in;
  end

  // Port B: Sync Read
  always_ff @(posedge read_clk) begin
    data_out <= memory[addr_read];
  end
endmodule
