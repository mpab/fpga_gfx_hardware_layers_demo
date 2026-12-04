// Project F: Ad Astra - Starfield
// (C)2022 Will Green, open source hardware released under the MIT License
// Learn more at https://projectf.io/posts/fpga-ad-astra/

`default_nettype none
`timescale 1ns / 1ps

module starfield #(
    parameter integer H = 800,
    parameter integer V = 525,
    parameter integer INC = -1,
    parameter logic [20:0] SEED = 21'h1FFFFF,
    parameter logic [20:0] MASK = 21'hFFF
) (
    input  wire logic       pixel_clk,  // clock
    input  wire logic       en,         // enable
    input  wire logic       rst,        // reset
    output logic            sf_on,      // star on
    output logic      [7:0] sf_star     // star brightness
);

  localparam integer RST_CNT = H * V + INC - 1;  // counter starts at zero, so sub 1
  logic [20:0] sf_reg, sf_cnt;

  always_ff @(posedge pixel_clk) begin
    if (en) begin
      sf_cnt <= sf_cnt + 1;
      /* verilator lint_off WIDTH */
      if (sf_cnt == RST_CNT) sf_cnt <= 0;
      /* verilator lint_on WIDTH */
    end
    if (rst) sf_cnt <= 0;
  end

  // select some bits to form stars
  always_comb begin
    sf_on   = &{sf_reg | MASK};
    sf_star = sf_reg[7:0];
  end

  galois_lfsr #(
      .LEN (21'd21),
      .TAPS(21'b101000000000000000000)
  ) lsfr_sf (
      .pixel_clk,
      .rst (sf_cnt == 21'b0),
      .en,
      .seed(SEED),
      .sreg(sf_reg)
  );
endmodule
