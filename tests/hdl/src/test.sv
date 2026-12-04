`timescale 1ns / 1ps

module test (
    input  logic                                      pixel_clk,
    input  logic                                      pixel_rst_n,
    input  logic        [                        1:0] res_sel,
    input  logic        [                        1:0] demo_sel,
    output logic                                      vde,
    output logic                                      beam_active,
    output logic                                      beam_at_zero,
    output logic                                      h_sync,
    output logic                                      v_sync,
    output logic                                      h_blank,
    output logic                                      v_blank,
    output logic                                      frame_start,
    output logic                                      line_start,
    output logic signed [globals_pkg::COORD_BITS-1:0] beam_x,
    output logic signed [globals_pkg::COORD_BITS-1:0] beam_y,
    output logic        [globals_pkg::COLOR_BITS-1:0] red,
    output logic        [globals_pkg::COLOR_BITS-1:0] green,
    output logic        [globals_pkg::COLOR_BITS-1:0] blue
);
  import globals_pkg::*;
  video_timing_signals vts (.*);
  video_source vs (.*);
endmodule
