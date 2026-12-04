# Mister `mycore.v` pixel-clock / CE_PIXEL notes

## Correct signal roles

| Signal | Meaning | Correct use |
|---|---|---|
| `clk` / `clk_sys` | Mister framework video clock | Connect directly to `mycore.clk`; `CLK_VIDEO = clk_sys`; `pixel_clk = clk`. |
| `ce_pix` / `CE_PIXEL` | Video-valid / enabled signal | Connect to `video_timing_signals.vde`; do not toggle it per `clk`. |
| `beam_active` | Beam is inside the active drawing area | Connect to `video_source.beam_active`; it is exported as `VGA_DE` via `~(HBlank | VBlank)`. It is not `CE_PIXEL`. |
| `scandouble` | Display-mode flag | Connect to a scandoubler/mixer layer. It must not select the pixel clock. |

## Correct wiring in `mycore.v`

```verilog
logic pixel_clk;
assign pixel_clk = clk;

video_timing_signals vts (
    .pixel_clk(pixel_clk),
    .pixel_rst_n(~reset),
    .res_sel(res_sel),
    .vde(ce_pix),        // CE_PIXEL = valid/enabled video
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
    .beam_active(beam_active),
    .beam_x(beam_x),
    .beam_y(beam_y),
    .frame_start(frame_start),
    .line_start(line_start),
    .red(red),
    .green(green),
    .blue(blue)
);
```

## Rate calculation

The timing signals use `H_SIG_LEN = 800` and `V_SIG_LEN = 525`, so one frame is:

```text
800 * 525 = 420,000 pixel-clock ticks
```

Rates:

- `pixel_clk = clk` with Mister PLL at 20 MHz: `20 MHz / 420,000 ≈ 47.6 Hz`.
- Pynq-Z2 path: `25 MHz / 420,000 ≈ 59.5 Hz`.
- To reach 60 Hz, the Mister framework clock needs about `25.2 MHz`; the PLL output is configured at `20 MHz`.

With `pixel_clk = clk`, Mister remains slower than Pynq unless the PLL/framework clock is raised to ~25 MHz.

## `scandouble`

`scandouble` should be treated as a mode flag for the scandoubler or mixer layer. It should not change `pixel_clk` and should not be used as a substitute for `ce_pix`. If `mycore.v` does not itself implement scanline doubling, either leave the port unused or add a scandoubler wrapper around `video_source`; the framework's `forced_scandoubler` path handles the mode separately.
