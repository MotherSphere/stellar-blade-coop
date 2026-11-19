// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The keys the SBO login checks proofs with: the server's JWKS when its fetch works, plus one built-in key.
// tests/native/online/auth/jwt_test.cpp checks it.
#pragma once

#include "online/auth/jwt.h"

#include <algorithm>
#include <string_view>
#include <vector>

namespace coop::auth {

// The built-in key: the release copies the server's current JWKS key (kid, x, y) here by hand (docs/dev/building.md).
// While the slot is empty, a login whose JWKS fetch fails cannot check its own proof: it counts as unreachable and
// public play stays closed.
constexpr char kFallbackKid[] = "", kFallbackX[] = "", kFallbackY[] = "";

// The built-in key, or null while the slot is empty or does not read.
inline const Key *fallback_key() {
  static Key key;
  static const bool ok = ec_key(kFallbackKid, kFallbackX, kFallbackY, key);
  return ok ? &key : nullptr;
}

// The keys after a JWKS fetch: a 200 answer that gives at least one key replaces previous, any other answer keeps it.
// fallback is added when no key has its kid.
inline std::vector<Key> keyring(int status, std::string_view body, const std::vector<Key> &previous,
                                const Key *fallback) {
  std::vector<Key> ring;
  if (status != 200 || !jwks(body, ring) || ring.empty())
    ring = previous;
  if (fallback && std::none_of(ring.begin(), ring.end(), [&](const Key &k) { return k.kid == fallback->kid; }))
    ring.push_back(*fallback);
  return ring;
}

} // namespace coop::auth
