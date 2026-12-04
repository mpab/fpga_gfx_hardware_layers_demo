`timescale 1ns / 1ps

// references:
// https://vanhunteradams.com/DE1/VGA_Driver/Driver.html
// https://adaptivesupport.amd.com/s/article/899769?language=en_US

module video_timing_signals (
    input  wire                                       pixel_clk,
    input  wire                                       pixel_rst_n,
    input  wire         [                        1:0] res_sel,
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
    output logic signed [globals_pkg::COORD_BITS-1:0] beam_y
);
  import globals_pkg::*;
  import video_timing_pkg::*;
  video_timing_pkg::video_timing_t cfg;
  assign cfg = get_video_timing(res_sel);

  // -ve co-ordinate wrap-around
  function automatic logic [COORD_BITS-1:0] h_draw_end();
    return cfg.h_res - 1;
  endfunction

  function automatic logic [COORD_BITS-1:0] h_draw_start();
    return 0 - (cfg.h_total - cfg.h_res);
  endfunction

  function automatic logic [COORD_BITS-1:0] v_draw_end();
    return cfg.v_res - 1;
  endfunction

  function automatic logic [COORD_BITS-1:0] v_draw_start();
    return 0 - (cfg.v_total - cfg.v_res);
  endfunction

  assign beam_at_zero = (beam_x == 0) && (beam_y == 0);
  assign frame_start = (beam_y == v_draw_start()) && (beam_x == h_draw_start());
  assign line_start = (beam_x == h_draw_start());

  assign beam_active = (beam_x >= 0 && beam_x < cfg.h_res) && (beam_y >= 0 && beam_y < cfg.v_res);

  assign h_blank = (beam_x >= 0 && beam_x < cfg.h_res) ? 0 : 1;
  assign v_blank = (beam_y >= 0 && beam_y < cfg.v_res) ? 0 : 1;

  /*
  | beam_x | h_sync | note                                  |
  |--------|--------|---------------------------------------|
  | 0      | 0      |                                       |
  | 1      | 0      |                                       |
  | ...    |        |                                       |
  | 655    | 0      | 0 to 655 is 656                       |
  | 656    | 1      | cfg.h_res + cfg.h_fp                 |
  | ...    |        |                                       |
  | 751    | 1      | 656 to 751 is 96 (cfg.h_sync)       |
  | 752    | 0      | cfg.h_res + cfg.h_fp + cfg.h_sync  |
  | ...    |        |                                       |
  normal      639   640   641   655   656   751   752   799   800
  wrap-around 639  -160  -159  -145  -144   -49   -48    -1     0
  */
  // non-wrap-around logic
  // assign h_sync = (beam_x >= cfg.h_res + cfg.h_fp) && (beam_x < cfg.h_res + cfg.h_fp + cfg.h_sync) ? cfg.h_pol : !cfg.h_pol;
  // wrap-around - offset beam_x by cfg.h_total to bring back in range
  assign h_sync =
    (cfg.h_total + beam_x >= cfg.h_res + cfg.h_fp) &&
    (cfg.h_total + beam_x < cfg.h_res + cfg.h_fp + cfg.h_sync) ?
    cfg.h_pol : !cfg.h_pol;

  /*
  | beam_y | v_sync | note                                  |
  |--------|--------|---------------------------------------|
  | 0      | 0      |                                       |
  | 1      | 0      |                                       |
  | ...    |        |                                       |
  | 489    | 0      | 0 to 489 is 490                       |
  | 490    | 1      | cfg.v_res + cfg.v_fp                 |
  | 491    | 1      | 490 to 491 is 2 (cfg.v_sync)        |
  | 492    | 0      | cfg.v_res + cfg.v_fp + cfg.v_sync  |
  | ...    |        |                                       |
  normal      479   480   489   490   491   492   524   525
  wrap-around 479   -45   -36   -35   -34   -33    -1     0
  */
  // non-wrap-around logic
  // assign v_sync = (beam_y >= cfg.v_res + cfg.v_fp) && (beam_y < cfg.v_res + cfg.v_fp + cfg.v_sync) ? cfg.v_pol : !cfg.v_pol;
  // wrap-around - offset beam_y by cfg.v_total to bring back in range
  assign v_sync =
    (cfg.v_total + beam_y >= cfg.v_res + cfg.v_fp) &&
    (cfg.v_total + beam_y < cfg.v_res + cfg.v_fp + cfg.v_sync) ?
    cfg.v_pol : !cfg.v_pol;

  logic signed [globals_pkg::COORD_BITS-1:0] l_beam_x, l_beam_y;  // latched beam position
  always_ff @(posedge pixel_clk) begin
    if (!pixel_rst_n) begin
      beam_x <= 0;
      beam_y <= 0;
    end else begin
      beam_x <= l_beam_x;
      beam_y <= l_beam_y;
    end
  end

  always_ff @(posedge pixel_clk) begin
    if (!pixel_rst_n) begin
      vde <= 0;
      l_beam_x <= 0;
      l_beam_y <= 0;
    end else begin
      vde <= 1;
      // implement -ve wrap-around
      if (l_beam_x == h_draw_end()) begin
        l_beam_x <= h_draw_start();
        l_beam_y <= (l_beam_y == v_draw_end()) ? v_draw_start() : l_beam_y + 1;
      end else begin
        l_beam_x <= l_beam_x + 1;
      end
    end
  end

endmodule  // video_timing_signals
