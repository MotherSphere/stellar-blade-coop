// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The staff tools' requests (SBO-Server docs/api.md "Staff routes"): the stf claim of the API token, Lua's coop gm
// words turned into one staff route's request (a roster slot of the shared world becomes the SteamID that roster_add
// gave), each answer read into one word and a short message that Lua says in the player's language, one fresh sign-in
// after a 401 (a staff route wants a token at most 15 minutes old), one request at a time. A POST is never sent twice
// on its own: no answer reads "unknown result". The glue posts each request with the token (glue/realm.h). Pure:
// tests/native/online/staff/staff_test.cpp checks it.
#pragma once

#include "online/staff/json.h"

#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <functional>
#include <initializer_list>
#include <map>
#include <string>
#include <string_view>
#include <vector>

namespace coop::staff {

constexpr char kMePath[] = "/v1/staff/me", kPlayersPath[] = "/v1/staff/players/", kActionsPath[] = "/v1/staff/actions",
               kTeleportPath[] = "/v1/staff/teleport";
// A reason of 1 to kMaxWhy bytes (the server takes 1000; Lua's request line holds 2048 bytes, the reason as hex). A
// server message shown at most kMaxMessage bytes, a profile's sanctions kMaxList (ui/text's feed holds 200).
constexpr size_t kMaxWhy = 400, kMaxMessage = 80, kMaxList = 64;

// A word of Lua's line or a server text, safe for one status line: no byte below 0x20 or 0x7f, cut at max bytes
// without splitting a UTF-8 character.
inline std::string tidy(std::string t, size_t max) {
  if (t.size() > max) {
    size_t n = max;
    while (n && (static_cast<unsigned char>(t[n]) & 0xC0) == 0x80)
      --n;
    t.resize(n);
  }
  for (char &c : t)
    if (static_cast<unsigned char>(c) < 0x20 || c == 0x7f)
      c = '?';
  return t;
}

// The stf claim of an API token: "admin", "moderator" or "" (no claim, or a token that does not read). The token is not
// verified here: the claim only shows the staff block and the coop gm words. Every staff route checks her staff row.
inline std::string role_of(std::string_view token) {
  const size_t a = token.find('.'), b = a == std::string_view::npos ? a : token.find('.', a + 1);
  std::string body;
  std::map<std::string, Value> f;
  if (b == std::string_view::npos || !b64url(token.substr(a + 1, b - a - 1), body) || !fields(body, f))
    return std::string();
  const auto it = f.find("stf");
  return it != f.end() && it->second.kind == 's' && (it->second.text == "admin" || it->second.text == "moderator")
             ? it->second.text
             : std::string();
}

// One staff request. what: me, who (a profile), act (POST /v1/staff/actions) or tp (POST /v1/staff/teleport).
struct Call {
  bool post = false;
  std::string path, body, what;
};

namespace staff_detail {
// JSON string of UTF-8 text: " and \ escaped, bytes below 0x20 as \u00XX.
inline std::string quoted(std::string_view t) {
  std::string out = "\"";
  for (char c : t) {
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
  return out + "\"";
}
// Lua's words, split on single spaces.
inline std::vector<std::string> words(std::string_view line) {
  std::vector<std::string> out;
  size_t at = 0;
  while (at <= line.size()) {
    const size_t end = std::min(line.find(' ', at), line.size());
    out.emplace_back(line.substr(at, end - at));
    at = end + 1;
  }
  return out;
}
inline bool whole(const std::string &w, uint64_t lo, uint64_t hi, uint64_t &out, size_t digits = 16) {
  if (w.empty() || w.size() > digits || (w.size() > 1 && w[0] == '0'))
    return false;
  uint64_t n = 0;
  for (char c : w) {
    if (c < '0' || c > '9')
      return false;
    n = n * 10 + uint64_t(c - '0');
  }
  out = n;
  return n >= lo && n <= hi;
}
// A reason as Lua sends it: its UTF-8 bytes as lowercase hex, 1 to kMaxWhy bytes, no control byte, no space at an end.
inline bool why_of(const std::string &hex, std::string &out) {
  out.clear();
  if (hex.empty() || hex.size() % 2 || hex.size() > 2 * kMaxWhy)
    return false;
  for (size_t i = 0; i < hex.size(); i += 2) {
    const auto digit = [](char c) { return c >= '0' && c <= '9' ? c - '0' : c >= 'a' && c <= 'f' ? c - 'a' + 10 : -1; };
    const int hi = digit(hex[i]), lo = digit(hex[i + 1]);
    if (hi < 0 || lo < 0)
      return false;
    const char c = char(hi << 4 | lo);
    if (static_cast<unsigned char>(c) < 0x20 || c == 0x7f)
      return false;
    out += c;
  }
  return out.front() != ' ' && out.back() != ' ';
}
// A rule number such as 4.2 (the server's: 1 to 3 digits, at most 3 parts).
inline bool rule(const std::string &w) {
  size_t parts = 1, digits = 0;
  for (char c : w) {
    if (c == '.') {
      if (!digits || ++parts > 3)
        return false;
      digits = 0;
    } else if (c >= '0' && c <= '9') {
      if (++digits > 3)
        return false;
    } else {
      return false;
    }
  }
  return digits > 0;
}
// A word of the weather: 1 to 16 of a to z and 0 to 9.
inline bool word(const std::string &w) {
  if (w.empty() || w.size() > 16)
    return false;
  for (char c : w)
    if (!((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')))
      return false;
  return true;
}
inline bool one_of(const std::string &w, std::initializer_list<const char *> list) {
  for (const char *k : list)
    if (w == k)
      return true;
  return false;
}
// A JSON number of the answer that is a whole number within lo to hi (no fraction, no exponent).
inline bool integer(const std::map<std::string, Value> &f, const char *key, int64_t lo, int64_t hi, int64_t &out) {
  const auto it = f.find(key);
  if (it == f.end() || it->second.kind != 'n' || it->second.text.empty() || it->second.text.size() > 11)
    return false;
  const std::string &t = it->second.text;
  int64_t n = 0;
  for (size_t i = t[0] == '-'; i < t.size(); ++i) {
    if (t[i] < '0' || t[i] > '9')
      return false;
    n = n * 10 + (t[i] - '0');
  }
  if (t[0] == '-' && (t.size() == 1 || !n))
    return false;
  out = t[0] == '-' ? -n : n;
  return out >= lo && out <= hi;
}
} // namespace staff_detail

// Lua's coop gm words as one request. who(slot): the SteamID in that roster slot of her channel, 0 for none.
//   me
//   who <slot>
//   kick <slot> <why>                     name_reset <slot> <why>
//   warn|note <slot> <rule> <why>         mute <slot> 24h|7d <rule> <why>
//   ban <slot> 24h|3d|7d|30d|permanent <rule> <why>
//   unban <sanction id> <why>             weather_end <override id> <why>
//   weather <region> <kind> <minutes 1-360> <peak 0-100, 0 for none> <why>
//   tp <slot>|<steamid of 17 digits>       (G7: the staff's teleport to a player)
// <why>: the reason's bytes as lowercase hex. "" when out is set, else why not: usage, slot (no player in that slot)
// or reason.
inline std::string build(std::string_view line, const std::function<uint64_t(int)> &who, Call &out) {
  using namespace staff_detail;
  out = Call{};
  const std::vector<std::string> w = words(line);
  const std::string &verb = w[0];
  const size_t n = w.size();
  uint64_t number = 0, slot = 0;
  std::string why;
  if (verb == "me" && n == 1) {
    out.path = kMePath, out.what = "me";
    return "";
  }
  // The slot's SteamID; "slot" when the slot holds none.
  const auto target = [&](const std::string &word, std::string &id) {
    if (!whole(word, 0, 255, slot))
      return std::string("usage");
    const uint64_t steamid = who ? who(int(slot)) : 0;
    if (!steamid)
      return std::string("slot");
    id = std::to_string(steamid);
    return std::string();
  };
  std::string id, body;
  if (verb == "who" && n == 2) {
    if (std::string bad = target(w[1], id); !bad.empty())
      return bad;
    out.path = kPlayersPath + id, out.what = "who";
    return "";
  }
  if (verb == "tp" && n == 2) {
    uint64_t steamid = 0;
    if (w[1].size() == 17) {
      if (!whole(w[1], 1, UINT64_MAX, steamid, 17))
        return "usage";
      id = w[1];
    } else if (std::string bad = target(w[1], id); !bad.empty()) {
      return bad;
    }
    out.post = true, out.path = kTeleportPath, out.body = "{\"target\":\"" + id + "\"}", out.what = "tp";
    return "";
  }
  const bool slotted = one_of(verb, {"kick", "name_reset", "warn", "note", "mute", "ban"});
  const size_t want = verb == "kick" || verb == "name_reset" || verb == "unban" || verb == "weather_end" ? 3
                      : verb == "warn" || verb == "note"                                                ? 4
                      : verb == "mute" || verb == "ban"                                                 ? 5
                      : verb == "weather"                                                               ? 6
                                                                                                        : 0;
  if (!want || n != want)
    return "usage";
  if (!why_of(w[n - 1], why))
    return "reason";
  if (slotted)
    if (std::string bad = target(w[1], id); !bad.empty())
      return bad;
  const std::string reason = ",\"why\":" + quoted(why) + "}";
  if (verb == "kick" || verb == "name_reset") {
    body = "{\"action\":\"" + verb + "\",\"target\":\"" + id + "\"" + reason;
  } else if (verb == "warn" || verb == "note") {
    if (!rule(w[2]))
      return "usage";
    body = "{\"action\":\"" + verb + "\",\"target\":\"" + id + "\",\"rule\":\"" + w[2] + "\"" + reason;
  } else if (verb == "mute" || verb == "ban") {
    const bool ok = verb == "mute" ? one_of(w[2], {"24h", "7d"}) : one_of(w[2], {"24h", "3d", "7d", "30d", "permanent"});
    if (!ok || !rule(w[3]))
      return "usage";
    body = "{\"action\":\"" + verb + "\",\"target\":\"" + id + "\",\"duration\":\"" + w[2] + "\",\"rule\":\"" + w[3] +
           "\"" + reason;
  } else if (verb == "unban" || verb == "weather_end") {
    if (!whole(w[1], 1, (uint64_t(1) << 53) - 1, number))
      return "usage";
    body = "{\"action\":\"" + verb + "\",\"" + (verb == "unban" ? "sanction" : "id") + "\":" + w[1] + reason;
  } else { // weather
    uint64_t minutes = 0, peak = 0;
    if (!word(w[1]) || !word(w[2]) || !whole(w[3], 1, 360, minutes) || !whole(w[4], 0, 100, peak))
      return "usage";
    body = "{\"action\":\"weather_force\",\"region\":\"" + w[1] + "\",\"kind\":\"" + w[2] + "\",\"minutes\":" + w[3] +
           (peak ? ",\"peak\":" + w[4] : std::string()) + reason;
  }
  out.post = true, out.path = kActionsPath, out.body = std::move(body), out.what = "act";
  return "";
}

// An answer read: word (me, profile, done, refused, world, unknown, rate_limited, bad_request, not_staff,
// unreachable; for tp also tp, absent, no_seat, no_place, elsewhere, move) and its message (the role, a profile as
// name TAB sanctions, the server's lines or message; tp: <map hex8> <x> <y> <z> <yaw> <1 moved, else 0> <the target's
// channel>; elsewhere: <region hex8> <channel>; move: the relay's why), cleaned.
struct Result {
  std::string word, message;
};

inline Result read(const Call &c, int status, std::string_view body) {
  std::map<std::string, Value> f;
  const bool json = fields(body, f);
  const auto text = [&f](const char *key) {
    const auto it = f.find(key);
    return it != f.end() && it->second.kind == 's' ? it->second.text : std::string();
  };
  const std::string error = json ? text("error") : std::string();
  if (status == 200 && json && c.what == "me")
    return {"me", tidy(text("role"), 16)};
  if (status == 200 && json && c.what == "who") {
    // name.name, or # and the last 4 digits of her SteamID; then each sanction in force: scope #id to its end.
    std::string name, list;
    std::map<std::string, Value> n;
    if (f.count("name") && f["name"].kind == 'o' && fields(f["name"].text, n) && n.count("name") &&
        n["name"].kind == 's')
      name = n["name"].text;
    if (name.empty())
      name = "#" + c.path.substr(c.path.size() >= 4 ? c.path.size() - 4 : 0);
    std::vector<std::string> items;
    if (f.count("sanctions") && f["sanctions"].kind == 'a' && elements(f["sanctions"].text, items))
      for (const std::string &item : items) {
        std::map<std::string, Value> s;
        if (!fields(item, s) || !s.count("state") || s["state"].text != "in force")
          continue;
        list += (list.empty() ? "" : ", ") + (s.count("scope") ? s["scope"].text : std::string("?")) + " #" +
                (s.count("id") ? s["id"].text : std::string("?")) +
                (s.count("ends_utc") ? " " + s["ends_utc"].text : std::string());
      }
    return {"profile", tidy(name, 48) + "\t" + tidy(list, kMaxList)};
  }
  if (status == 200 && json && c.what == "act") {
    // Each line sbo-admin printed but its log head (a ban prints the relay's kick line after it), joined with "; ".
    std::vector<std::string> lines;
    std::string said;
    if (f.count("lines") && f["lines"].kind == 'a' && elements(f["lines"].text, lines))
      for (const std::string &line : lines) {
        std::map<std::string, Value> one; // Each element is a JSON string: read through a one-member object.
        if (fields("{\"l\":" + line + "}", one) && one["l"].kind == 's' && one["l"].text.rfind("log head ", 0) != 0)
          said += (said.empty() ? "" : "; ") + one["l"].text;
      }
    return {"done", tidy(said.empty() ? std::string("ok") : said, kMaxMessage)};
  }
  if (c.what == "tp") {
    using staff_detail::integer;
    int64_t map = 0, x = 0, y = 0, z = 0, yaw = 0, channel = 0;
    char hex[16];
    const auto moved = f.find("moved");
    if (status == 200 && json && integer(f, "map", 0, UINT32_MAX, map) && integer(f, "x", INT32_MIN, INT32_MAX, x) &&
        integer(f, "y", INT32_MIN, INT32_MAX, y) && integer(f, "z", INT32_MIN, INT32_MAX, z) &&
        integer(f, "yaw", 0, 359, yaw) && integer(f, "channel", 0, 65535, channel) && moved != f.end() &&
        moved->second.kind == 'l' && moved->second.text != "null") {
      std::snprintf(hex, sizeof hex, "%08x", unsigned(map));
      return {"tp", std::string(hex) + " " + std::to_string(x) + " " + std::to_string(y) + " " + std::to_string(z) +
                        " " + std::to_string(yaw) + (moved->second.text == "true" ? " 1 " : " 0 ") +
                        std::to_string(channel)};
    }
    if (status == 404 && error == "absent")
      return {"absent", ""};
    if (status == 409 && (error == "no_seat" || error == "no_place"))
      return {error, ""};
    if (status == 409 && error == "elsewhere" && integer(f, "region", 0, UINT32_MAX, map) &&
        integer(f, "channel", 0, 65535, channel)) {
      std::snprintf(hex, sizeof hex, "%08x", unsigned(map));
      return {"elsewhere", std::string(hex) + " " + std::to_string(channel)};
    }
    if (status == 409 && error == "move" &&
        staff_detail::one_of(text("why"), {"group", "not_host", "no_channel", "cooldown", "busy", "full"}))
      return {"move", text("why")};
  }
  if (status == 403 && error == "not_staff")
    return {"not_staff", ""};
  if (status == 403 || status == 401)
    return {"refused", tidy(error == "refused" ? text("message") : error, kMaxMessage)};
  if (status == 400 || status == 404)
    return {"bad_request", ""};
  if (status == 429)
    return {"rate_limited", ""};
  if (status == 503 && error == "world_unreachable")
    return {"world", tidy(text("message"), kMaxMessage)};
  if (status == 0 && c.post)
    return {"unknown", ""}; // A POST that got no answer may have gone through: never sent again on its own.
  return {"unreachable", ""};
}

// The staff requests between Lua and the glue: one at a time, a 401 answered by one fresh sign-in and the same request
// once more, each result kept as a counted note for the status line.
class Desk {
public:
  // Lua's coop gm words with her role now (the token's stf claim) and the roster's slots. The log line. A refusal
  // here is a note too: not_staff, busy, usage, slot (with its number) or reason.
  std::string ask(std::string_view line, const std::string &role, const std::function<uint64_t(int)> &who) {
    if (role.empty())
      return note("not_staff", ""), "gm refused: not staff";
    if (call_)
      return note("busy", ""), "gm refused: a staff request runs";
    Call c;
    if (const std::string bad = build(line, who, c); !bad.empty()) {
      const std::vector<std::string> w = staff_detail::words(line);
      note(bad, bad == "slot" && w.size() > 1 ? tidy(w[1], 4) : std::string());
      return "gm refused: " + bad;
    }
    call_ = true, posting_ = false, retried_ = false, now_ = std::move(c);
    return "gm " + now_.what + " asked";
  }
  bool due() const { return call_ && !posting_; }
  const Call &next() {
    posting_ = true;
    return now_;
  }
  // The answer to the request posted (status 0: no answer); ignored when none was posted. True for a first 401: the
  // glue drops the token, signs in again and the same request waits for the new token.
  bool answer(int status, std::string_view body) {
    if (!call_ || !posting_)
      return false;
    posting_ = false;
    if (status == 401 && !retried_) {
      retried_ = true;
      return true;
    }
    const Result r = read(now_, status, body);
    if (r.word == "me")
      role_ = r.message;
    call_ = false;
    note(r.word, r.message);
    return false;
  }
  // The sign-in a waiting request needs failed: unreachable.
  void drop() {
    if (call_ && !posting_)
      call_ = false, note("unreachable", "");
  }
  // gm=<role or -> note=<n>:<word> msg=<hex or -> busy=<0|1>. role: the token's claim now. No line end.
  std::string status_line(const std::string &role) const {
    static const char kDigits[] = "0123456789abcdef";
    std::string hex;
    for (unsigned char c : msg_)
      hex += kDigits[c >> 4], hex += kDigits[c & 15];
    return "gm=" + (role.empty() ? std::string("-") : role) + " note=" + std::to_string(note_) + ":" +
           (word_.empty() ? "-" : word_) + " msg=" + (hex.empty() ? "-" : hex) + " busy=" + (call_ ? "1" : "0");
  }
  // A refusal decided outside the desk (the glue: not staff once the sign-in came, unreachable when it failed).
  void refuse(const std::string &word) { note(word, ""); }
  // The role the server named at the last coop gm (me), "" before one.
  const std::string &role_seen() const { return role_; }

private:
  void note(const std::string &word, const std::string &message) { ++note_, word_ = word, msg_ = message; }

  bool call_ = false, posting_ = false, retried_ = false;
  Call now_;
  uint64_t note_ = 0;
  std::string word_, msg_, role_;
};

} // namespace coop::staff
