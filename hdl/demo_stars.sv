`timescale 1ns / 1ps

module demo_stars #(
    parameter COORDSPC = 16,  // coordinate space (bits)
    parameter COLSPC   = 10   // color space (bits)
) (
    input wire pixel_clk,
    input wire beam_active,
    input wire v_sync,
    input wire h_sync,
    input wire frame_start,
    input wire line_start,
    input wire signed [COORDSPC-1:0] beam_x,
    input wire signed [COORDSPC-1:0] beam_y,
    output logic [COLSPC-1:0] red,
    output logic [COLSPC-1:0] green,
    output logic [COLSPC-1:0] blue
);
  // starfields
  logic sf1_on, sf2_on, sf3_on;
  /* verilator lint_off UNUSED */
  logic [7:0] sf1_star, sf2_star, sf3_star;
  /* verilator lint_on UNUSED */

  starfield #(
      .INC (-1),
      .SEED(21'h9A9A9)
  ) sf1 (
      .pixel_clk(pixel_clk),
      .en(1'b1),
      .rst(0),
      .sf_on(sf1_on),
      .sf_star(sf1_star)
  );

  starfield #(
      .INC (-2),
      .SEED(21'hA9A9A)
  ) sf2 (
      .pixel_clk(pixel_clk),
      .en(1'b1),
      .rst(0),
      .sf_on(sf2_on),
      .sf_star(sf2_star)
  );

  starfield #(
      .INC (-4),
      .MASK(21'h7FF)
  ) sf3 (
      .pixel_clk(pixel_clk),
      .en(1'b1),
      .rst(0),
      .sf_on(sf3_on),
      .sf_star(sf3_star)
  );

  // star brightness
  logic [3:0] starlight;
  always_comb begin
    starlight = (sf1_on) ? sf1_star[7:4] :
                    (sf2_on) ? sf2_star[7:4] :
                    (sf3_on) ? sf3_star[7:4] : 4'h0;
  end

  // VGA output
  always_ff @(posedge pixel_clk) begin
    red   <= beam_active ? COLSPC'({2{starlight}}) : COLSPC'(0);
    green <= beam_active ? COLSPC'({2{starlight}}) : COLSPC'(0);
    blue  <= beam_active ? COLSPC'({2{starlight}}) : COLSPC'(0);
  end
endmodule
