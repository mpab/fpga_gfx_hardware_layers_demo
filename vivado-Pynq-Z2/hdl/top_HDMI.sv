`timescale 1ns / 1ps

module top_hdmi (
    input  wire        sys_125M_clk,   // 125MHz
    input  wire        sys_rst_n,
    input  wire  [1:0] res_sel,
    input  wire  [1:0] demo_sel,
    output logic [2:0] hdmi_tx_d_p,
    output logic [2:0] hdmi_tx_d_n,
    output logic       hdmi_tx_clk_p,
    output logic       hdmi_tx_clk_n
);
  import globals_pkg::*;
  logic pixel_clk, tmds_clk, beam_active, v_sync, h_sync, frame_start, line_start;
  logic signed [globals_pkg::COORD_BITS-1:0] beam_x;
  logic signed [globals_pkg::COORD_BITS-1:0] beam_y;
  logic        [globals_pkg::COLOR_BITS-1:0] red;
  logic        [globals_pkg::COLOR_BITS-1:0] green;
  logic        [globals_pkg::COLOR_BITS-1:0] blue;

  hdmi_sig_gen sig_gen (.*);
  hdmi_encoder encoder (.*);
  logic vde, beam_at_zero, h_blank, v_blank;  // unused in this application
  video_timing_signals vts (
      .*,
      .pixel_rst_n(sys_rst_n)
  );
  video_source vs (
      .*,
      .pixel_rst_n(sys_rst_n)
  );

endmodule  // top_hdmi
