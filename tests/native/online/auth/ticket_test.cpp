// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/auth/ticket.h: the Web API ticket's Steam facts, its hex and its length kept within the array.
#include "online/auth/ticket.h"

#include <cassert>
#include <cstdio>

using namespace coop::auth;

int main() {
  static_assert(sizeof(WebTicket) == 2572 && kWebTicketId == 168 && kWebTicketMax == 2560);
  assert(std::string(kIdentity) == "sbo-auth");
  assert(std::string(kGetWebName) == "SteamAPI_ISteamUser_GetAuthTicketForWebApi");
  assert(std::string(kCancelName) == "SteamAPI_ISteamUser_CancelAuthTicket");
  const uint8_t b[] = {0x00, 0x0f, 0xa0, 0xff, 0x14};
  assert(hex(b, 5) == "000fa0ff14" && hex(b, 0).empty());
  static WebTicket w{};
  w.size = -1;
  assert(web_size(w) == 0);
  w.size = 99999;
  assert(web_size(w) == kWebTicketMax);
  w.size = 3;
  assert(web_size(w) == 3);
  std::puts("ticket_test ok");
}
