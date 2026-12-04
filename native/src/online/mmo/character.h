// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Her stored character, the one other players see her as (SBO-Server docs/api.md, GET and PUT /v1/me/character):
// read after the sign-in and set by the character creator, with the API token of the SBO sign-in. The server holds an
// id ("eve" or a roster id), never an asset path. Each answer becomes one word Lua reads from the chr= line. A 401 asks
// one fresh sign-in, then the same call once more, as name.h does. The glue posts each call (glue/realm.h). Pure:
// tests/native/online/mmo/character_test.cpp checks it.
#pragma once

#include "online/mmo/json.h"

#include <cstdint>
#include <map>
#include <string>
#include <string_view>

namespace coop::mmo {

constexpr char kCharacterPath[] = "/v1/me/character";
constexpr size_t kMaxCharacterBytes = 32; // The server's id CHECK: 1 to 32 bytes of a-z, 0-9 and _.

// Whether id is a character id the server can hold.
inline bool character_id(std::string_view id) {
  if (id.empty() || id.size() > kMaxCharacterBytes)
    return false;
  for (char c : id)
    if (!((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_'))
      return false;
  return true;
}

// The PUT body: {"character":"<id>"}. Ids need no JSON escape (character_id()).
inline std::string character_body(std::string_view id) { return "{\"character\":\"" + std::string(id) + "\"}"; }

class Chooser {
public:
  // The call the glue posts: a GET when put is false.
  struct Call {
    bool put = false;
    std::string body;
  };

  // realm character: her stored character. False while another call runs.
  bool show() { return start(std::string()); }
  // realm character <id>: the change. False while another call runs or for an id the server cannot hold.
  bool set(std::string id) { return character_id(id) && start(std::move(id)); }
  // A call waits for the glue: wants the token.
  bool due() const { return busy_ && !posting_; }
  // The call to post now. The glue sends its answer to answer().
  Call next() {
    posting_ = true;
    return want_.empty() ? Call{} : Call{true, character_body(want_)};
  }
  // The answer to the call posted (status 0: no answer); ignored when none was posted. True when it was a 401 for the
  // first time: the glue drops the token, signs in again and the call waits for the new token.
  bool answer(int status, std::string_view body) {
    if (!posting_)
      return false; // No call posted: nothing to answer.
    posting_ = false;
    if (status == 401 && !retried_) {
      retried_ = true;
      return true;
    }
    std::map<std::string, Value> f;
    const bool json = fields(body, f);
    const auto at = [&f](const char *key) {
      const auto it = f.find(key);
      return it == f.end() ? Value{} : it->second;
    };
    const Value chr = at("character"), error = at("error");
    if (status == 200 && json && want_.empty() && chr.kind == 'l' && chr.text == "null") {
      state_ = "none", id_.clear();
      return finish("shown");
    }
    if (status == 200 && json && chr.kind == 's' && character_id(chr.text)) {
      state_ = "set", id_ = chr.text;
      return finish(want_.empty() ? "shown" : "set");
    }
    if (status == 400)
      return finish(error.kind == 's' && error.text == "character_unknown" ? "character_unknown" : "bad_request");
    if (status == 429)
      return finish("rate_limited");
    if (status == 401)
      return finish("refused"); // A second 401.
    return finish("unreachable"); // No answer, a 404 from a server without the route, a 5xx or an answer not read.
  }
  // A call that waits for a token which will not come (the sign-in failed): ended as unreachable.
  void drop() {
    if (busy_ && !posting_)
      finish("unreachable");
  }
  // The log line of an answer's status: a 404 is named, since an older server lacks the route.
  static std::string log_line(int status) {
    if (!status)
      return "realm character: no answer";
    return "realm character: http " + std::to_string(status) +
           (status == 404 ? ", the server has no character route: unreachable" : "");
  }

  // chr=<state> id=<id> note=<n>:<word> busy=<0|1>: state none (never picked), set or - (not asked yet); id the stored
  // id or -; the note's count and word (shown, set, character_unknown, bad_request, rate_limited, refused,
  // unreachable). The count lets Lua take each answer once, as on the name= line. No line end.
  std::string status_line() const {
    return "chr=" + state_ + " id=" + (id_.empty() ? "-" : id_) + " note=" + std::to_string(note_) + ":" +
           (word_.empty() ? "-" : word_) + " busy=" + (busy_ ? "1" : "0");
  }

private:
  bool start(std::string id) {
    if (busy_)
      return false;
    busy_ = true, want_ = std::move(id), retried_ = false;
    return true;
  }
  bool finish(const char *word) {
    ++note_, word_ = word, busy_ = false, want_.clear();
    return false;
  }

  bool busy_ = false, posting_ = false, retried_ = false;
  std::string want_, id_, state_ = "-", word_; // want_: the id a PUT sends, empty for a GET.
  uint64_t note_ = 0;
};

} // namespace coop::mmo
