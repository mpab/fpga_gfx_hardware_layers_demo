`timescale 1ns / 1ps

module test #(
    int COORDSPC = 16,
    int COLSPC   = 10
) (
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

    output [COLSPC-1:0] red,
    output [COLSPC-1:0] green,
    output [COLSPC-1:0] blue
);

  mycore u_mycore (.*);
endmodule
