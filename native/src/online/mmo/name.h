// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Her SBO name, the name other players see in the shared world (SBO-Server docs/api.md "SBO names"): GET and PUT
// /v1/me/name with the API token of the SBO sign-in. coop name shows it (GET). coop name <pseudo> checks the name
// first (PUT with "check":true, nothing stored), then sets it (PUT). The creator's Identity tab checks a name alone
// (check(), the word free when no one holds it). Every answer of api.md's table becomes one word
// that Lua says in the player's language. A 401 asks one fresh sign-in, then the same call once more. The glue posts
// each call (glue/realm.h). Pure: tests/native/online/mmo/name_test.cpp checks it.
#pragma once

#include "link/protocol.h" // clean
#include "online/mmo/json.h"

#include <cstdint>
#include <cstdio>
#include <initializer_list>
#include <map>
#include <string>
#include <string_view>

namespace coop::mmo {

constexpr char kNamePath[] = "/v1/me/name";
constexpr size_t kMaxNameBytes = 48; // api.md: at most 48 bytes of UTF-8, the relay's name limit.

// The PUT body: {"name":"..."}, with ,"check":true for a check. The name is JSON-escaped: " and \ get a backslash,
// bytes below 0x20 become \u00XX. The server checks the rest.
inline std::string name_body(std::string_view name, bool check) {
  std::string out = "{\"name\":\"";
  for (char c : name) {
    if (c == '"' || c == '\\') {
      out += '\\', out += c;
    } else if (static_cast<unsigned char>(c) < 0x20) {
      char esc[7];
      std::snprintf(esc, sizeof esc, "\\u%04x", unsigned(static_cast<unsigned char>(c)));
      out += esc;
    } else {
      out += c;
    }
  }
  return out + (check ? "\",\"check\":true}" : "\"}");
}

// Bytes as lowercase hex, "-" for none: names reach Lua this way, spaces and any script included.
inline std::string hex_of(std::string_view bytes) {
  static const char kDigits[] = "0123456789abcdef";
  if (bytes.empty())
    return "-";
  std::string out;
  for (unsigned char c : bytes)
    out += kDigits[c >> 4], out += kDigits[c & 15];
  return out;
}

class Namer {
public:
  // The call the glue posts: a GET when put is false.
  struct Call {
    bool put = false;
    std::string body;
  };

  // coop name: her name and state from the server. False while another call runs.
  bool show() { return start(Step::show, std::string()); }
  // coop name <pseudo>: a check, then the change. False while another call runs.
  bool set(std::string name) { return start(Step::check, std::move(name)); }
  // A check alone: free when the change would go through, else the refusal's word. False while another call runs.
  bool check(std::string name) { return start(Step::check_only, std::move(name)); }
  // A call waits for the glue: wants the token.
  bool due() const { return step_ != Step::none && !posting_; }
  // The call to post now. The glue sends its answer to answer().
  Call next() {
    posting_ = true;
    return step_ == Step::show ? Call{} : Call{true, name_body(want_, step_ != Step::set)};
  }
  // The answer to the call posted (status 0: no answer); ignored when none was posted. True when it was a 401 for the first time: the glue drops the
  // token, signs in again and the call waits for the new token.
  bool answer(int status, std::string_view body) {
    if (!posting_)
      return false; // No call posted: nothing to answer.
    posting_ = false;
    std::map<std::string, Value> f;
    const bool json = fields(body, f);
    std::string error;
    if (json)
      text(f, "error", error);
    if (status == 401 && !retried_) {
      retried_ = true;
      return true;
    }
    if (status == 200 && json && step_ == Step::show) {
      std::string state;
      int64_t next = 0;
      const auto n = f.find("name");
      name_ = n != f.end() && n->second.kind == 's' ? clean(n->second.text, kMaxNameBytes) : std::string();
      if (text(f, "state", state))
        state_ = word_of(state, {"none", "set", "reset", "sanctioned"});
      if (f.count("next_at") && integer(f["next_at"], next) && next >= 0)
        next_ = next;
      return finish("shown");
    }
    if (status == 200 && json && step_ == Step::check_only && f.count("free") && f["free"].text == "true")
      return finish("free");
    if (status == 200 && json && step_ == Step::check && f.count("free") && f["free"].text == "true") {
      step_ = Step::set; // Free: the change itself next.
      return false;
    }
    if (status == 200 && json && step_ == Step::set) {
      std::string set;
      name_ = text(f, "name", set) ? clean(set, kMaxNameBytes) : clean(want_, kMaxNameBytes);
      state_ = "set", set_ = true;
      return finish("set");
    }
    if (status == 400 && error == "name_invalid") {
      std::string why;
      text(f, "why", why);
      why_ = word_of(why, {"length", "chars", "mixed_scripts", "digits", "separators"});
      return finish("name_invalid");
    }
    if ((status == 403 || status == 409) &&
        (error == "name_reserved" || error == "name_blocked" || error == "name_sanction" || error == "name_taken"))
      return finish(error.c_str());
    if (status == 429 && error == "too_soon") {
      int64_t until = 0;
      if (f.count("until") && integer(f["until"], until) && until > 0)
        until_ = until;
      return finish("too_soon");
    }
    if (status == 429)
      return finish("rate_limited");
    if (status == 400 || status == 401)
      return finish("refused"); // bad_request, or a second 401.
    return finish("unreachable");
  }
  // A call that waits for a token which will not come (the sign-in failed): ended as unreachable.
  void drop() {
    if (step_ != Step::none && !posting_)
      finish("unreachable");
  }
  // True once after a change went through: the realm closed by name_required joins again (Realm::named()).
  bool take_set() {
    const bool s = set_;
    set_ = false;
    return s;
  }

  // name=<state> shown=<hex> next=<unix s> note=<n>:<word> why=<word> until=<unix s> busy=<0|1>: state none, set,
  // reset, sanctioned or - (not asked yet); shown her name as hex or -; the note's count and word (shown, set, free,
  // name_invalid with why, name_reserved, name_blocked, name_sanction, name_taken, too_soon with until, rate_limited,
  // refused, unreachable). No line end.
  std::string status_line() const {
    return "name=" + state_ + " shown=" + hex_of(name_) + " next=" + std::to_string(next_) +
           " note=" + std::to_string(note_) + ":" + (word_.empty() ? "-" : word_) + " why=" + why_ +
           " until=" + std::to_string(until_) + " busy=" + (step_ != Step::none ? "1" : "0");
  }

private:
  enum class Step : uint8_t { none, show, check, set, check_only };
  static bool text(const std::map<std::string, Value> &f, const char *key, std::string &out) {
    const auto it = f.find(key);
    if (it == f.end() || it->second.kind != 's')
      return false;
    out = it->second.text;
    return true;
  }
  // A server word kept only when it is one of ours: it reaches the status line.
  static std::string word_of(const std::string &w, std::initializer_list<const char *> words) {
    for (const char *k : words)
      if (w == k)
        return w;
    return "-";
  }
  bool start(Step s, std::string name) {
    if (step_ != Step::none)
      return false;
    step_ = s, want_ = std::move(name), retried_ = false;
    return true;
  }
  bool finish(const char *word) {
    ++note_, word_ = word, step_ = Step::none, want_.clear();
    if (word_ != "name_invalid")
      why_ = "-";
    return false;
  }

  Step step_ = Step::none;
  bool posting_ = false, retried_ = false, set_ = false;
  std::string want_, name_, state_ = "-", word_, why_ = "-";
  int64_t next_ = 0, until_ = 0;
  uint64_t note_ = 0;
};

} // namespace coop::mmo
