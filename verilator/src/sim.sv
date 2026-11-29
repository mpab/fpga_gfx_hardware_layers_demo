`timescale 1ns / 1ps

module sim #(
    H_RES = 640,
    V_RES = 480,
    COORDSPC = 16,  // coordinate space (bits)
    COLSPC = 10  // color space (bits)
) (
    input  logic                       pixel_clk,
    input  logic                       pixel_rst_n,
    input  logic        [         1:0] res_sel,
    input  logic        [         1:0] demo_sel,
    output logic                       beam_active,
    output logic                       v_sync,
    output logic                       h_sync,
    output logic                       frame_start,
    output logic                       line_start,
    output logic signed [COORDSPC-1:0] beam_x,
    output logic signed [COORDSPC-1:0] beam_y,
    output logic        [  COLSPC-1:0] red,
    output logic        [  COLSPC-1:0] green,
    output logic        [  COLSPC-1:0] blue
);
  logic vde, beam_at_zero, h_blank, v_blank;  // unused
  video_timing_signals vts (.*);
  video_source vs (.*);
endmodule
