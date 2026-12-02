// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The Steam facts of the SBO login's Web API ticket. glue/steam.cpp makes the calls on the Steam worker; this header
// has no Windows call. tests/native/online/auth/ticket_test.cpp checks it.
// Every Steamworks fact below is from SDK 1.59's isteamuser.h, steamclientpublic.h and steam_api.json as Steamworks.NET
// copies them in CodeGen/steam/ at commit 078ed3c7c9b767a42be555b75ea5fb014c067132 ("Update to Steamworks SDK 1.59",
// github.com/rlabrecque/Steamworks.NET). The game's steam_api64.dll (Steamv159) exports both calls.
#pragma once

#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <string>

namespace coop::auth {

// GetTicketForWebApiResponse_t, callback k_iSteamUserCallbacks + 68 (steam_api.json's callback_id 168), packed on 8
// like every callback on Windows (VALVE_CALLBACK_PACK_LARGE). HAuthTicket is a uint32 (steamclientpublic.h), EResult an
// int enum (1 is k_EResultOK, 0 k_EResultNone).
constexpr int kWebTicketId = 168;
constexpr size_t kWebTicketMax = 2560; // k_nCubTicketMaxLength.
struct WebTicket {
  uint32_t handle; // m_hAuthTicket
  int32_t result;  // m_eResult
  int32_t size;    // m_cubTicket
  uint8_t bytes[kWebTicketMax];
};
static_assert(sizeof(WebTicket) == 2572, "Steamworks 1.59's GetTicketForWebApiResponse_t");

// The flat calls, as steam_api.json names them; each takes the ISteamUser (SteamAPI_SteamUser_v023) first.
constexpr const char *kGetWebName = "SteamAPI_ISteamUser_GetAuthTicketForWebApi";
constexpr const char *kCancelName = "SteamAPI_ISteamUser_CancelAuthTicket";
using GetWeb = uint32_t (*)(void *user, const char *identity);
using Cancel = void (*)(void *user, uint32_t handle);
constexpr const char *kIdentity = "sbo-auth"; // pchIdentity, which the server's Web API check names too.

// Lower-case hex, two digits a byte, no spaces.
inline std::string hex(const uint8_t *bytes, size_t size) {
  static const char digits[] = "0123456789abcdef";
  std::string out;
  out.reserve(size * 2);
  for (size_t i = 0; i < size; ++i)
    out += digits[bytes[i] >> 4], out += digits[bytes[i] & 15];
  return out;
}
// The Web API ticket's length as Steam gave it, kept within its array.
inline size_t web_size(const WebTicket &web) {
  return web.size < 0 ? 0 : std::min(size_t(web.size), kWebTicketMax);
}

} // namespace coop::auth
