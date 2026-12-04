// Project F Library - Asynchronous ROM
// (C)2021 Will Green, Open source hardware released under the MIT License
// Learn more at https://projectf.io

`default_nettype none
`timescale 1ns / 1ps

module rom_async #(
    parameter logic [5:0] WIDTH = 6'd8,
    parameter logic [15:0] DEPTH = 16'd256,
    parameter logic [0:0] INIT_SINE = 1'd0,
    parameter string INIT_F = "",
    parameter integer ADDRW = $clog2(DEPTH)
) (
    input  wire logic [ADDRW-1:0] addr,
    output logic      [WIDTH-1:0] data
);

  logic [WIDTH-1:0] memory[DEPTH];

  initial begin
    if (INIT_SINE) begin
      $display("Create rom_async with init file '%s'.", INIT_F);
      $readmemh("sine_table_64x8.mem", memory);
    end
  end

  always_comb data = memory[addr];
endmodule
