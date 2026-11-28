`timescale 1ns / 1ps

/**
* adapter to application rtl
*/

module mycore #(
    parameter int COORDSPC = 16,
    parameter int COLSPC   = 10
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

  logic video_enable, frame_start, line_start, signals_valid;
  logic [COORDSPC-1:0] beam_x;
  logic [COORDSPC-1:0] beam_y;

  logic pixel_clk;
  // A real pixel clock signal: full sys-clock rate for forced scandoubler,
  // half rate otherwise. ce_pix remains the CE_PIXEL enable signal.
  assign pixel_clk = scandouble ? clk : ce_pix;

  // Advance the pixel clock even while reset is held.  The reset-release logic
  // in reference-top.sv depends on the zero beam signal from vts, which can
  // only be produced if pixel_clk is ticking during reset.
  always_ff @(posedge clk) begin
    if (scandouble) ce_pix <= 1;
    else ce_pix <= ~ce_pix;
  end

  video_timing_signals vts (
      .clk(pixel_clk),
      .reset(reset),
      .signals_valid(signals_valid),
      .video_enable(video_enable),
      .beam_at_zero(hvcnt_atzero),
      .h_sync(HSync),
      .v_sync(VSync),
      .h_blank(HBlank),
      .v_blank(VBlank),
      .frame_start(frame_start),
      .line_start(line_start),
      .beam_x(beam_x),
      .beam_y(beam_y)
  );

  video_source vs (
      .clk(pixel_clk),
      .video_enable(video_enable),
      .h_sync(HSync),
      .v_sync(VSync),
      .frame_start(frame_start),
      .line_start(line_start),
      .beam_x(beam_x),
      .beam_y(beam_y),
      .red(red),
      .green(green),
      .blue(blue)
  );

endmodule
