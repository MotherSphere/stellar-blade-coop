// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The SBO login's Windows side, for glue/steam.cpp's worker (online/auth/ holds its logic). Each job's requests go
// through WinHTTP on a thread of its own, to online/auth/login.h's kEndpoint only: HTTPS to
// auth.stellarbladeonline.com, or plain HTTP to 127.0.0.1:8787 in the owner's test build. They never follow a redirect
// and read for login.h's kJobMs at most. CNG (bcrypt) checks the ES256 signature of a proof. Windows only. Nothing here
// writes a file or a log line: the Web API ticket, the API token and the proof stay in memory.
// Every Windows fact is from xwin's SDK 10.0.26100 headers: sdk/include/shared/bcrypt.h and sdk/include/um/winhttp.h.
#pragma once

#include <windows.h>
#include <bcrypt.h>
#include <winhttp.h>
#pragma comment(lib, "winhttp.lib") // WinHttp*, for a build that does not link it already.
#pragma comment(lib, "bcrypt.lib")  // BCrypt*, the same.

#include <array>
#include <atomic>
#include <cstdint>
#include <string>
#include <string_view>

#include "online/auth/json.h"  // kMaxJson
#include "online/auth/login.h" // kEndpoint, kLoginPath, kJwksPath, kRedirectPolicy, kJobMs, login_body, request_headers

#ifndef STELLARCOOP_VERSION
#define STELLARCOOP_VERSION "dev"
#endif

