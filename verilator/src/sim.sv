`timescale 1ns / 1ps

module sim (
    input  logic                  pixel_clk,
    input  logic                  pixel_rst_n,
    input  logic [           1:0] demo_sel,
    output logic                  beam_active,
    output logic                  v_sync,
    output logic                  h_sync,
    output logic                  frame_start,
    output logic                  line_start,
    output logic [COORD_BITS-1:0] beam_x,
    output logic [COORD_BITS-1:0] beam_y,
    output logic [COLOR_BITS-1:0] red,
    output logic [COLOR_BITS-1:0] green,
    output logic [COLOR_BITS-1:0] blue,

    // customizations
    output logic [COORD_BITS-1:0] h_res,
    output logic [COORD_BITS-1:0] v_res,
    output logic [COORD_BITS-1:0] h_total,
    output logic [COORD_BITS-1:0] v_total
);
  import globals_pkg::*;
  import video_timing_pkg::*;

  logic [1:0] res_sel;
  video_timing_pkg::video_timing_t cfg;
  assign cfg = get_video_timing(res_sel);
  assign h_res = cfg.h_res;
  assign v_res = cfg.v_res;
  assign h_total = cfg.h_total;
  assign v_total = cfg.v_total;

  logic vde, beam_at_zero, h_blank, v_blank;  // unused
  video_timing_signals vts (.*);
  video_source vs (.*);
endmodule
