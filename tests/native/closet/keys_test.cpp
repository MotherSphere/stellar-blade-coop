// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The closet's native reads as glue/tick.cpp's exports hand them to Lua (closet/keys.h), checked on the build machine
// (no Windows): the camera's held keys (1 + one bit a key held, 1 alone when no window of SB's is in front), the mouse
// wheel's notches, the menu's held up and down and the Up and Down arrow presses (counted, read, dropped), the game
// window's subclass for the wheel with its give-back at coop off, the pad's X, L3 and R3 as bits and its right stick
// and triggers as levels.
#include "closet/keys.h"

#include <cassert>
#include <cstdio>
#include <map>
#include <set>

using coop::PadState;

int main() {
  using coop::closet::held_keys;
  using coop::closet::kHeldKeys;
  // The keys in bit order: right mouse, middle mouse, Shift, I, J, K, L, U, O, left mouse (Win32 virtual-key codes).
  assert(kHeldKeys.size() == 10);
  assert(kHeldKeys[0] == 0x02 && kHeldKeys[1] == 0x04 && kHeldKeys[2] == 0x10);
  assert(kHeldKeys[3] == 'I' && kHeldKeys[4] == 'J' && kHeldKeys[5] == 'K' && kHeldKeys[6] == 'L' &&
         kHeldKeys[7] == 'U' && kHeldKeys[8] == 'O' && kHeldKeys[9] == 0x01);
  const auto none = [](int) { return false; };
  const auto all = [](int) { return true; };
  assert(held_keys(true, none) == 1);
  assert(held_keys(true, all) == 1024);
  // Not in front: 1 alone, whatever is held (GetAsyncKeyState answers whatever window is in front).
  assert(held_keys(false, all) == 1 && held_keys(false, none) == 1);
  // Each key its own bit.
  for (size_t i = 0; i < kHeldKeys.size(); ++i) {
    const int vk = kHeldKeys[i];
    assert(held_keys(true, [vk](int k) { return k == vk; }) == 1 + (1 << i));
  }
  // Right mouse, Shift and L together; a key not in the list adds nothing.
  const std::set<int> some = {0x02, 0x10, 'L', 'A'};
  assert(held_keys(true, [&](int k) { return some.count(k) > 0; }) == 1 + 1 + 4 + 64);
  // The mouse wheel: 65 + the whole notches (120 a notch, up positive), the part of a notch kept for the next read.
  using coop::closet::wheel_answer;
  int carry = 0;
  assert(wheel_answer(true, carry, 0) == 65 && carry == 0);
  assert(wheel_answer(true, carry, 120) == 66 && carry == 0);
  assert(wheel_answer(true, carry, -360) == 62 && carry == 0);
  // A smooth wheel's small steps add up to a notch.
  assert(wheel_answer(true, carry, 50) == 65 && carry == 50);
  assert(wheel_answer(true, carry, 50) == 65 && carry == 100);
  assert(wheel_answer(true, carry, 50) == 66 && carry == 30);
  assert(wheel_answer(true, carry, -60) == 65 && carry == -30);
  // More than 64 notches at once: 64, the rest dropped; the answer stays within 1 to 129.
  carry = 0;
  assert(wheel_answer(true, carry, 120 * 500) == 129 && carry == 0);
  assert(wheel_answer(true, carry, -120 * 500) == 1 && carry == 0);
  // Not in front: no notch, the kept part dropped.
  carry = 70;
  assert(wheel_answer(false, carry, 240) == 65 && carry == 0);
  // The Up and Down arrow presses the window's subclass counted (coop_navpress): 2 + up + 17 * down, each 0 to 16,
  // the rest kept for the next read; 1 when not in front, the counts dropped.
  using coop::closet::press_answer;
  int up = 0, down = 0;
  assert(press_answer(true, up, down) == 2);
  up = 3, down = 0;
  assert(press_answer(true, up, down) == 2 + 3 && up == 0 && down == 0);
  up = 0, down = 20;
  assert(press_answer(true, up, down) == 2 + 17 * 16 && down == 4);
  assert(press_answer(true, up, down) == 2 + 17 * 4 && down == 0);
  up = 16, down = 16;
  assert(press_answer(true, up, down) == 290); // The most: Lua passes 290 arguments.
  up = 5, down = 7;
  assert(press_answer(false, up, down) == 1 && up == 0 && down == 0);
  // The counts the window procedure adds to (VK_UP 0x26, VK_DOWN 0x28; other keys nothing), read 16 of each at a
  // time; drop (coop_navdrop, a closet page opening) forgets a backlog of any size.
  {
    coop::closet::NavPresses presses;
    for (int i = 0; i < 2000; ++i)
      presses.add(0x28);
    presses.add(0x26);
    presses.add(0x25);
    assert(presses.read(true) == 2 + 1 + 17 * 16);
    assert(presses.read(true) == 2 + 17 * 16);
    presses.drop();
    assert(presses.read(true) == 2);
    presses.add(0x26);
    assert(presses.read(false) == 1 && presses.read(true) == 2);
    // The left mouse button's presses (coop_clicks): 2 + the presses, 16 a read, the rest kept; 1 not in front (the
    // count dropped); drop forgets them with the arrows' (a closet page opens).
    assert(presses.read_clicks(true) == 2);
    for (int i = 0; i < 20; ++i)
      presses.add_click();
    assert(presses.read_clicks(true) == 2 + 16 && presses.read_clicks(true) == 2 + 4);
    assert(presses.read_clicks(true) == 2);
    presses.add_click();
    assert(presses.read_clicks(false) == 1 && presses.read_clicks(true) == 2);
    presses.add_click();
    presses.add(0x26);
    presses.drop();
    assert(presses.read_clicks(true) == 2 && presses.read(true) == 2);
    presses.add_click();
    assert(presses.read(true) == 2 && presses.read_clicks(true) == 3); // Separate counts.
  }
  // The menu's held keys (coop_nav): 1 + 1 for up (Up arrow, W, Z), + 2 for down (Down arrow, S), + 4 for left (Left
  // arrow, A, Q), + 8 for right (Right arrow, D): a closet slider repeats a held left or right.
  using coop::closet::nav_keys;
  assert(nav_keys(true, none) == 1 && nav_keys(true, all) == 16);
  assert(nav_keys(false, all) == 1);
  for (int vk : {0x26, int('W'), int('Z')})
    assert(nav_keys(true, [vk](int k) { return k == vk; }) == 2);
  for (int vk : {0x28, int('S')})
    assert(nav_keys(true, [vk](int k) { return k == vk; }) == 3);
  for (int vk : {0x25, int('A'), int('Q')})
    assert(nav_keys(true, [vk](int k) { return k == vk; }) == 5);
  for (int vk : {0x27, int('D')})
    assert(nav_keys(true, [vk](int k) { return k == vk; }) == 9);
  assert(nav_keys(true, [](int k) { return k == 'E' || k == 0x20; }) == 1);
  // The game window's subclass for the wheel (WheelHook) over fake windows: ints for windows (0 none) and procedures.
  {
    struct Win {
      int front_ = 0, sets = 0;
      bool fail = false;
      std::set<int> games, gone;
      std::map<int, int> procs;
      int front() { return front_; }
      bool game(int h) { return games.count(h) > 0; }
      bool alive(int h) { return h && !gone.count(h); }
      int proc(int h) { return procs[h]; }
      bool set(int h, int p) {
        ++sets;
        if (fail)
          return false;
        procs[h] = p;
        return true;
      }
    } win;
    constexpr int kMine = 99;
    win.games = {1, 2};
    win.procs = {{1, 10}, {2, 20}, {3, 30}};
    coop::closet::WheelHook<int, int> hook;
    // Nothing in front, or a window of another class (the UE4SS console): nothing subclassed.
    assert(!hook.hook(win, kMine, false) && win.sets == 0);
    win.front_ = 3;
    assert(!hook.hook(win, kMine, false) && win.sets == 0 && hook.window() == 0);
    // After coop off nothing is subclassed, even SB's window in front.
    win.front_ = 1;
    assert(!hook.hook(win, kMine, true) && win.sets == 0 && win.procs[1] == 10);
    // SB's window: ours on it once, the old procedure kept as next; later reads swap nothing.
    assert(hook.hook(win, kMine, false) && win.procs[1] == kMine && hook.next == 10 && hook.window() == 1);
    assert(hook.hook(win, kMine, false) && win.sets == 1);
    // A failed swap keeps no window.
    coop::closet::WheelHook<int, int> refused;
    win.fail = true;
    win.front_ = 2;
    assert(!refused.hook(win, kMine, false) && refused.window() == 0 && win.procs[2] == 20);
    win.fail = false;
    // Already ours (a second hook on the same window): no swap, so next never points at ours.
    win.procs[2] = kMine;
    const int sets = win.sets;
    assert(!refused.hook(win, kMine, false) && win.sets == sets && refused.window() == 0);
    win.procs[2] = 20;
    // The window gone: the next one in front is subclassed.
    win.gone = {1};
    assert(hook.hook(win, kMine, false) && hook.window() == 2 && win.procs[2] == kMine && hook.next == 20);
    // coop off: the old procedure back while ours is the window's, once; the window forgotten.
    assert(hook.give_back(win, kMine) && win.procs[2] == 20 && hook.window() == 0);
    const int after = win.sets;
    assert(!hook.give_back(win, kMine) && win.sets == after);
    assert(!hook.hook(win, kMine, true) && win.procs[2] == 20);
    // Another procedure put on top of ours: ours stays under it (its chain kept), the window forgotten all the same.
    win.gone.clear();
    assert(hook.hook(win, kMine, false) && win.procs[2] == kMine);
    win.procs[2] = 77;
    assert(!hook.give_back(win, kMine) && win.procs[2] == 77 && hook.window() == 0);
    // A window gone before coop off: nothing to give back.
    win.procs[2] = 20;
    assert(hook.hook(win, kMine, false));
    win.gone = {2};
    const int gone_sets = win.sets;
    assert(!hook.give_back(win, kMine) && win.sets == gone_sets && hook.window() == 0);
  }
  // X, L3, R3 and Back: coop_padbits' bits (1 X, 2 L3, 4 R3, 8 Back) of the buttons; no other button counts.
  using coop::closet::pad_bits;
  assert(pad_bits(0) == 0 && pad_bits(PadState::X) == 1 && pad_bits(PadState::LEFT_THUMB) == 2 &&
         pad_bits(PadState::RIGHT_THUMB) == 4 && pad_bits(PadState::BACK) == 8 && pad_bits(0xffff) == 15);
  assert(pad_bits(uint16_t(~(PadState::X | PadState::LEFT_THUMB | PadState::RIGHT_THUMB | PadState::BACK))) == 0);
  assert(pad_bits(PadState::X | PadState::RIGHT_THUMB) == 5);
  // The right stick and the triggers as coop_levels' answers: 1 + 65 * which + the level, which 0 right x, 1 right
  // y, 2 left trigger, 3 right trigger; a stick axis 0 to 64 (32 at rest), a trigger 0 to 64 (0 at rest).
  using coop::closet::pad_level;
  PadState s;
  assert(pad_level(s, 0) == 1 + 32 && pad_level(s, 1) == 1 + 65 + 32 && pad_level(s, 2) == 1 + 130 &&
         pad_level(s, 3) == 1 + 195);
  s.rx = 32767, s.ry = -32768, s.lt = 255, s.rt = 128;
  assert(pad_level(s, 0) == 1 + 64 && pad_level(s, 1) == 1 + 65 && pad_level(s, 2) == 1 + 130 + 64 &&
         pad_level(s, 3) == 1 + 195 + 32);
  PadState full;
  full.rt = 255;
  assert(pad_level(full, 3) == 260); // The most: Lua passes 260 arguments.
  s.rx = 16384, s.ry = -1000;
  assert(pad_level(s, 0) == 1 + 48 && pad_level(s, 1) == 1 + 65 + 31);
  // which 4 the left stick's x, 5 its y, by the same rule (the closet camera's pan and height).
  PadState left;
  assert(pad_level(left, 4) == 1 + 260 + 32 && pad_level(left, 5) == 1 + 325 + 32);
  left.lx = 32767, left.ly = -32768, left.rx = 0;
  assert(pad_level(left, 4) == 1 + 260 + 64 && pad_level(left, 5) == 1 + 325 && pad_level(left, 0) == 1 + 32);
  left.lx = 16384;
  assert(pad_level(left, 4) == 1 + 260 + 48);
  left.ly = 32767;
  assert(pad_level(left, 5) == 390); // The most: Lua passes 390 arguments.
  std::puts("keys_test: ok");
  return 0;
}
