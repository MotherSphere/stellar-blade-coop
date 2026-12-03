// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/auth/jwt.h and keys.h: the proof's parts and claims, junk refused, the time window with its leeway, the
// CNG key blob, a JWKS with members and keys the mod does not use, check() over a fake verifier, a kid the keys lack
// and the key ring. The vectors come from make_vectors.mjs.
#include "online/auth/keys.h"
#include "online/auth/ticket.h"
#include "vectors.h"

#include <cassert>
#include <cstdio>
#include <cstring>

using namespace coop;
using namespace coop::auth;
using namespace vectors;

int main() {
  Proof p;
  assert(parse_proof(kGood, p) && p.kid == "test-1" && p.sub == 76561198000000009ull);
  assert(p.iat == 1795046400 && p.exp == 1795089600 && p.signing_input == kGoodSigningInput);
  assert(hex(reinterpret_cast<const uint8_t *>(p.signature.data()), 64) == kGoodSignatureHex);
  for (const char *bad :
       {kWrongAud, kWrongIss, kAudArray, kSubNumber, kAlgHs256, kNoKid, kLongLife, kApiToken, "a.b", ""})
    assert(!parse_proof(bad, p));
  // junk_proofs (Review Focus 3)
  assert(!parse_proof(std::string(8192, 'A'), p) && !parse_proof(std::string(kGood) + "=", p));
  assert(!parse_proof(std::string(kGood).insert(5, 1, '\0'), p) && !parse_proof(std::string(kGood) + " ", p));
  assert(!parse_proof(std::string(kMaxProof + 1, 'A'), p));
  assert(parse_proof(kGood, p) && p.nam.empty()); // A proof with no nam claim.
  {
    // A proof with a 48-byte nam (16 Thai letters), as sbo-api signs one (docs/api.md: 433 characters), fits kMaxProof.
    const auto b64 = [](const std::string &in) {
      static const char kAbc[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
      std::string out;
      for (size_t i = 0; i < in.size(); i += 3) {
        uint32_t v = uint32_t(uint8_t(in[i])) << 16;
        if (i + 1 < in.size()) v |= uint32_t(uint8_t(in[i + 1])) << 8;
        if (i + 2 < in.size()) v |= uint8_t(in[i + 2]);
        for (size_t k = 0; k < 4 && k <= in.size() - i; ++k)
          out += kAbc[(v >> (18 - 6 * k)) & 63];
      }
      return out;
    };
    std::string thai;
    for (int i = 0; i < 16; ++i)
      thai += "\xe0\xb8\x81";
    const std::string jwt =
        b64(R"({"alg":"ES256","kid":"Wk3pUzi8BqyCyjzQpXv0Qe4TYx9h-6XAhn5MdBVbHHc","typ":"JWT"})") + "." +
        b64(R"({"iss":"https://auth.stellarbladeonline.com","aud":"sbo-peer","sub":"76561198000000009",)"
            R"("iat":1795046400,"exp":1795089600,"nam":")" + thai + "\"}") +
        "." + b64(std::string(64, '\0'));
    assert(jwt.size() == 433 && jwt.size() <= kMaxProof && parse_proof(jwt, p) && p.nam == thai &&
           p.sub == 76561198000000009ull);
  }
  parse_proof(kGood, p);
  assert(current(p, 76561198000000009ull, 1795046400 - 60) && !current(p, 76561198000000009ull, 1795046400 - 61));
  assert(current(p, 76561198000000009ull, 1795089600 + 59) && !current(p, 76561198000000009ull, 1795089600 + 60));
  assert(!current(p, 76561198000000010ull, 1795050000));
  Key k;
  assert(ec_key(kTestKid, kTestX, kTestY, k) && k.kid == "test-1");
  assert(k.blob[0] == 0x45 && k.blob[1] == 0x43 && k.blob[2] == 0x53 && k.blob[3] == 0x31);
  assert(k.blob[4] == 32 && k.blob[5] == 0 && k.blob[6] == 0 && k.blob[7] == 0);
  std::string x, y; // blob[8..39] is kTestX decoded, blob[40..71] kTestY.
  assert(b64url(kTestX, x) && b64url(kTestY, y) && x.size() == 32 && y.size() == 32);
  assert(std::memcmp(k.blob.data() + 8, x.data(), 32) == 0 && std::memcmp(k.blob.data() + 40, y.data(), 32) == 0);
  assert(!ec_key("", kTestX, kTestY, k) && !ec_key("k", "AAAA", kTestY, k));
  // jwks_extra_members (Review Focus 2)
  std::vector<Key> ks;
  assert(jwks(kJwks, ks) && ks.size() == 1 && ks[0].kid == "test-1" && ks[0].blob == k.blob);
  assert(!jwks("{}", ks) && jwks(R"({"keys":[]})", ks) && ks.empty() && !jwks("[]", ks));
  // check() with a fake verifier that records its input and answers as told
  static std::string seen;
  static bool answer = true;
  Verify fake = [](const std::array<uint8_t, 72> &, std::string_view in, std::string_view sig) {
    seen = std::string(in);
    return answer && sig.size() == 64;
  };
  std::vector<Key> ring{k};
  assert(check(kGood, 76561198000000009ull, 1795050000, ring, fake) && seen == kGoodSigningInput);
  answer = false;
  assert(!check(kGood, 76561198000000009ull, 1795050000, ring, fake));
  answer = true;
  assert(!check(kGood, 76561198000000009ull, 1795050000, {}, fake)); // No key of that kid.
  assert(!check(kGood, 76561198000000009ull, 1795050000, ring, nullptr));
  assert(!check(kGood, 76561198000000009ull, 1795089600 + 60, ring, fake)); // Past exp.
  // unknown_kid: a key rotation after our login
  assert(unknown_kid(kGood, {}) == "test-1" && unknown_kid(kGood, ring).empty());
  assert(unknown_kid("junk", {}).empty() && unknown_kid(kWrongAud, {}).empty());
  // keyring: the fallback only while no fetch ever gave a key, so a key the server took out is trusted no more.
  Key fb;
  ec_key("fb", kTestX, kTestY, fb);
  assert(keyring(200, kJwks, {}, nullptr).size() == 1 && keyring(200, kJwks, {}, &fb).size() == 1);
  assert(keyring(502, "", ring, nullptr).size() == 1 && keyring(200, "nope", ring, &fb).size() == 1);
  assert(keyring(200, R"({"keys":[]})", ring, nullptr).size() == 1);
  const std::vector<Key> only_fb = keyring(502, "", {}, &fb);
  assert(only_fb.size() == 1 && only_fb[0].kid == "fb" && keyring(502, "", only_fb, &fb).size() == 1);
  const std::vector<Key> fetched = keyring(200, kJwks, only_fb, &fb);
  assert(fetched.size() == 1 && fetched[0].kid == "test-1");
  // The release slot: empty means no fallback; filled, it must read.
  assert(std::string(kFallbackKid).empty() ? fallback_key() == nullptr : fallback_key() != nullptr);
  assert(std::string(kIssuer) == "https://auth.stellarbladeonline.com");
  std::puts("jwt_test ok");
}
