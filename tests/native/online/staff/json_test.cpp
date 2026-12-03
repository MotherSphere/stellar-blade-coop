// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online.staff's copy of online/auth/json_test.cpp (December 2026). online/staff/json.h: object members, array elements,
// string escapes, the size and depth caps, integers and base64url.
#include "online/staff/json.h"

#include <cassert>
#include <cstdio>

using namespace coop::staff;

int main() {
  std::map<std::string, Value> f;
  assert(fields(R"({"a":"b","n":12,"t":true,"z":null,"o":{"x":[1,2]},"arr":[{"k":"v"}]})", f));
  assert(f["a"].kind == 's' && f["a"].text == "b" && f["n"].kind == 'n' && f["n"].text == "12");
  assert(f["t"].kind == 'l' && f["z"].text == "null" && f["o"].kind == 'o' && f["o"].text == R"({"x":[1,2]})");
  assert(f["arr"].kind == 'a' && f["arr"].text == R"([{"k":"v"}])");
  assert(fields(" {\n\"a\" : \"b\" } ", f) && f["a"].text == "b");
  assert(fields(R"({"s":"q\"b\\s\/n\nté"})", f) && f["s"].text == "q\"b\\s/n\nt\xc3\xa9");
  for (const char *bad : {R"({"s":"\ud83d"})", R"({"a":1,"a":2})", R"({"a":1}x)", R"({"a":"b)", R"({"a":01})",
                          "{\"a\":\"x\x01\"}", "[1]", "", R"({"a":[[[[[[[[[1]]]]]]]]]})"})
    assert(!fields(bad, f));
  assert(!fields("{\"a\":\"" + std::string(kMaxJson, 'x') + "\"}", f));
  int64_t i = 0;
  assert(fields(R"({"a":1.5,"b":-1,"c":1795046400,"d":9223372036854775807,"e":9223372036854775808})", f));
  assert(!integer(f["a"], i) && !integer(f["b"], i) && integer(f["c"], i) && i == 1795046400);
  assert(integer(f["d"], i) && !integer(f["e"], i));
  std::vector<std::string> e;
  assert(elements(R"([{"k":1}, "s", 3])", e) && e.size() == 3 && e[0] == R"({"k":1})" && e[1] == "\"s\"");
  assert(elements("[]", e) && e.empty() && !elements("[1,]", e) && !elements("{}", e));
  std::string o;
  assert(b64url("", o) && o.empty() && b64url("Zg", o) && o == "f" && b64url("Zm8", o) && o == "fo");
  assert(b64url("Zm9v", o) && o == "foo" && b64url("-_8", o) && o == "\xfb\xff");
  for (const char *bad : {"Z", "Zg==", "Zm9v+", "Zm9v/", "Zh", "Zm 9v"})
    assert(!b64url(bad, o));
  std::puts("staff_json_test ok");
}
