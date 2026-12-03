// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The SBO peer proof: an ES256 JWT (RFC 7515, RFC 7518 section 3.4) that auth.stellarbladeonline.com signs for one
// SteamID, its claims and its time window, the server's keys from its JWKS (RFC 7517) as CNG key blobs and the check
// that ties them. The signature itself is checked by the Verify the caller gives (CNG in the glue). This header has no
// Windows call. tests/native/online/auth/jwt_test.cpp checks it.
#pragma once

#include "link/protocol.h"
#include "online/auth/json.h"

#include <array>
#include <cstdint>
#include <map>
#include <string>
#include <string_view>
#include <vector>

namespace coop::auth {

constexpr char kIssuer[] = "https://auth.stellarbladeonline.com", kPeerAudience[] = "sbo-peer";
constexpr int64_t kLeewayS = 60, kMaxLifeS = 13 * 3600; // The server signs for 12 h.

struct Proof {
  std::string kid, signing_input, signature; // signature: 64 bytes, R then S.
  std::string nam; // Her SBO name (SBO-Server docs/api.md's nam claim), "" when the proof has none.
  uint64_t sub = 0;
  int64_t iat = 0, exp = 0;
};

namespace jwt_detail {

inline bool text(const std::map<std::string, Value> &f, const char *name, std::string &out) {
  auto it = f.find(name);
  if (it == f.end() || it->second.kind != 's')
    return false;
  out = it->second.text;
  return true;
}
inline bool is(const std::map<std::string, Value> &f, const char *name, std::string_view want) {
  std::string got;
  return text(f, name, got) && got == want;
}
// 1 to 20 digits, within uint64, not 0.
inline bool steam_id(const std::string &t, uint64_t &out) {
  if (t.empty() || t.size() > 20)
    return false;
  uint64_t n = 0;
  for (char c : t) {
    if (c < '0' || c > '9' || n > (UINT64_MAX - uint64_t(c - '0')) / 10)
      return false;
    n = n * 10 + uint64_t(c - '0');
  }
  out = n;
  return n != 0;
}

} // namespace jwt_detail

// The proof as another client sent it: proof_text() first, three base64url parts, header alg ES256 with a kid (a typ
// other than JWT refused), payload iss kIssuer, aud the string kPeerAudience, sub a SteamID as a decimal string, iat
// and exp integers with exp after iat by at most kMaxLifeS, a 64-byte signature. nam, when it is a string, is kept as
// sent: the link cleans it before it shows. The signature is not checked here.
inline bool parse_proof(std::string_view jwt, Proof &out) {
  using namespace jwt_detail;
  out = Proof{};
  size_t a = jwt.find('.'), b = a == std::string_view::npos ? a : jwt.find('.', a + 1);
  if (!proof_text(jwt) || b == std::string_view::npos || jwt.find('.', b + 1) != std::string_view::npos)
    return false;
  std::string head, body, typ, sub;
  std::map<std::string, Value> h, f;
  if (!b64url(jwt.substr(0, a), head) || !fields(head, h) || !is(h, "alg", "ES256") || !text(h, "kid", out.kid) ||
      out.kid.empty() || (h.count("typ") && !is(h, "typ", "JWT")))
    return false;
  if (!b64url(jwt.substr(a + 1, b - a - 1), body) || !fields(body, f) || !is(f, "iss", kIssuer) ||
      !is(f, "aud", kPeerAudience) || !text(f, "sub", sub) || !steam_id(sub, out.sub) || !f.count("iat") ||
      !f.count("exp") || !integer(f["iat"], out.iat) || !integer(f["exp"], out.exp) || out.exp <= out.iat ||
      out.exp - out.iat > kMaxLifeS)
    return false;
  text(f, "nam", out.nam);
  if (!b64url(jwt.substr(b + 1), out.signature) || out.signature.size() != 64)
    return false;
  out.signing_input = std::string(jwt.substr(0, b));
  return true;
}

// The proof names this SteamID and now (server time, unix s) lies in [iat, exp) widened by kLeewayS on both sides.
// parse_proof() gives iat and exp of 0 or more, so no sum here can overflow for a now of 0 or more.
inline bool current(const Proof &p, uint64_t id, int64_t now) {
  return p.sub == id && now >= p.iat - kLeewayS && now - p.exp < kLeewayS;
}

// blob: a BCRYPT_ECCPUBLIC_BLOB for P-256. A BCRYPT_ECCKEY_BLOB {dwMagic BCRYPT_ECDSA_PUBLIC_P256_MAGIC 0x31534345,
// cbKey 32} as two little-endian ULONGs (both from xwin's sdk/include/shared/bcrypt.h), then X then Y, 32 bytes each.
struct Key {
  std::string kid;
  std::array<uint8_t, 72> blob{};
};

// A JWK's kid, x and y (base64url of 32 bytes each) as a Key. False on an empty kid or another length.
inline bool ec_key(std::string_view kid, std::string_view x, std::string_view y, Key &out) {
  std::string bx, by;
  if (kid.empty() || !b64url(x, bx) || !b64url(y, by) || bx.size() != 32 || by.size() != 32)
    return false;
  out.kid = std::string(kid);
  const uint8_t head[8] = {0x45, 0x43, 0x53, 0x31, 32, 0, 0, 0};
  for (size_t i = 0; i < 8; ++i)
    out.blob[i] = head[i];
  for (size_t i = 0; i < 32; ++i)
    out.blob[8 + i] = uint8_t(bx[i]), out.blob[40 + i] = uint8_t(by[i]);
  return true;
}

// The P-256 keys of a JWKS: each member of keys with kty EC, crv P-256, a kid and alg ES256 when it has an alg. Other
// keys and members are skipped. False when the body is no object with a keys array.
inline bool jwks(std::string_view body, std::vector<Key> &out) {
  using namespace jwt_detail;
  out.clear();
  std::map<std::string, Value> f;
  std::vector<std::string> items;
  if (!fields(body, f) || !f.count("keys") || f["keys"].kind != 'a' || !elements(f["keys"].text, items))
    return false;
  for (const std::string &item : items) {
    std::map<std::string, Value> j;
    std::string kid, x, y;
    Key key;
    if (fields(item, j) && is(j, "kty", "EC") && is(j, "crv", "P-256") &&
        (!j.count("alg") || is(j, "alg", "ES256")) && text(j, "kid", kid) && text(j, "x", x) && text(j, "y", y) &&
        ec_key(kid, x, y, key))
      out.push_back(std::move(key));
  }
  return true;
}

// Checks an ES256 signature over input with a key blob; the glue gives one built on CNG.
using Verify = bool (*)(const std::array<uint8_t, 72> &blob, std::string_view input, std::string_view signature);

// A peer's proof: readable, current for this SteamID at now, signed by the key of its kid.
inline bool check(std::string_view jwt, uint64_t id, int64_t now, const std::vector<Key> &keys, Verify verify) {
  Proof p;
  if (!verify || !parse_proof(jwt, p) || !current(p, id, now))
    return false;
  for (const Key &k : keys)
    if (k.kid == p.kid)
      return verify(k.blob, p.signing_input, p.signature);
  return false;
}

// The kid of a readable proof when no key has it (the server changed its key after our login), else "".
inline std::string unknown_kid(std::string_view jwt, const std::vector<Key> &keys) {
  Proof p;
  if (!parse_proof(jwt, p))
    return "";
  for (const Key &k : keys)
    if (k.kid == p.kid)
      return "";
  return p.kid;
}

} // namespace coop::auth
