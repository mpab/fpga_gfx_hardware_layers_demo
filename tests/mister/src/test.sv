`timescale 1ns / 1ps

module test (
    input clk,
    input reset,

    input pal,
    input scandouble,
    input [1:0] buttons,

    output reg ce_pix,
    output     hvcnt_atzero,

    output reg HBlank,
    output reg HSync,
    output reg VBlank,
    output reg VSync,

    output [globals_pkg::COLOR_BITS-1:0] red,
    output [globals_pkg::COLOR_BITS-1:0] green,
    output [globals_pkg::COLOR_BITS-1:0] blue
);
  import globals_pkg::*;
  mycore u_mycore (.*);
endmodule
