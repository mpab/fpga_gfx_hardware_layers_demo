#include "_sdl.h"
#include <verilated.h>
#include "Vsim.h"

double sc_time_stamp();

namespace sim {

extern vluint64_t main_time; // Current simulation time

inline void cycle(Vsim &hw) {
  hw.pixel_clk = 0;
  hw.eval();
  hw.pixel_clk = 1;
  hw.eval();
}

inline void reset(Vsim &hw) {
  hw.pixel_rst_n = 0;
  cycle(hw);
  hw.pixel_rst_n = 1;
}

static inline int _main(int argc, char *argv[]) {
  Verilated::commandArgs(argc, argv);

  auto hw = Vsim();
  reset(hw);

  SDL_Log("hw.h_res=%d, hw.v_res=%d\n", hw.h_res, hw.v_res);
  SDL_Log("hw.h_total=%d, hw.v_total=%d\n", hw.h_total, hw.v_total);
  auto sdl = _sdl::SDL(hw.h_res, hw.v_res);
  bool full_screen = false;

  const Uint8 *keyb_state = (Uint8 *)SDL_GetKeyboardState(NULL);

  if (!keyb_state) {
    return sdl.exit("SDL_GetKeyboardState failed", _sdl::APP_FAILURE);
  }

  SDL_Log("Simulation running. 'S' toggle full screen/window. 'Q' or ESC to "
          "exit.\n\n");

  uint64_t frame_count = 0;
  uint64_t start_ticks = SDL_GetPerformanceCounter();

  int PREV_SDL_SCANCODE_S = 0;

  while (true) {
    ++main_time;
    // cycle the clock
    cycle(hw);

    if (hw.beam_active) {
      auto *p = &sdl.screenbuffer[hw.beam_y * hw.h_res + hw.beam_x];
      p->a = 0xFF; // transparency
      p->b = hw.blue;
      p->g = hw.green;
      p->r = hw.red;
    }

    // update texture outside draw window
    // if (sim.v_sync)
    // the above should work, but SDL gets stuck here, so check coords instead
    if (hw.frame_start) {
      // check for quit event
      SDL_Event e;
      if (SDL_PollEvent(&e) && e.type == _sdl::EVENT_QUIT)
        break;
      if (keyb_state[SDL_SCANCODE_Q] || keyb_state[SDL_SCANCODE_ESCAPE])
        break; // quit if user presses 'Q' or 'escape'
      if (keyb_state[SDL_SCANCODE_S] && !PREV_SDL_SCANCODE_S) {
        full_screen = !full_screen;
        SDL_SetWindowFullscreen(sdl._window, full_screen);
      }
      PREV_SDL_SCANCODE_S = keyb_state[SDL_SCANCODE_S];

      sdl.render();
      frame_count++;
    }
  }
  uint64_t end_ticks = SDL_GetPerformanceCounter();
  double duration =
      ((double)(end_ticks - start_ticks)) / SDL_GetPerformanceFrequency();
  double fps = (double)frame_count / duration;
  SDL_Log("Frames per second: %.1f\n", fps);

  return 0;
}

}
