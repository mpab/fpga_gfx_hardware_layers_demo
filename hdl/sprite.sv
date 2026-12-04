// Project F: Ad Astra - Sprite for Fonts
// (C)2022 Will Green, open source hardware released under the MIT License
// Learn more at https://projectf.io/posts/fpga-ad-astra/

`default_nettype none
`timescale 1ns / 1ps

module sprite #(
    parameter logic [5:0] WIDTH = 6'd8,  // graphic width in pixels
    parameter logic [5:0] HEIGHT = 6'd8,  // graphic height in pixels
    parameter logic signed [globals_pkg::COORD_BITS-1:0] SCALE_X = globals_pkg::COORD_BITS'(1),  // sprite width scale-factor
    parameter logic signed [globals_pkg::COORD_BITS-1:0] SCALE_Y = globals_pkg::COORD_BITS'(1),  // sprite height scale-factor
    parameter logic [0:0] LSB = 1'd1,  // first pixel in LSB
    parameter integer ADDRW = 9  // width of graphic memory address bus
) (
    input wire logic pixel_clk,  // clock
    input wire logic rst,  // reset
    input wire logic start,  // start control
    input wire logic dma_avail,  // memory access control
    input wire logic signed [globals_pkg::COORD_BITS-1:0] beam_x,  // horizontal screen position
    input wire logic signed [globals_pkg::COORD_BITS-1:0] sprx,  // horizontal sprite position
    input wire logic [WIDTH-1:0] data_in,  // data from external memory
    output logic [ADDRW-1:0] pos,  // sprite line position
    output logic pix,  // pixel colour to draw (0 or 1)
    output logic drawing,  // sprite is drawing
    output logic done  // sprite drawing is complete
);

  logic [WIDTH-1:0] spr_line;  // local copy of sprite line

  // position within sprite
  logic [5:0] ox;
  logic [5:0] oy;

  // scale counters
  logic [15:0] cnt_x;
  logic [15:0] cnt_y;

  typedef enum {
    IDLE,       // awaiting start signal
    START,      // prepare for new sprite drawing
    AWAIT_DMA,  // await access to memory
    READ_MEM,   // read line of sprite from memory
    AWAIT_POS,  // await horizontal position
    DRAW,       // draw pixel
    NEXT_LINE,  // prepare for next sprite line
    DONE        // set done signal
  } state_t;
  state_t state, state_next;

  localparam integer IDXW = $clog2(WIDTH);
  logic [5:0] i;  // for bit reversal in READ_MEM

  always_ff @(posedge pixel_clk) begin
    state <= state_next;  // advance to next state

    case (state)
      START: begin
        done <= 1'd0;
        oy <= 6'd0;
        cnt_y <= globals_pkg::COORD_BITS'(0);
        pos <= ADDRW'(0);
      end
      READ_MEM: begin
        if (LSB) begin
          spr_line <= data_in;  // assume read takes one clock cycle
        end else begin  // reverse if MSB is left-most pixel
          for (i = 6'd0; i < WIDTH; i = i + 6'd1)
          spr_line[IDXW'(i)] <= data_in[IDXW'((WIDTH-6'd1)-i)];
        end
      end
      AWAIT_POS: begin
        ox <= 6'd0;
        cnt_x <= globals_pkg::COORD_BITS'(0);
      end
      DRAW: begin
        if (SCALE_X <= globals_pkg::COORD_BITS'(1) || cnt_x == SCALE_X - globals_pkg::COORD_BITS'(1)) begin
          ox <= ox + 6'd1;
          cnt_x <= globals_pkg::COORD_BITS'(0);
        end else begin
          cnt_x <= cnt_x + globals_pkg::COORD_BITS'(1);
        end
      end
      NEXT_LINE: begin
        if (SCALE_Y <= globals_pkg::COORD_BITS'(1) || cnt_y == SCALE_Y - globals_pkg::COORD_BITS'(1)) begin
          oy <= oy + 6'd1;
          cnt_y <= globals_pkg::COORD_BITS'(0);
          pos <= pos + ADDRW'(1);
        end else begin
          cnt_y <= cnt_y + globals_pkg::COORD_BITS'(1);
        end
      end
      DONE: done <= 1;
      default: ;
    endcase

    if (rst) begin
      state <= IDLE;
      ox <= 6'd0;
      oy <= 6'd0;
      cnt_x <= globals_pkg::COORD_BITS'(0);
      cnt_y <= globals_pkg::COORD_BITS'(0);
      spr_line <= 8'd0;
      pos <= ADDRW'(0);
      done <= 1'd0;
    end
  end

  // output current pixel colour when drawing
  always_comb begin
    pix = (state == DRAW) ? 1'(spr_line[IDXW'(ox)]) : 1'd0;
  end

  // create status signals
  logic last_pixel, load_line, last_line;
  always_comb begin
    last_pixel = (ox == WIDTH - 6'd1 && cnt_x == SCALE_X - globals_pkg::COORD_BITS'(1));
    load_line = (cnt_y == SCALE_Y - globals_pkg::COORD_BITS'(1));
    last_line = (oy == HEIGHT - 6'd1 && cnt_y == SCALE_Y - globals_pkg::COORD_BITS'(1));
    drawing = (state == DRAW);
  end

  // determine next state
  always_comb begin
    case (state)
      IDLE:      state_next = start ? START : IDLE;
      START:     state_next = AWAIT_DMA;
      AWAIT_DMA: state_next = dma_avail ? READ_MEM : AWAIT_DMA;
      READ_MEM:  state_next = AWAIT_POS;
      AWAIT_POS: state_next = (beam_x == sprx - globals_pkg::COORD_BITS'(2)) ? DRAW : AWAIT_POS;
      DRAW:      state_next = !last_pixel ? DRAW : (!last_line ? NEXT_LINE : DONE);
      NEXT_LINE: state_next = load_line ? AWAIT_DMA : AWAIT_POS;
      DONE:      state_next = IDLE;
      default:   state_next = IDLE;
    endcase
  end
endmodule
