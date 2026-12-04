`timescale 1ns / 1ps

/**
* adapter to application rtl
*/

module mycore (
    input clk,
    input reset,

    input pal,
    input scandouble,
    input [1:0] buttons,

    // ce_pix is CE_PIXEL, the video-valid/enabled signal.  It is supplied by
    // vts.vde below; it is not a toggled half-rate clock.
    output reg ce_pix,
    output     hvcnt_atzero,

    output reg HBlank,
    output reg HSync,
    output reg VBlank,
    output reg VSync,

    output [COLOR_BITS-1:0] red,
    output [COLOR_BITS-1:0] green,
    output [COLOR_BITS-1:0] blue
);
  import globals_pkg::*;

  logic beam_active, frame_start, line_start;
  logic [globals_pkg::COORD_BITS-1:0] beam_x;
  logic [globals_pkg::COORD_BITS-1:0] beam_y;
  logic [1:0] res_sel;
  logic [1:0] demo_sel;
  logic user_button;
  assign user_button = buttons[1];

  logic pixel_clk;
  // pixel_clk is the real video/pixel clock. It must be the framework clock,
  // not CE_PIXEL.  scandouble is a display-mode flag, not a clock selector.
  assign pixel_clk = clk;

  // localparam [1:0] RES_DEFAULT = RES_1280x720_60;
  // always_ff @(posedge clk or posedge reset) begin
  //   if (reset) res_sel <= RES_DEFAULT;
  // end

  // cycle thru patterns
  always_ff @(posedge user_button) begin
    demo_sel <= (demo_sel == 3) ? 0 : demo_sel + 1;
  end

  video_timing_signals vts (
      .pixel_clk(pixel_clk),
      .pixel_rst_n(~reset),
      .res_sel(res_sel),
      .vde(ce_pix),
      .h_sync(HSync),
      .v_sync(VSync),
      .h_blank(HBlank),
      .v_blank(VBlank),
      .beam_active(beam_active),
      .beam_x(beam_x),
      .beam_y(beam_y),
      .beam_at_zero(hvcnt_atzero),
      .frame_start(frame_start),
      .line_start(line_start)
  );

  video_source vs (
      .pixel_clk(pixel_clk),
      .pixel_rst_n(~reset),
      .res_sel(res_sel),
      .demo_sel(demo_sel),
      .h_sync(HSync),
      .v_sync(VSync),
      .beam_active(beam_active),
      .beam_x(beam_x),
      .beam_y(beam_y),
      .frame_start(frame_start),
      .line_start(line_start),
      .red(red),
      .green(green),
      .blue(blue)
  );

endmodule
