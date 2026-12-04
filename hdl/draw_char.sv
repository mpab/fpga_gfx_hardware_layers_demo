// Project F Library - Draw 8-bit Char
// (C)2022 Will Green, open source hardware released under the MIT License
// Learn more at https://projectf.io

`default_nettype none
`timescale 1ns / 1ps

module draw_char #(
    parameter logic [5:0] WIDTH = 6'd8,  // glyph width in pixels (8 or 16)
    parameter logic signed [globals_pkg::COORD_BITS-1:0] HEIGHT = globals_pkg::COORD_BITS'(16),   // glyph height in pixels (8 or 16)
    parameter integer COUNT = 256,  // number of characters in font
    parameter logic [7:0] OFFSET = 8'd0,  // glyph ROM offset
    parameter logic [2:0] FONT_KIND = 3'd0,  // font ROM selector
    parameter string FONT_FILE = "",  // file to load glyphs from
    parameter logic [0:0] LSB = 1'd0  // first font pixel in LSB
) (
    input wire logic pixel_clk,  // clock
    input wire logic rst,  // reset
    input wire logic oe,  // output enable
    input wire logic start,  // start control
    input wire logic [7:0] ucp,  // Unicode code point (0-255 only)
    input wire logic signed [globals_pkg::COORD_BITS-1:0] cx,
    cy,  // character position
    output logic signed [globals_pkg::COORD_BITS-1:0] x,
    y,  // drawing position
    output logic pix,  // draw pixel at this position?
    output logic drawing,  // actively drawing
    output logic busy,  // drawing request in progress
    output logic done  // drawing is complete (high for one tick)
);

  // glyph line reader
  localparam logic [1:0] GLYPH_READ_LAT = 2'd3;  // cycles to read a glyph line
  localparam integer LINEIDW = $clog2(HEIGHT);
  localparam integer GXW = $clog2(WIDTH);
  logic [LINEIDW-1:0] line_id;  // glyph line to get
  logic [  WIDTH-1:0] glyph_line;  // glyph pixel line

  get_glyph_line #(
      .WIDTH(WIDTH),
      .HEIGHT(HEIGHT),
      .COUNT(COUNT),
      .OFFSET(OFFSET),
      .FONT_KIND(FONT_KIND),
      .FONT_FILE(FONT_FILE),
      .LSB(LSB)
  ) get_glyph_line_inst (
      .pixel_clk,
      .rst,
      .ucp(ucp0),
      .line_id,
      .glyph_line
  );

  logic [7:0] ucp0;  // register Unicode code point
  logic signed [globals_pkg::COORD_BITS-1:0] cx0, cy0;  // register character position
  logic [GXW-1:0] gx;  // position on glyph pixel line
  logic [$clog2(GLYPH_READ_LAT)-1:0] cnt_lat;  // latency counter

  // status signals
  logic last_pixel, last_line;

  typedef enum {
    IDLE,        // awaiting start signal
    START,       // prepare for drawing
    GLYPH_WAIT,  // wait for glyph read (1 cycle)
    DRAW,        // draw line of glyph pixels
    NEXT_LINE,   // prepare for next line
    DONE         // set done signal
  } state_t;
  state_t state, state_next;

  always_ff @(posedge pixel_clk) begin
    state <= state_next;  // advance to next state
    done <= 1'd0;
    cnt_lat <= cnt_lat + 2'd1;

    case (state)
      START: begin
        busy <= 1'd1;
        done <= 1'd0;
        ucp0 <= ucp;
        cx0 <= cx;
        cy0 <= cy;
        x <= cx;
        y <= cy;
        gx <= GXW'(0);
        line_id <= LINEIDW'(0);
        cnt_lat <= 2'd0;
      end
      DRAW: begin
        if (oe) begin
          gx <= gx + GXW'(1);
          if (!last_pixel) begin
            x <= x + globals_pkg::COORD_BITS'(1);
          end else begin
            line_id <= line_id + LINEIDW'(1);
          end
        end
      end
      NEXT_LINE: begin
        gx <= GXW'(0);
        x <= cx0;
        y <= y + globals_pkg::COORD_BITS'(1);
        cnt_lat <= 2'd0;
      end
      DONE: begin
        busy <= 1'd0;
        done <= 1'd1;
      end
      default: ;
    endcase

    if (rst) begin
      state <= IDLE;
      busy <= 1'd0;
      done <= 1'd0;
      ucp0 <= 8'd0;
      cx0 <= globals_pkg::COORD_BITS'(0);
      cy0 <= globals_pkg::COORD_BITS'(0);
      x <= globals_pkg::COORD_BITS'(0);
      y <= globals_pkg::COORD_BITS'(0);
      gx <= GXW'(0);
      line_id <= LINEIDW'(0);
      cnt_lat <= 2'd0;
    end
  end

  // output current pixel colour when drawing
  always_comb begin
    pix = drawing ? 1'(glyph_line[gx]) : 1'd0;
  end

  // generate status signals
  always_comb begin
    last_pixel = (gx == GXW'(WIDTH - 6'd1));
    last_line = (y == cy0 + HEIGHT - globals_pkg::COORD_BITS'(1));
    drawing = (state == DRAW && oe);
  end

  // determine next state
  always_comb begin
    case (state)
      IDLE:       state_next = start ? START : IDLE;
      START:      state_next = GLYPH_WAIT;
      GLYPH_WAIT: state_next = (cnt_lat == GLYPH_READ_LAT - 2'd1) ? DRAW : GLYPH_WAIT;
      DRAW:       state_next = !last_pixel ? DRAW : (!last_line ? NEXT_LINE : DONE);
      NEXT_LINE:  state_next = GLYPH_WAIT;
      DONE:       state_next = IDLE;
      default:    state_next = IDLE;
    endcase
  end
endmodule
