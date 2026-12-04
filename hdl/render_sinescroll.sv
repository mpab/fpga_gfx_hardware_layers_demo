// Project F: Sine Scroller Render
// (C)2022 Will Green & Ben Blundell, open source hardware released under the MIT License
// From "All You Need" by Chapterhouse released at Revision 2022 (with minor emendations)
// Learn more at https://projectf.io/posts/sinescroll/

`default_nettype none
`timescale 1ns / 1ps

module render_sinescroll #(
    parameter string GREET_FILE = "",  // greet text ROM .mem file
    parameter string FONT_FILE = "",  // font glyph ROM .mem file
    parameter string SIN_FILE = "",  // sine table ROM .mem file
    parameter logic [3:0] SIN_SHIFT = 4'd3,  // right-shift sine values
    parameter logic signed [globals_pkg::COORD_BITS-1:0] FB_WIDTH = globals_pkg::COORD_BITS'(320),  // framebuffer width in pixels
    parameter logic signed [globals_pkg::COORD_BITS-1:0] FB_HEIGHT = globals_pkg::COORD_BITS'(180)  // framebuffer height in pixels
) (
    input  wire logic                                 pixel_clk,  // clock
    input  wire logic                                 rst,        // reset
    input  wire logic                                 oe,         // output enable
    input  wire logic                                 start,      // start control
    output logic signed [globals_pkg::COORD_BITS-1:0] x,
    y,  // drawing position
    output logic                                      pix,        // draw pixel at this position?
    output logic                                      drawing,    // drawing in progress
    output logic                                      done        // drawing is complete
);

  // sine table
  localparam logic [15:0] SIN_DEPTH = 16'd64;  // entries in sine ROM 0°-90°
  localparam logic [5:0] SIN_WIDTH = 6'd8;  // width of sine ROM data
  localparam integer SIN_ADDRW = $clog2(4'd4 * SIN_DEPTH);  // full table -180° to +180°

  logic [SIN_ADDRW-1:0] sin_id, sin_offs;
  logic signed [globals_pkg::COORD_BITS-1:0] sin_data;  // sign extend data to match coords
  sine_table #(
      .ROM_DEPTH(SIN_DEPTH),
      .ROM_WIDTH(SIN_WIDTH),
      .INIT_SINE(1'd1),
      .ROM_FILE (SIN_FILE)
  ) sine_table_inst (
      .id  (sin_id + sin_offs),
      .data(sin_data)
  );

  // greeting message ROM
  localparam integer GREET_MSGS = 1;  // 1 message
  localparam logic [7:0] GREET_LEN = 8'd71;  // number of code points
  localparam logic [5:0] G_ROM_WIDTH = 6'd8;  // highest code point is U+00FF
  localparam integer G_ROM_DEPTH = GREET_MSGS * GREET_LEN;
  localparam logic signed [globals_pkg::COORD_BITS-1:0] GREET_SPD = globals_pkg::COORD_BITS'(3);  // speed in pixels/frame

  localparam integer GREET_ADDRW = $clog2(G_ROM_DEPTH);
  logic [GREET_ADDRW-1:0] greet_rom_addr;
  logic [G_ROM_WIDTH-1:0] greet_rom_data;  // code point

  rom_sync #(
      .WIDTH(G_ROM_WIDTH),
      .DEPTH(16'(G_ROM_DEPTH)),
      .INIT_KIND(3'd3),
      .INIT_F(GREET_FILE)
  ) greet_rom (
      .pixel_clk,
      .addr(greet_rom_addr),
      .data(greet_rom_data)
  );

  // Outline 32x32 font
  localparam logic signed [globals_pkg::COORD_BITS-1:0] GLYPH_WIDTH = globals_pkg::COORD_BITS'(32);
  localparam logic signed [globals_pkg::COORD_BITS-1:0] GLYPH_SPACE = globals_pkg::COORD_BITS'(2);  // horizontal spacing
  localparam logic signed [globals_pkg::COORD_BITS-1:0] GLYPH_HEIGHT = globals_pkg::COORD_BITS'(32);
  localparam integer GLYPH_COUNT = 64;
  localparam integer GLYPH_OFFSET = 32;  // starts at U+0020
  localparam logic [0:0] FONT_LSB = 1'd0;

  // draw chars in framebuffer
  localparam logic [7:0] CHAR_NUM = GREET_LEN;  // length of message in characters
  logic [$clog2(CHAR_NUM):0] cnt_char;  // message char counter
  logic signed [globals_pkg::COORD_BITS-1:0] cx, cy;  // chars coords
  logic signed [globals_pkg::COORD_BITS-1:0] cx_offs;  // horizontal offset for scrolling
  logic [7:0] ucp;  // Unicode code point (0-255 only)
  logic draw_start, draw_done;  // drawing signals

  // draw state machine
  typedef enum {
    IDLE,
    INIT,
    MEM_WAIT,
    LOAD_CHAR,
    CLIP,
    DRAW,
    DONE
  } state_t;
  state_t state;
  always_ff @(posedge pixel_clk) begin
    draw_start <= 1'd0;
    case (state)
      INIT: begin  // register coordinates and colour
        state <= MEM_WAIT;
        greet_rom_addr <= GREET_ADDRW'(cnt_char);  // max address is CHAR_NUM-1
        sin_id <= cnt_char * 8'd16;
      end
      MEM_WAIT: begin
        state <= LOAD_CHAR;
      end
      LOAD_CHAR: begin
        ucp <= greet_rom_data;
        cx <= cx_offs + cnt_char * (GLYPH_WIDTH + GLYPH_SPACE);
        cy <= FB_HEIGHT / globals_pkg::COORD_BITS'(2) - GLYPH_HEIGHT / globals_pkg::COORD_BITS'(2) + (sin_data >>> SIN_SHIFT);  // centre
        state <= CLIP;
      end
      CLIP: begin  // only render glyphs in the framebuffer area
        if (cx > -(GLYPH_WIDTH + GLYPH_SPACE) && cx < FB_WIDTH) begin
          state <= DRAW;
          draw_start <= 1'd1;
          // $display("  DRAW: cnt_char: %d, x=%d, y=%d", cnt_char, cx, cy);
        end else begin
          if (cnt_char == CHAR_NUM - 8'd1) begin
            state <= DONE;
          end else begin
            state <= INIT;
            cnt_char <= cnt_char + 8'd1;
          end
        end
      end
      DRAW: begin
        if (draw_done) begin
          if (cnt_char == CHAR_NUM - 8'd1) begin
            state <= DONE;
          end else begin
            state <= INIT;
            cnt_char <= cnt_char + 8'd1;
          end
        end
      end
      DONE: state <= IDLE;
      default:
      if (start) begin  // IDLE
        state <= INIT;
        cnt_char <= 8'd0;
        sin_offs <= sin_offs + 8'd1;
        // if final char has been drawn off the screen, restart loop
        cx_offs <= (cx < -GLYPH_WIDTH) ? FB_WIDTH : cx_offs - GREET_SPD;
        // $display("START: cx_offs: %d", cx_offs);
      end
    endcase
    if (rst) begin
      state <= INIT;
      cnt_char <= 8'd0;
      sin_offs <= 8'd0;
      cx_offs <= FB_WIDTH;
    end
  end

  draw_char #(
      .WIDTH(6'(GLYPH_WIDTH)),
      .HEIGHT(GLYPH_HEIGHT),
      .COUNT(GLYPH_COUNT),
      .OFFSET(GLYPH_OFFSET),
      .FONT_KIND(3'd4),
      .FONT_FILE(FONT_FILE),
      .LSB(FONT_LSB)
  ) draw_char_inst (
      .pixel_clk,
      .rst,
      .oe,
      .start(draw_start),
      .ucp,
      .cx,
      .cy,
      .x,
      .y,
      .pix,
      .drawing,
      /* verilator lint_off PINCONNECTEMPTY */
      .busy (),
      /* verilator lint_on PINCONNECTEMPTY */
      .done (draw_done)
  );

  // done for this module
  always_comb done = (state == DONE);
endmodule
