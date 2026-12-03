// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online.staff's copy of online/auth/json.h (December 2026), for the staff routes' answers: online.auth owns its own;
// a fix here does not reach it.
// The small JSON reader (RFC 8259) and base64url (RFC 4648 section 5) of the SBO login: the server's answers, its
// JWKS and the proofs' parts. Objects give their members, arrays their elements; a nested value stays as its source
// text for a later call. tests/native/online/staff/json_test.cpp checks it.
#pragma once

#include <cstddef>
#include <cstdint>
#include <map>
#include <string>
#include <string_view>
#include <vector>

namespace coop::staff {

constexpr size_t kMaxJson = 65536; // The largest answer the login reads; bigger counts as no answer.

// kind 's' a string, decoded; 'n' a number, 'a' an array, 'o' an object, 'l' true, false or null, each as its
// source text.
struct Value {
  char kind = 0;
  std::string text;
};

namespace json_detail {

struct Reader {
  static constexpr int kMaxDepth = 8; // Keeps the recursion short on junk.
  std::string_view s;
  size_t p = 0;

  void ws() {
    while (p < s.size() && (s[p] == ' ' || s[p] == '\t' || s[p] == '\n' || s[p] == '\r'))
      ++p;
  }
  bool eat(char c) {
    ws();
    if (p < s.size() && s[p] == c)
      return ++p, true;
    return false;
  }
  bool digits() {
    size_t from = p;
    while (p < s.size() && s[p] >= '0' && s[p] <= '9')
      ++p;
    return p > from;
  }
  bool number() {
    if (s[p] == '-')
      ++p;
    if (p < s.size() && s[p] == '0')
      ++p;
    else if (!digits())
      return false;
    if (p < s.size() && s[p] == '.' && (++p, !digits()))
      return false;
    if (p < s.size() && (s[p] == 'e' || s[p] == 'E')) {
      ++p;
      if (p < s.size() && (s[p] == '+' || s[p] == '-'))
        ++p;
      if (!digits())
        return false;
    }
    return true;
  }
  bool literal() {
    for (std::string_view word : {"true", "false", "null"})
      if (s.substr(p, word.size()) == word)
        return p += word.size(), true;
    return false;
  }
  // At the opening quote. Escapes \" \\ \/ \b \f \n \r \t and \uXXXX (as UTF-8, no surrogate).
  bool string(std::string &out) {
    out.clear();
    ++p;
    while (p < s.size()) {
      unsigned char c = s[p++];
      if (c == '"')
        return true;
      if (c < 0x20)
        return false;
      if (c != '\\') {
        out += char(c);
        continue;
      }
      if (p >= s.size())
        return false;
      switch (char e = s[p++]) {
      case '"': case '\\': case '/': out += e; break;
      case 'b': out += '\b'; break;
      case 'f': out += '\f'; break;
      case 'n': out += '\n'; break;
      case 'r': out += '\r'; break;
      case 't': out += '\t'; break;
      case 'u': {
        if (s.size() - p < 4)
          return false;
        uint32_t cp = 0;
        for (int i = 0; i < 4; ++i) {
          char h = s[p++];
          int v = h >= '0' && h <= '9'   ? h - '0'
                  : h >= 'a' && h <= 'f' ? h - 'a' + 10
                  : h >= 'A' && h <= 'F' ? h - 'A' + 10
                                         : -1;
          if (v < 0)
            return false;
          cp = cp << 4 | uint32_t(v);
        }
        if (cp >= 0xD800 && cp <= 0xDFFF)
          return false;
        if (cp < 0x80)
          out += char(cp);
        else if (cp < 0x800)
          out += char(0xC0 | cp >> 6), out += char(0x80 | (cp & 0x3F));
        else
          out += char(0xE0 | cp >> 12), out += char(0x80 | (cp >> 6 & 0x3F)), out += char(0x80 | (cp & 0x3F));
        break;
      }
      default: return false;
      }
    }
    return false;
  }
  // depth is the depth of the container that holds this value; the outer one is 1.
  bool value(int depth, Value &out) {
    ws();
    if (p >= s.size())
      return false;
    size_t from = p;
    char c = s[p];
    bool ok;
    if (c == '"')
      return out.kind = 's', string(out.text);
    if (c == '{' || c == '[') {
      if (depth >= kMaxDepth)
        return false;
      std::map<std::string, Value> members;
      std::vector<std::string> items;
      ok = c == '{' ? object(depth + 1, members) : array(depth + 1, items);
      out.kind = c == '{' ? 'o' : 'a';
    } else if (c == '-' || (c >= '0' && c <= '9')) {
      ok = number(), out.kind = 'n';
    } else {
      ok = literal(), out.kind = 'l';
    }
    if (ok)
      out.text = std::string(s.substr(from, p - from));
    return ok;
  }
  bool object(int depth, std::map<std::string, Value> &out) {
    if (!eat('{'))
      return false;
    if (eat('}'))
      return true;
    do {
      ws();
      std::string key;
      Value v;
      if (p >= s.size() || s[p] != '"' || !string(key) || !eat(':') || !value(depth, v))
        return false;
      if (!out.emplace(std::move(key), std::move(v)).second)
        return false; // A duplicate key.
    } while (eat(','));
    return eat('}');
  }
  bool array(int depth, std::vector<std::string> &out) {
    if (!eat('['))
      return false;
    if (eat(']'))
      return true;
    do {
      ws();
      size_t from = p;
      Value v;
      if (!value(depth, v))
        return false;
      out.emplace_back(s.substr(from, p - from));
    } while (eat(','));
    return eat(']');
  }
  bool end() {
    ws();
    return p == s.size();
  }
};

} // namespace json_detail

// One object, at most kMaxJson bytes, 8 levels deep. False on a syntax error, a duplicate key, a raw control byte in
// a string or text after the object.
inline bool fields(std::string_view json, std::map<std::string, Value> &out) {
  out.clear();
  json_detail::Reader r{json};
  return json.size() <= kMaxJson && r.object(1, out) && r.end();
}

// One array, each element as its source text.
inline bool elements(std::string_view json, std::vector<std::string> &out) {
  out.clear();
  json_detail::Reader r{json};
  return json.size() <= kMaxJson && r.array(1, out) && r.end();
}

// RFC 4648 section 5, no padding. False on '=', a byte outside the alphabet, a length of 4n+1 or non-zero spare bits.
inline bool b64url(std::string_view in, std::string &out) {
  out.clear();
  if (in.size() % 4 == 1)
    return false;
  uint32_t acc = 0;
  int bits = 0;
  for (char c : in) {
    int v = c >= 'A' && c <= 'Z' ? c - 'A' : c >= 'a' && c <= 'z' ? c - 'a' + 26 : c >= '0' && c <= '9' ? c - '0' + 52
          : c == '-' ? 62 : c == '_' ? 63 : -1;
    if (v < 0)
      return false;
    acc = acc << 6 | uint32_t(v);
    bits += 6;
    if (bits >= 8) {
      bits -= 8;
      out += char(acc >> bits & 0xFF);
      acc &= (1u << bits) - 1;
    }
  }
  return acc == 0; // Only the spare bits are left.
}

// A number made of digits only, no leading zero, at most 2^63-1.
inline bool integer(const Value &v, int64_t &out) {
  const std::string &t = v.text;
  if (v.kind != 'n' || t.empty() || t.size() > 19 || (t.size() > 1 && t[0] == '0'))
    return false;
  uint64_t n = 0;
  for (char c : t) {
    if (c < '0' || c > '9')
      return false;
    n = n * 10 + uint64_t(c - '0');
  }
  if (n > uint64_t(INT64_MAX))
    return false;
  out = int64_t(n);
  return true;
}

} // namespace coop::staff
