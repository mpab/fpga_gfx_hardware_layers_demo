// Project F: Ad Astra - Top Greetings (Arty Pmod VGA)
// (C)2022 Will Green, open source hardware released under the MIT License
// Learn more at https://projectf.io/posts/fpga-ad-astra/

`default_nettype none
`timescale 1ns / 1ps

module demo_text #(
    parameter logic signed [globals_pkg::COORD_BITS-1:0] TXT_X = globals_pkg::COORD_BITS'(64),
    parameter logic signed [globals_pkg::COORD_BITS-1:0] TXT_SCALX = globals_pkg::COORD_BITS'(8),
    parameter logic signed [globals_pkg::COORD_BITS-1:0] TXT_SCALY = globals_pkg::COORD_BITS'(8),
    parameter logic signed [globals_pkg::COORD_BITS-1:0] TXT_L1Y = globals_pkg::COORD_BITS'(150),
    parameter logic signed [globals_pkg::COORD_BITS-1:0] TXT_L2Y = globals_pkg::COORD_BITS'(TXT_L1Y + TXT_SCALY * FONT_HEIGHT),
    parameter logic [6:0] TXT_PAUSE = 7'd80  // change message every N frames
) (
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

  // greeting message ROM
  localparam integer GREET_MSGS = 32;  // 32 messages
  localparam logic [8:0] GREET_LENGTH = 9'd16;  // each containing 16 code points
  localparam logic [5:0] G_ROM_WIDTH = 6'd7;  // highest code point is U+005F
  localparam integer G_ROM_DEPTH = GREET_MSGS * GREET_LENGTH;
  localparam string GREET_FILE = "text_greet.mem";

  logic [$clog2(G_ROM_DEPTH)-1:0] greet_rom_addr;
  logic [G_ROM_WIDTH-1:0] greet_rom_data;  // code point

  rom_sync #(
      .WIDTH(G_ROM_WIDTH),
      .DEPTH(16'(G_ROM_DEPTH)),
      .INIT_KIND(3'd1),
      .INIT_F(GREET_FILE)
  ) greet_rom (
      .pixel_clk(pixel_clk),
      .addr(greet_rom_addr),
      .data(greet_rom_data)
  );

  // greeting selector
  logic [6:0] cnt_frm;  // frame counter (matches TXT_PAUSE width)
  logic [$clog2(GREET_MSGS)-1:0] greeting;  // greeting line chosen
  always_ff @(posedge pixel_clk) begin
    if (frame_start) begin
      cnt_frm <= cnt_frm + 7'd1;
      if (cnt_frm == TXT_PAUSE) begin
        greeting <= greeting + 5'd1;
        cnt_frm  <= 7'd0;
      end
    end
  end

  // font glyph ROM
  localparam logic [5:0] FONT_WIDTH = 6'd8;  // width in pixels (also ROM width)
  localparam logic [5:0] FONT_HEIGHT = 6'd8;  // height in pixels
  localparam integer NUM_GLYPHS = 64;  // number of glyphs (0x00 - 0x3F)
  localparam integer F_ROM_DEPTH = NUM_GLYPHS * FONT_HEIGHT;
  localparam integer CP_START = 'h20;  // first code point (0x5F - 0x20 = 0x3F)
  localparam string FONT_FILE = "font_unscii_8x8_latin_uc.mem";

  logic [$clog2(F_ROM_DEPTH)-1:0] font_rom_addr;
  logic [FONT_WIDTH-1:0] font_rom_data;  // line of glyph pixels

  rom_sync #(
      .WIDTH(FONT_WIDTH),
      .DEPTH(16'(F_ROM_DEPTH)),
      .INIT_KIND(3'd2),
      .INIT_F(FONT_FILE)
  ) font_rom (
      .pixel_clk(pixel_clk),
      .addr(font_rom_addr),
      .data(font_rom_data)
  );

  // sprites
  localparam integer SPR_CNT = 8;  // number of sprites
  localparam integer SPR_DMA = 0 - 2 * SPR_CNT;  // start sprite DMA in h-blanking

  // horizontal and vertical screen position of letters
  logic signed [globals_pkg::COORD_BITS-1:0] spr_x[SPR_CNT];
  logic signed [globals_pkg::COORD_BITS-1:0] spr_y[2];  // 2 lines of sprites
  initial begin
    spr_x[0] = TXT_X + (TXT_SCALX * FONT_WIDTH * 5'd0);
    spr_x[1] = TXT_X + (TXT_SCALX * FONT_WIDTH * 5'd1);
    spr_x[2] = TXT_X + (TXT_SCALX * FONT_WIDTH * 5'd2);
    spr_x[3] = TXT_X + (TXT_SCALX * FONT_WIDTH * 5'd3);
    spr_x[4] = TXT_X + (TXT_SCALX * FONT_WIDTH * 5'd4);
    spr_x[5] = TXT_X + (TXT_SCALX * FONT_WIDTH * 5'd5);
    spr_x[6] = TXT_X + (TXT_SCALX * FONT_WIDTH * 5'd6);
    spr_x[7] = TXT_X + (TXT_SCALX * FONT_WIDTH * 5'd7);

    spr_y[0] = TXT_L1Y;  //TXT_Y+(TXT_SCALY*FONT_HEIGHT*0);
    spr_y[1] = TXT_L2Y;  //TXT_Y+(TXT_SCALY*FONT_HEIGHT*1);
  end

  // signal to start sprite drawing for two rows of text
  logic spr_start;
  always_comb begin
    spr_start = (beam_y < TXT_L2Y) ? (line_start && beam_y == spr_y[0]) : (line_start && beam_y == spr_y[1]);
  end

  integer i1;
  // greeting ROM address
  logic [$clog2(G_ROM_DEPTH)-1:0] msg_start;
  always_comb begin
    greet_rom_addr = 9'd0;
    msg_start = greeting * GREET_LENGTH;  // calculate start of message
    for (i1 = 0; i1 < SPR_CNT; i1 = i1 + 1) begin
      /* verilator lint_off WIDTH */
      if (beam_x == SPR_DMA + i1)
        greet_rom_addr = (beam_y < TXT_L2Y) ? (msg_start + i1) : (msg_start + i1 + GREET_LENGTH / 2);
      /* verilator lint_on WIDTH */
    end
  end

  integer i2;
  // load code point from greeting ROM
  logic [G_ROM_WIDTH-1:0] spr_cp[SPR_CNT];
  always_ff @(posedge pixel_clk) begin
    for (i2 = 0; i2 < SPR_CNT; i2 = i2 + 1) begin
      /* verilator lint_off WIDTH */
      if (beam_x == SPR_DMA + i2 + 1) spr_cp[i2] <= greet_rom_data;  // wait 1
      /* verilator lint_on WIDTH */
    end
  end

  integer i3;
  // font ROM address
  logic [$clog2(F_ROM_DEPTH)-1:0] spr_glyph_addr[SPR_CNT];
  logic [$clog2(FONT_HEIGHT)-1:0] spr_glyph_line[SPR_CNT];
  logic [SPR_CNT-1:0] spr_fdma;  // font ROM DMA slots
  always_comb begin
    font_rom_addr = 9'd0;
    for (i3 = 0; i3 < SPR_CNT; i3 = i3 + 1) begin
      /* verilator lint_off WIDTH */
      spr_fdma[i3] = (beam_x == SPR_DMA + i3 + 2);  // wait 2
      spr_glyph_addr[i3] = (spr_cp[i3] - CP_START) * FONT_HEIGHT;
      if (spr_fdma[i3]) font_rom_addr = spr_glyph_addr[i3] + spr_glyph_line[i3];
      /* verilator lint_on WIDTH */
    end
  end

  // sprite instances
  logic [SPR_CNT-1:0] spr_pix;  // sprite pixels

  genvar m;  // for looping over sprite instances
  generate
    for (m = 0; m < SPR_CNT; m = m + 1) begin : gen_sprite
      sprite #(
          .WIDTH(FONT_WIDTH),
          .HEIGHT(FONT_HEIGHT),
          .SCALE_X(TXT_SCALX),
          .SCALE_Y(TXT_SCALY),
          .LSB(0),
          .ADDRW($clog2(FONT_HEIGHT))
      ) spr0 (
          .pixel_clk(pixel_clk),
          .rst(0),
          .start(spr_start),
          .dma_avail(spr_fdma[m]),
          .beam_x,
          .sprx(spr_x[m]),
          .data_in(font_rom_data),
          .pos(spr_glyph_line[m]),
          .pix(spr_pix[m]),
          /* verilator lint_off PINCONNECTEMPTY */
          .drawing(),
          .done()
          /* verilator lint_on PINCONNECTEMPTY */
      );
    end
  endgenerate

  // font colours
  localparam logic [globals_pkg::CHAN_x3_BITS-1:0] COLR_A = 12'h125;  // initial colour A
  localparam logic [globals_pkg::CHAN_x3_BITS-1:0] COLR_B = 12'h421;  // initial colour B
  localparam logic signed [globals_pkg::COORD_BITS-1:0] SLIN_1A = TXT_L1Y;  //'d150;  // 1st line of colour A
  localparam logic signed [globals_pkg::COORD_BITS-1:0] SLIN_1B = TXT_L1Y + (FONT_HEIGHT*TXT_SCALY - TXT_SCALY) / globals_pkg::COORD_BITS'(2); //'d178;  // 1st line of colour B
  localparam logic signed [globals_pkg::COORD_BITS-1:0] SLIN_2A = TXT_L2Y;  //'d250;  // 2nd line of colour A
  localparam logic signed [globals_pkg::COORD_BITS-1:0] SLIN_2B = TXT_L2Y + (FONT_HEIGHT*TXT_SCALY - TXT_SCALY) / globals_pkg::COORD_BITS'(2); //'d278;  // 2nd line of colour B

  // DONE: clamp to prevent colour underflow
  // TODO: clip to prevent colour overflow
  // TODO: scale gradient between lower and upper bounds
  localparam logic [15:0] LINE_CLR_REP = (TXT_SCALY >> globals_pkg::COORD_BITS'(2)) > globals_pkg::COORD_BITS'(0) ? (TXT_SCALY >> globals_pkg::COORD_BITS'(2)) : globals_pkg::COORD_BITS'(1);  // number of lines to repeat current color
  localparam logic [globals_pkg::CHAN_x3_BITS-1:0] GRADIENT = 12'h111;

  logic [globals_pkg::CHAN_x3_BITS-1:0] font_colr;  // 12 bit colour (4-bit per channel)
  logic [15:0] cnt_line;
  always_ff @(posedge pixel_clk) begin
    if (line_start) begin
      if (beam_y == SLIN_1A || beam_y == SLIN_2A) begin
        cnt_line  <= LINE_CLR_REP;
        font_colr <= COLR_A;
      end else if (beam_y == SLIN_1B || beam_y == SLIN_2B) begin
        cnt_line  <= LINE_CLR_REP;
        font_colr <= COLR_B;
      end else begin
        if (cnt_line > globals_pkg::COORD_BITS'(0)) begin
          cnt_line <= cnt_line - globals_pkg::COORD_BITS'(1);
        end else begin
          font_colr <= font_colr + GRADIENT;
          cnt_line  <= LINE_CLR_REP;
        end
      end

    end
  end

  // text sprite colour
  logic [globals_pkg::CHAN_x1_BITS-1:0] red_spr, green_spr, blue_spr;
  always_comb begin
    {red_spr, green_spr, blue_spr} = (spr_pix != 0) ? font_colr : globals_pkg::CHAN_x3_BITS'(0);
  end

  // output
  always_ff @(posedge pixel_clk) begin
    red   <= beam_active && (spr_pix != 0) ?
      globals_pkg::COLOR_BITS'({2{red_spr}}) :
      globals_pkg::COLOR_BITS'(0);
    green <= beam_active && (spr_pix != 0) ?
      globals_pkg::COLOR_BITS'({2{green_spr}}) :
      globals_pkg::COLOR_BITS'(0);
    blue  <= beam_active && (spr_pix != 0) ?
      globals_pkg::COLOR_BITS'({2{blue_spr}}) :
      globals_pkg::COLOR_BITS'(0);
  end
endmodule
