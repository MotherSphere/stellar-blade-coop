// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The closet's native reads as glue/tick.cpp's exports hand them to Lua, free of Windows: the keyboard keys and mouse
// buttons held now (coop_keys), the keys that walk the menu's rows (coop_nav) and their presses (coop_navpress), the
// mouse wheel's notches (coop_wheel) with the game window's subclass that gets the presses and the notches (WheelHook)
// and the pad's X, L3, R3, Back, right stick and triggers (coop_padbits, coop_levels). UE4SS's binds see a key's press
// only: the closet camera reads its held keys here (right mouse drag orbits, middle mouse drag pans, I, J, K, L, U and
// O held orbit and zoom, Shift + I, J, K, L pans, a left mouse drag on SB's top Equipment screen pans). It reads the
// mouse wheel here too, which GetAsyncKeyState cannot see. tests/native/closet/keys_test.cpp checks this file on the
// build machine.
#pragma once

#include <array>
#include <atomic>
#include <cmath>
#include <cstddef>
#include <cstdint>

#include "ui/pad.h"

namespace coop::closet {

// Win32 virtual-key codes in bit order (bit 0 first): VK_RBUTTON 0x02, VK_MBUTTON 0x04, VK_SHIFT 0x10, then the
// letters, whose codes are their upper-case ASCII, then VK_LBUTTON 0x01 (bit 9, last: the older bits keep their
// values). glue/tick.cpp checks the mouse buttons and Shift against windows.h.
inline constexpr std::array<int, 10> kHeldKeys = {0x02, 0x04, 0x10, 'I', 'J', 'K', 'L', 'U', 'O', 0x01};

// 1 + one bit for each key of kHeldKeys that held(code) says is held (1024 at most); 1 alone when no window of SB's is
// in front.
template <class Held> int held_keys(bool front, Held &&held) {
  if (!front)
    return 1;
  int bits = 0;
  for (size_t i = 0; i < kHeldKeys.size(); ++i)
    if (held(kHeldKeys[i]))
      bits |= 1 << i;
  return 1 + bits;
}

// The keys that walk a menu's rows, held now, as coop_nav hands them to Lua: 1 + 1 when an up key is held (VK_UP 0x26,
// W, Z: main/keys.lua binds all three to up) + 2 when a down key is held (VK_DOWN 0x28, S) + 4 when a left key is held
// (VK_LEFT 0x25, A, Q) + 8 when a right key is held (VK_RIGHT 0x27, D); 1 alone when no window of SB's is in front.
// The closet menu repeats a held one (a slider's left and right): UE4SS's binds see a key's press only.
inline constexpr std::array<int, 3> kNavUp = {0x26, 'W', 'Z'};
inline constexpr std::array<int, 2> kNavDown = {0x28, 'S'};
inline constexpr std::array<int, 3> kNavLeft = {0x25, 'A', 'Q'};
inline constexpr std::array<int, 2> kNavRight = {0x27, 'D'};
template <class Held> int nav_keys(bool front, Held &&held) {
  if (!front)
    return 1;
  int bits = 0;
  for (int vk : kNavUp)
    if (held(vk))
      bits |= 1;
  for (int vk : kNavDown)
    if (held(vk))
      bits |= 2;
  for (int vk : kNavLeft)
    if (held(vk))
      bits |= 4;
  for (int vk : kNavRight)
    if (held(vk))
      bits |= 8;
  return 1 + bits;
}

// The mouse wheel's notches as coop_wheel hands them to Lua. WM_MOUSEWHEEL's deltas add up (kWheelNotch, WHEEL_DELTA
// 120, a notch; a smooth wheel sends less). The answer is 1 + kWheelMost + the whole notches in carry + delta (up
// positive, -kWheelMost to kWheelMost, more dropped): 1 to 129. The part of a notch stays in carry for the next read.
// Not in front: no notch, carry cleared.
inline constexpr int kWheelNotch = 120;
inline constexpr int kWheelMost = 64;
inline int wheel_answer(bool front, int &carry, int delta) {
  if (!front) {
    carry = 0;
    return 1 + kWheelMost;
  }
  const long long sum = static_cast<long long>(carry) + delta;
  long long notches = sum / kWheelNotch; // Toward zero: the rest keeps the sign of the turn.
  carry = static_cast<int>(sum - notches * kWheelNotch);
  if (notches > kWheelMost)
    notches = kWheelMost;
  if (notches < -kWheelMost)
    notches = -kWheelMost;
  return 1 + kWheelMost + static_cast<int>(notches);
}

// The Up and Down arrow presses as coop_navpress hands them to Lua. The game window's subclass counts each WM_KEYDOWN
// of VK_UP and VK_DOWN (a held key's repeats too). UE4SS's binds poll the keys held, so a press shorter than their poll
// is never seen; SB's own list reads the messages. The answer is 2 + up + (kPressMost + 1) * down, each 0 to
// kPressMost, the rest kept in up and down for the next read: 2 to 290. Not in front: 1, the counts dropped.
inline constexpr int kPressMost = 16;
inline int press_answer(bool front, int &up, int &down) {
  if (!front) {
    up = down = 0;
    return 1;
  }
  const int u = up < kPressMost ? up : kPressMost;
  const int d = down < kPressMost ? down : kPressMost;
  up -= u;
  down -= d;
  return 2 + u + (kPressMost + 1) * d;
}
// The counts themselves: add from the window procedure (a key message's virtual-key code: VK_UP and VK_DOWN count,
// kNavUp[0] and kNavDown[0]), read by coop_navpress (press_answer, the rest kept), drop by coop_navdrop when a closet
// page opens (a backlog of any size made on SB's list is forgotten at once). The left mouse button's presses (each
// WM_LBUTTONDOWN: add_click) count beside them for coop_clicks (read_clicks: 2 + the presses, kPressMost a read, the
// rest kept; 1 not in front, the count dropped). A double click's second press comes as WM_LBUTTONDBLCLK and is not
// counted: two quick clicks are one press (no Delete then Yes at one place). SB's window class asks for double clicks:
// Ghidra, build 26123051, FUN_142be9d20 writes style 0x8 (CS_DBLCLKS) at 0x142bea0c9 into the class whose name
// L"UnrealWindow" (0x145fcb070) it stores at 0x142bea0c5, then registers it at 0x142bea0de.
struct NavPresses {
  std::atomic<int> up{0}, down{0}, clicks{0};
  void add_click() { clicks.fetch_add(1, std::memory_order_relaxed); }
  int read_clicks(bool front) {
    const int n = clicks.exchange(0, std::memory_order_relaxed);
    if (!front)
      return 1;
    const int c = n < kPressMost ? n : kPressMost;
    clicks.fetch_add(n - c, std::memory_order_relaxed);
    return 2 + c;
  }
  void add(int vk) {
    if (vk == kNavUp[0])
      up.fetch_add(1, std::memory_order_relaxed);
    else if (vk == kNavDown[0])
      down.fetch_add(1, std::memory_order_relaxed);
  }
  int read(bool front) {
    int u = up.exchange(0, std::memory_order_relaxed), d = down.exchange(0, std::memory_order_relaxed);
    const int answer = press_answer(front, u, d);
    up.fetch_add(u, std::memory_order_relaxed);
    down.fetch_add(d, std::memory_order_relaxed);
    return answer;
  }
  void drop() {
    up.store(0, std::memory_order_relaxed);
    down.store(0, std::memory_order_relaxed);
    clicks.store(0, std::memory_order_relaxed);
  }
};

// The game window's subclass that coop_wheel puts on for the wheel's messages (closet/wheel_game.inc), free of Windows.
// Win gives, for a window H and a window procedure P: front() (the foreground window, or none), game(h) (its class is
// SB's UnrealWindow), alive(h) (IsWindow), proc(h) (GetWindowLongPtrW's GWLP_WNDPROC) and set(h, p)
// (SetWindowLongPtrW; false when it failed). next is the procedure ours hands every message on to.
template <class H, class P> class WheelHook {
public:
  std::atomic<P> next{};

  // Ours on SB's game window, subclassed once: true while it holds. A window gone is replaced by the next one in front.
  // After coop off (off) no window is subclassed.
  template <class Win> bool hook(Win &win, P mine, bool off) {
    if (off)
      return false;
    if (window_ && win.alive(window_))
      return true;
    window_ = H{};
    const H front = win.front();
    if (!front || !win.game(front))
      return false;
    const P was = win.proc(front);
    if (!was || was == mine)
      return false;
    next.store(was, std::memory_order_release); // Before the swap, so a message right after it is handed on.
    if (!win.set(front, mine))
      return false;
    window_ = front;
    return true;
  }
  // coop off: the procedure ours replaced goes back while ours is still the window's. Another one put on top of ours
  // keeps ours under it (taking ours out would cut that one's chain), so ours goes on handing messages on. Either way
  // the window is forgotten. true when the old procedure went back.
  template <class Win> bool give_back(Win &win, P mine) {
    const H window = window_;
    window_ = H{};
    return window && win.alive(window) && win.proc(window) == mine &&
           win.set(window, next.load(std::memory_order_acquire));
  }
  H window() const { return window_; }

private:
  H window_{}; // The window subclassed, or none: the game thread's only.
};

// X, L3, R3 and Back (View) of the buttons (ui/pad.h's PadState) as coop_padbits hands them to Lua: 1 X, 2 L3, 4 R3,
// 8 Back. Back is the closet's Save preset on the top Equipment screen: SB's Equipment dispatcher (FUN_141db2c60)
// compares none of its action names there (Ghidra, build 26123051: UI_SpecialLeft, DAT_146f52f00 filled by
// FUN_14076f000, is read only by the training room's FUN_141f76210 and FUN_141f77bd0).
inline int pad_bits(uint16_t buttons) {
  return ((buttons & PadState::X) ? 1 : 0) | ((buttons & PadState::LEFT_THUMB) ? 2 : 0) |
         ((buttons & PadState::RIGHT_THUMB) ? 4 : 0) | ((buttons & PadState::BACK) ? 8 : 0);
}

// The sticks and the triggers as coop_levels hands them to Lua, one a call: which 0 right x, 1 right y, 2 left
// trigger, 3 right trigger, 4 left x, 5 left y. The answer is 1 + 65 * which + the level, so it says which it is (390
// at most). A stick axis's level is 0 to 64, 32 at rest, 1/32 of full scale a level (up and right above 32); a
// trigger's 0 to 64, 0 at rest.
inline int pad_level(const PadState &s, int which) {
  if (which == 2 || which == 3)
    return 1 + 65 * which + int(std::lround((which == 2 ? s.lt : s.rt) * 64.0 / 255));
  const int16_t axis = which == 0 ? s.rx : which == 1 ? s.ry : which == 4 ? s.lx : s.ly;
  return 1 + 65 * which + 32 + int(std::lround(axis * 32.0 / 32767));
}

} // namespace coop::closet
