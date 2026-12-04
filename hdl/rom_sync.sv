// Project F Library - Synchronous ROM
// (C)2021 Will Green, open source hardware released under the MIT License
// Learn more at https://projectf.io

`default_nettype none
`timescale 1ns / 1ps

module rom_sync #(
    parameter logic [5:0] WIDTH = 6'd8,
    parameter logic [15:0] DEPTH = 16'd256,
    parameter logic [2:0] INIT_KIND = 3'd0,
    parameter string INIT_F = "",
    parameter integer ADDRW = $clog2(DEPTH)
) (
    input  wire logic             pixel_clk,
    input  wire logic [ADDRW-1:0] addr,
    output logic      [WIDTH-1:0] data
);

  logic [WIDTH-1:0] memory[DEPTH];

  initial begin
    if (INIT_KIND == 3'd1) begin
      $display("Create rom_sync with init file '%s'.", INIT_F);
      $readmemh("text_greet.mem", memory);
    end else if (INIT_KIND == 3'd2) begin
      $display("Create rom_sync with init file '%s'.", INIT_F);
      $readmemh("font_unscii_8x8_latin_uc.mem", memory);
    end else if (INIT_KIND == 3'd3) begin
      $display("Create rom_sync with init file '%s'.", INIT_F);
      $readmemh("sinescroll_greet.mem", memory);
    end else if (INIT_KIND == 3'd4) begin
      $display("Create rom_sync with init file '%s'.", INIT_F);
      $readmemh("outline-font-32x32.mem", memory);
    end
  end

  always_ff @(posedge pixel_clk) begin
    data <= memory[addr];
  end
endmodule