namespace coop::net {

// One HTTPS answer. status 0: no answer (no connection, a timeout, a fault or a body over kMaxJson).
struct Http {
  int status = 0;
  std::string body;
};

// coop::auth::Verify on CNG: the ES256 signature (64 bytes, R then S) of input under a P-256 BCRYPT_ECCPUBLIC_BLOB.
// True only when BCryptVerifySignature returns 0 (STATUS_SUCCESS). The two providers open once; the key each call.
inline bool es256_verify(const std::array<uint8_t, 72> &blob, std::string_view input, std::string_view signature) {
  const auto open = [](LPCWSTR id) {
    BCRYPT_ALG_HANDLE alg = nullptr;
    return BCryptOpenAlgorithmProvider(&alg, id, nullptr, 0) == 0 ? alg : nullptr;
  };
  static const BCRYPT_ALG_HANDLE ecdsa = open(BCRYPT_ECDSA_P256_ALGORITHM), // L"ECDSA_P256"
      sha256 = open(BCRYPT_SHA256_ALGORITHM);                              // L"SHA256"
  if (!ecdsa || !sha256 || signature.size() != 64 || input.size() > coop::auth::kMaxJson)
    return false;
  uint8_t hash[32];
  if (BCryptHash(sha256, nullptr, 0, reinterpret_cast<PUCHAR>(const_cast<char *>(input.data())),
                 static_cast<ULONG>(input.size()), hash, sizeof hash) != 0)
    return false;
  BCRYPT_KEY_HANDLE key = nullptr;
  // BCRYPT_ECCPUBLIC_BLOB: L"ECCPUBLICBLOB", whose header holds BCRYPT_ECDSA_PUBLIC_P256_MAGIC 0x31534345.
  if (BCryptImportKeyPair(ecdsa, nullptr, BCRYPT_ECCPUBLIC_BLOB, &key, const_cast<PUCHAR>(blob.data()),
                          static_cast<ULONG>(blob.size()), 0) != 0)
    return false;
  const NTSTATUS status =
      BCryptVerifySignature(key, nullptr, hash, sizeof hash,
                            reinterpret_cast<PUCHAR>(const_cast<char *>(signature.data())), 64, 0);
  BCryptDestroyKey(key);
  return status == 0;
}

// One login's HTTPS work. phase 0 idle, 1 running (the thread owns the strings), 2 done (the worker takes them).
// ticket_hex empty: the JWKS only.
struct Job {
  std::string ticket_hex;
  Http jwks, login;
  std::atomic<int> phase{0};
};

namespace auth_detail {

static_assert(coop::auth::kRedirectPolicy == WINHTTP_OPTION_REDIRECT_POLICY_NEVER, "a job never follows a redirect");

inline std::wstring wide(const char *ascii) {
  return std::wstring(ascii, ascii + std::char_traits<char>::length(ascii));
}

// One request on connection: GET without a body, POST with a JSON body. Its body is read until end_ms (GetTickCount64
// time) at most: a read that starts later ends it with no answer. more: further header lines, each ending in CRLF (the
// realm join's Authorization, glue/realm.h).
inline Http request(HINTERNET connection, const wchar_t *verb, const char *path, const std::string &body,
                    uint64_t end_ms, const std::string &more = std::string()) {
  Http out;
  // WINHTTP_FLAG_SECURE 0x00800000: TLS, 0 plain HTTP; WINHTTP_NO_REFERER and WINHTTP_DEFAULT_ACCEPT_TYPES are NULL.
  HINTERNET r = WinHttpOpenRequest(connection, verb, wide(path).c_str(), nullptr, WINHTTP_NO_REFERER,
                                   WINHTTP_DEFAULT_ACCEPT_TYPES, coop::auth::kEndpoint.tls ? WINHTTP_FLAG_SECURE : 0);
  if (!r)
    return out;
  // A headers length of -1: the text ends at its NUL.
  const std::string extra = coop::auth::request_headers(coop::auth::kEndpoint, !body.empty()) + more;
  const std::wstring headers = wide(extra.c_str());
  DWORD status = 0, size = sizeof status;
  bool ok = WinHttpSendRequest(r, extra.empty() ? WINHTTP_NO_ADDITIONAL_HEADERS : headers.c_str(),
                               extra.empty() ? 0 : DWORD(-1),
                               body.empty() ? WINHTTP_NO_REQUEST_DATA : const_cast<char *>(body.data()),
                               DWORD(body.size()), DWORD(body.size()), 0) &&
            WinHttpReceiveResponse(r, nullptr) &&
            // WINHTTP_QUERY_STATUS_CODE 19 with WINHTTP_QUERY_FLAG_NUMBER 0x20000000: the status as a DWORD.
            WinHttpQueryHeaders(r, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_HEADER_NAME_BY_INDEX,
                                &status, &size, WINHTTP_NO_HEADER_INDEX);
  std::string text;
  while (ok) {
    if (GetTickCount64() >= end_ms) {
      ok = false; // Past the job's kJobMs counts as no answer.
      break;
    }
    DWORD n = 0;
    ok = WinHttpQueryDataAvailable(r, &n);
    if (!ok || !n) // n 0: the body ended.
      break;
    if (text.size() + n > coop::auth::kMaxJson) {
      ok = false; // Over 64 KiB counts as no answer.
      break;
    }
    const size_t at = text.size();
    text.resize(at + n);
    DWORD got = 0;
    ok = WinHttpReadData(r, text.data() + at, n, &got);
    text.resize(at + got);
    if (!got)
      break;
  }
  WinHttpCloseHandle(r);
  if (ok)
    out.status = static_cast<int>(status), out.body = std::move(text);
  return out;
}

// GET kJwksPath, then POST kLoginPath when there is a ticket, on one connection to kEndpoint's host and port. No read
// of a body starts once kJobMs has passed, so the last one ends within the 15 s receive timeout. WinHTTP's own wait
// for the headers comes on top. The POST starts only before kJobMs.
inline void work(Job &job) {
  using coop::auth::kEndpoint;
  const uint64_t end_ms = GetTickCount64() + coop::auth::kJobMs;
  // WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY 4: Windows' proxy settings; WINHTTP_ACCESS_TYPE_NO_PROXY 1: a direct
  // connection. WINHTTP_NO_PROXY_NAME and _BYPASS are NULL.
  HINTERNET session = WinHttpOpen(L"StellarCoop/" STELLARCOOP_VERSION,
                                  kEndpoint.system_proxy ? WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY
                                                         : WINHTTP_ACCESS_TYPE_NO_PROXY,
                                  WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
  if (!session)
    return;
  // WINHTTP_OPTION_REDIRECT_POLICY 88 set on the session holds for its requests: never follow a redirect. When it
  // cannot be set, no request starts. Resolve, connect, send and receive timeouts in ms; the port is an INTERNET_PORT
  // (WORD).
  DWORD redirects = coop::auth::kRedirectPolicy;
  HINTERNET connection =
      WinHttpSetOption(session, WINHTTP_OPTION_REDIRECT_POLICY, &redirects, sizeof redirects) &&
              WinHttpSetTimeouts(session, 10000, 10000, 10000, 15000)
          ? WinHttpConnect(session, wide(kEndpoint.host).c_str(), kEndpoint.port, 0)
          : nullptr;
  if (connection) {
    job.jwks = request(connection, L"GET", coop::auth::kJwksPath, std::string(), end_ms);
    if (!job.ticket_hex.empty() && GetTickCount64() < end_ms)
      job.login =
          request(connection, L"POST", coop::auth::kLoginPath, coop::auth::login_body(job.ticket_hex), end_ms);
    WinHttpCloseHandle(connection);
  }
  WinHttpCloseHandle(session);
}

// Access violations are SEH, which catch(...) never sees under /EHsc: a fault inside WinHTTP ends the job with no
// answer instead of taking the game down. No C++ object lives in this function, as in glue/steam.cpp's guarded().
inline void guarded_work(Job *job) {
  __try {
    work(*job);
  } __except (EXCEPTION_EXECUTE_HANDLER) {
    job->jwks.status = 0;
    job->login.status = 0;
  }
}

inline DWORD WINAPI thread(void *param) {
  Job *job = static_cast<Job *>(param);
  guarded_work(job);
  job->phase.store(2, std::memory_order_release);
  return 0;
}

} // namespace auth_detail

// Runs job on a new thread: phase 1 now, 2 once both answers are in. False when no thread could start (phase 0).
// job must outlive the thread (glue/steam.cpp's are globals).
inline bool start(Job &job) {
  job.jwks = Http{};
  job.login = Http{};
  job.phase.store(1, std::memory_order_relaxed);
  HANDLE t = CreateThread(nullptr, 0, auth_detail::thread, &job, 0, nullptr);
  if (!t) {
    job.phase.store(0, std::memory_order_relaxed);
    return false;
  }
  CloseHandle(t);
  return true;
}

} // namespace coop::net
