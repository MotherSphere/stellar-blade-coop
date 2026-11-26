// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/auth/login.h's kEndpoint and what glue/auth.h builds from it: host, port, TLS, the added headers, the proxy
// choice, the redirect policy, the job's deadline, the load line and the status word. tools/install.py builds and runs
// this test twice: as a release builds it, then with -DSBO_AUTH_LOCAL as the owner's test build does
// (build/host/online_auth_endpoint_test_SBO_AUTH_LOCAL).
#include "online/auth/login.h"

#include <cassert>
#include <cstdio>
#include <string>

using namespace coop::auth;

int main() {
#ifdef SBO_AUTH_LOCAL
  static_assert(kLocalTest);
  assert(std::string(kEndpoint.host) == "127.0.0.1" && kEndpoint.port == 8787);
  assert(!kEndpoint.tls && kEndpoint.forwarded_proto && !kEndpoint.system_proxy);
  assert(origin(kEndpoint) == "http://127.0.0.1:8787");
  assert(request_headers(kEndpoint, false) == "X-Forwarded-Proto: https\r\n");
  assert(request_headers(kEndpoint, true) == "Content-Type: application/json\r\nX-Forwarded-Proto: https\r\n");
  assert(test_build_line() ==
         "auth: LOCAL TEST BUILD: the SBO sign-in goes to http://127.0.0.1:8787, never to the SBO server");
  assert(status_line(State::ok, 0, 0, 0, "") == "auth=local ok 0 0 0");
  assert(status_line(State::banned, 1, 0, 0, "x") == "auth=local banned 1 0 0 x");
  std::puts("endpoint_test (SBO_AUTH_LOCAL) ok");
#else
  static_assert(!kLocalTest);
  assert(std::string(kEndpoint.host) == "auth.stellarbladeonline.com" && kEndpoint.port == 443);
  assert(kEndpoint.tls && !kEndpoint.forwarded_proto && kEndpoint.system_proxy);
  assert(origin(kEndpoint) == "https://auth.stellarbladeonline.com");
  assert(request_headers(kEndpoint, false).empty());
  assert(request_headers(kEndpoint, true) == "Content-Type: application/json\r\n");
  assert(test_build_line().empty());
  assert(status_line(State::ok, 0, 0, 0, "") == "auth=ok 0 0 0");
  std::puts("endpoint_test ok");
#endif
  // Both builds never follow a redirect: WINHTTP_OPTION_REDIRECT_POLICY_NEVER, 0 in winhttp.h.
  static_assert(kRedirectPolicy == 0);
  // A sign-in or JWKS job starts no read past 60 s.
  static_assert(kJobMs == 60000);
  // origin() names a port only when it is not the scheme's own.
  assert(origin(Endpoint{"a.b", 443, true, false, true}) == "https://a.b");
  assert(origin(Endpoint{"a.b", 80, false, false, true}) == "http://a.b");
  assert(origin(Endpoint{"a.b", 8443, true, false, true}) == "https://a.b:8443");
}
