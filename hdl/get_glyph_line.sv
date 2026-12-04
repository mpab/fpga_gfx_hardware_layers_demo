// Project F Library - Get Glyph Line
// (C)2022 Will Green, open source hardware released under the MIT License
// Learn more at https://projectf.io

`default_nettype none
`timescale 1ns / 1ps

module get_glyph_line #(
    parameter logic [5:0] WIDTH = 6'd8,  // glyph width in pixels
    parameter logic signed [globals_pkg::COORD_BITS-1:0] HEIGHT = globals_pkg::COORD_BITS'(16),   // glyph height in pixels
    parameter integer COUNT = 256,  // number of characters in font
    parameter logic [7:0] OFFSET = 8'd0,  // glyph ROM offset
    parameter logic [2:0] FONT_KIND = 3'd0,  // font ROM selector
    parameter string FONT_FILE = "",  // file to load glyphs from
    parameter logic [0:0] LSB = 1'd0  // first font pixel in LSB
) (
    input  wire logic                      pixel_clk,  // clock
    input  wire logic                      rst,        // reset
    input  wire logic [               7:0] ucp,        // Unicode code point (0-255 only)
    input  wire logic [$clog2(HEIGHT)-1:0] line_id,    // glyph line to get
    output logic      [         WIDTH-1:0] glyph_line  // glyph pixel line
);

  // font glyph ROM - line of glyph pixels at each location
  localparam integer DEPTH = HEIGHT * COUNT;
  localparam integer ROM_ADDRW = $clog2(DEPTH);
  localparam integer IDXW = $clog2(WIDTH);
  logic [ROM_ADDRW-1:0] rom_addr;
  logic [WIDTH-1:0] rom_data;
  rom_sync #(
      .WIDTH(WIDTH),
      .DEPTH(16'(DEPTH)),
      .INIT_KIND(FONT_KIND),
      .INIT_F(FONT_FILE)
  ) glyph_rom (
      .pixel_clk,
      .addr(rom_addr),
      .data(rom_data)
  );

  logic [5:0] i;  // for bit reversal

  always_ff @(posedge pixel_clk) begin
    rom_addr <= ROM_ADDRW'((globals_pkg::COORD_BITS'(ucp) - globals_pkg::COORD_BITS'(OFFSET)) * HEIGHT + line_id);
    if (LSB) begin
      glyph_line <= rom_data;
    end else begin  // reverse if MSB is left-most pixel
      for (i = 6'd0; i < WIDTH; i = i + 6'd1)
      glyph_line[IDXW'(i)] <= rom_data[IDXW'((WIDTH-6'd1)-i)];
    end
    if (rst) rom_addr <= ROM_ADDRW'(0);
  end
endmodule
