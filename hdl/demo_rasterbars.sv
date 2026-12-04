`timescale 1ns / 1ps

module demo_rasterbars (
    input wire pixel_clk,
    input wire beam_active,
    input wire v_sync,
    input wire h_sync,
    input wire frame_start,
    input wire line_start,
    input wire signed [globals_pkg::COORD_BITS-1:0] beam_x,
    input wire signed [globals_pkg::COORD_BITS-1:0] beam_y,
    output logic [globals_pkg::COLOR_BITS-1:0] red,
    output logic [globals_pkg::COLOR_BITS-1:0] green,
    output logic [globals_pkg::COLOR_BITS-1:0] blue
);
  import globals_pkg::*;

  logic [globals_pkg::CHAN_x3_BITS-1:0] bar_colr;
  /* verilator lint_off UNUSED */
  logic bar_up;  // current bar is moving up
  /* verilator lint_on UNUSED */
  render_rasterbars #(
      .VCENTER(220),  // 480 vertical pixels and bars are 40 pixels high
      .COLR_LINES(2),
      .SIN_FILE({"sine_table_64x8.mem"}),
      .SIN_SHIFT(1)
  ) rasters_instance (
      .pixel_clk(pixel_clk),
      .start(frame_start),
      .line(line_start),
      .beam_y,
      .bar_colr,
      .bar_up
  );

  // separate colour channels
  logic [globals_pkg::CHAN_x1_BITS-1:0] paint_r, paint_g, paint_b;
  always_comb {paint_r, paint_g, paint_b} = bar_colr;

  // SDL output (8 bits per colour channel)
  always_ff @(posedge pixel_clk) begin
    red <= globals_pkg::COLOR_BITS'({2{paint_r}});  // double signal width (assumes CHAN_x1_BITS=4)
    green <= globals_pkg::COLOR_BITS'({2{paint_g}});
    blue <= globals_pkg::COLOR_BITS'({2{paint_b}});
  end
endmodule
