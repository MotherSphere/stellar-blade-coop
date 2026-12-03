// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// AES-128-GCM of the realm wire on CNG (bcrypt), for glue/realm.h: a datagram sealed with the join's key, nonce dir
// then seq, the 12 header bytes as AAD and the 16-byte tag after the ciphertext (SBO-Server docs/relay.md "Datagram").
// Windows only. tests/wine/realm.cpp checks it under wine against relay.md's two test vectors. Every Windows fact is
// from xwin's SDK 10.0.26100 headers: sdk/include/shared/bcrypt.h and sdk/include/shared/ntstatus.h.
#pragma once

#include <windows.h>
#include <bcrypt.h>
#pragma comment(lib, "bcrypt.lib")

#include <array>
#include <cstdint>
#include <string>

#include "online/mmo/wire.h" // header, nonce, kHeader, kTag, kMaxPlain

namespace coop::net {

class RealmCipher {
public:
  RealmCipher() = default;
  RealmCipher(const RealmCipher &) = delete;
  RealmCipher &operator=(const RealmCipher &) = delete;
  ~RealmCipher() { drop(); }

  // The join's 16-byte key. False when CNG refuses it (no cipher then).
  bool key(const std::array<uint8_t, 16> &k) {
    drop();
    static const BCRYPT_ALG_HANDLE aes = [] {
      BCRYPT_ALG_HANDLE alg = nullptr;
      if (BCryptOpenAlgorithmProvider(&alg, BCRYPT_AES_ALGORITHM, nullptr, 0) != 0) // L"AES"
        return BCRYPT_ALG_HANDLE(nullptr);
      // BCRYPT_CHAINING_MODE L"ChainingMode" set to BCRYPT_CHAIN_MODE_GCM L"ChainingModeGCM" (with its NUL).
      if (BCryptSetProperty(alg, BCRYPT_CHAINING_MODE,
                            reinterpret_cast<PUCHAR>(const_cast<wchar_t *>(BCRYPT_CHAIN_MODE_GCM)),
                            sizeof(BCRYPT_CHAIN_MODE_GCM), 0) != 0) {
        BCryptCloseAlgorithmProvider(alg, 0);
        return BCRYPT_ALG_HANDLE(nullptr);
      }
      return alg;
    }();
    return aes && BCryptGenerateSymmetricKey(aes, &key_, nullptr, 0, const_cast<PUCHAR>(k.data()), 16, 0) == 0;
  }

  // One datagram: header, ciphertext, tag. Empty when plain is empty, too long or CNG fails.
  std::string seal(uint32_t session, uint64_t seq, uint8_t dir, const std::string &plain) {
    if (!key_ || plain.empty() || plain.size() > coop::mmo::kMaxPlain)
      return std::string();
    const auto head = coop::mmo::header(session, seq);
    auto iv = coop::mmo::nonce(dir, seq);
    std::string out(coop::mmo::kHeader + plain.size() + coop::mmo::kTag, '\0');
    std::copy(head.begin(), head.end(), out.begin());
    uint8_t *body = reinterpret_cast<uint8_t *>(&out[coop::mmo::kHeader]);
    BCRYPT_AUTHENTICATED_CIPHER_MODE_INFO info;
    BCRYPT_INIT_AUTH_MODE_INFO(info);
    info.pbNonce = iv.data(), info.cbNonce = ULONG(iv.size());
    info.pbAuthData = const_cast<PUCHAR>(head.data()), info.cbAuthData = ULONG(head.size());
    info.pbTag = body + plain.size(), info.cbTag = ULONG(coop::mmo::kTag);
    ULONG done = 0;
    if (BCryptEncrypt(key_, reinterpret_cast<PUCHAR>(const_cast<char *>(plain.data())), ULONG(plain.size()), &info,
                      nullptr, 0, body, ULONG(plain.size()), &done, 0) != 0 ||
        done != plain.size())
      return std::string();
    return out;
  }

  // A datagram's plaintext when its session matches and its tag passes (the replay window is the caller's). seq gets
  // the header's.
  bool open(const uint8_t *data, size_t size, uint32_t session, uint8_t dir, uint64_t &seq, std::string &plain) {
    if (!key_ || size < coop::mmo::kMinDatagram || size > coop::mmo::kMaxDatagram)
      return false;
    const uint32_t sid = coop::mmo::wire_detail::get(data, 4) & 0xffffffffu;
    if (sid != session)
      return false;
    seq = coop::mmo::wire_detail::get(data + 4, 8);
    auto iv = coop::mmo::nonce(dir, seq);
    const size_t n = size - coop::mmo::kHeader - coop::mmo::kTag;
    std::string out(n, '\0');
    BCRYPT_AUTHENTICATED_CIPHER_MODE_INFO info;
    BCRYPT_INIT_AUTH_MODE_INFO(info);
    info.pbNonce = iv.data(), info.cbNonce = ULONG(iv.size());
    info.pbAuthData = const_cast<PUCHAR>(data), info.cbAuthData = ULONG(coop::mmo::kHeader);
    info.pbTag = const_cast<PUCHAR>(data + coop::mmo::kHeader + n), info.cbTag = ULONG(coop::mmo::kTag);
    ULONG done = 0;
    // A bad tag answers STATUS_AUTH_TAG_MISMATCH (0xC000A002); any non-zero status drops the datagram.
    if (BCryptDecrypt(key_, const_cast<PUCHAR>(data + coop::mmo::kHeader), ULONG(n), &info, nullptr, 0,
                      reinterpret_cast<PUCHAR>(&out[0]), ULONG(n), &done, 0) != 0 ||
        done != n)
      return false;
    plain = std::move(out);
    return true;
  }

private:
  void drop() {
    if (key_)
      BCryptDestroyKey(key_);
    key_ = nullptr;
  }
  BCRYPT_KEY_HANDLE key_ = nullptr;
};

} // namespace coop::net
