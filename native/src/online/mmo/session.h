// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// One realm session, the game's side, between a 200 join answer and its end (relay.md "Timings"): hello every 500 ms
// until the welcome, at most 10; then presence 10 a second, ping every 2 s and an ack within 100 ms of a rel; the
// reliable layer's receiving half, delivering numbers in order only; the roster of the channel; mid and far sets
// counted, never drawn (milestone 1); chat and notices as log lines; the world lines of wire 2 for the weather; the
// clock sample of the lowest rtt of the last 8 pongs; bye three times on leave; its end on 10 hellos with no
// welcome, 15 s of silence or a bye from the relay. The look (DESIGN 6.2 of the character creator): hello and presence
// carry the kept one; a change after the first hello queues a profile. The reliable layer's sending half (relay.md
// "Reliable layer"): numbers from 0, at most 64 in flight, every one resent after 500 ms with the wait doubled, the
// wait back to 500 ms at an ack that frees one, bye lost after the fifth send waited 8 s. It gets opened plaintexts
// and gives plaintexts: the glue seals and opens (glue/realm.h). Pure: tests/native/online/mmo/session_test.cpp checks
// it.
#pragma once

#include "link/protocol.h" // clean
#include "online/mmo/wire.h"

#include <array>
#include <cstdint>
#include <deque>
#include <map>
#include <string>
#include <vector>

namespace coop::mmo {

constexpr uint64_t kHelloMs = 500, kPresenceMs = 100, kPingMs = 2000, kSilenceMs = 15000;
constexpr int kHellos = 10, kByes = 3, kClockSamples = 8;
constexpr uint64_t kRelWaitMs = 500;     // The first wait for an ack; doubled at each resend.
constexpr int kRelResends = 4;           // Sends at 0, 0.5, 1.5, 3.5 and 7.5 s; no ack 8 s later: bye lost.
constexpr size_t kRelInFlight = 64;      // Sent and not acked; the rest waits in the queue.

// What ended a session: none yet, no welcome after kHellos hellos, kSilenceMs with no datagram, the relay's bye
// (Session::bye() says why) or our own leave.
enum class End : uint8_t { none, no_welcome, silent, bye, left };

class Session {
public:
  struct Member {
    uint64_t id = 0;
    std::string name;
    bool group = false;
  };

  // A new session: the hello goes at the first due().
  void open(uint8_t caps, uint32_t look, const std::string &name) {
    *this = Session();
    caps_ = caps, look_ = look, name_ = name;
  }
  // The worn character's look: the next hellos and presences carry it. A change after the first hello queues one
  // profile with the session's name (empty since wire 3: sbo-api names her); it goes after the welcome.
  void look(uint32_t look) {
    if (look == look_)
      return;
    look_ = look;
    if (hellos_)
      rels_.push_back(rel_msg(uint16_t(rel_base_ + rels_.size()), profile_msg(look, name_)));
  }
  bool welcomed() const { return welcomed_; }
  End end() const { return end_; }
  Bye bye() const { return bye_; }

  // The plaintexts to send now, each one datagram, in order. place: the latest presence, nullptr while none is known.
  std::vector<std::string> due(uint64_t now_ms, const Presence *place) {
    std::vector<std::string> out;
    if (end_ != End::none)
      return out;
    if (leaving_) {
      for (int i = 0; i < kByes; ++i)
        out.push_back(bye_msg(Bye::leave));
      end_ = End::left, bye_ = Bye::leave;
      return out;
    }
    std::string one; // Small messages share a datagram.
    if (!welcomed_) {
      if (hellos_ && now_ms < hello_ms_ + kHelloMs)
        return out;
      if (hellos_ == kHellos) {
        end_ = End::no_welcome;
        return out;
      }
      ++hellos_, hello_ms_ = now_ms;
      out.push_back(hello_msg(caps_, look_, name_));
      return out;
    }
    if (now_ms >= last_in_ms_ + kSilenceMs) {
      end_ = End::silent;
      return out;
    }
    const auto add = [&](const std::string &m) { // A datagram's plaintext holds at most kMaxPlain bytes.
      if (one.size() + m.size() > kMaxPlain)
        out.push_back(std::move(one)), one.clear();
      one += m;
    };
    if (flying_ && now_ms >= rel_ms_ + rel_wait_ms_) {
      if (resends_ == kRelResends) { // relay.md: the game gives up, sends bye lost and joins again.
        for (int i = 0; i < kByes; ++i)
          out.push_back(bye_msg(Bye::lost));
        end_ = End::bye, bye_ = Bye::lost;
        return out;
      }
      ++resends_, rel_wait_ms_ *= 2, rel_ms_ = now_ms;
      for (size_t i = 0; i < flying_; ++i)
        add(rels_[i]);
    }
    if (ack_due_)
      add(ack_msg(expect_)), ack_due_ = false;
    for (; flying_ < rels_.size() && flying_ < kRelInFlight; ++flying_) {
      if (!flying_)
        rel_ms_ = now_ms, rel_wait_ms_ = kRelWaitMs, resends_ = 0;
      add(rels_[flying_]);
    }
    if (place && now_ms >= presence_ms_ + kPresenceMs) {
      presence_ms_ = now_ms;
      Presence p = *place;
      p.look = look_;
      add(presence_msg(++pseq_, p));
    }
    if (now_ms >= ping_ms_ + kPingMs) {
      ping_ms_ = now_ms;
      add(ping_msg(static_cast<uint32_t>(now_ms)));
    }
    if (!one.empty())
      out.push_back(one);
    return out;
  }

  // One opened datagram's messages. utc_ms: the PC's UTC clock when it arrived (for the clock sample).
  void take(const std::vector<In> &in, uint64_t now_ms, int64_t utc_ms) {
    if (end_ != End::none)
      return;
    last_in_ms_ = now_ms;
    for (const In &m : in) {
      if (m.reliable) {
        ack_due_ = true;
        if (m.rel != expect_)
          continue; // Old or ahead: dropped, the ack asks for expect_ again.
        ++expect_;
        deliver(m);
        continue;
      }
      switch (m.kind) {
      case kWelcome:
        if (!welcomed_) {
          welcomed_ = true, presence_ms_ = 0, ping_ms_ = now_ms; // The first ping 2 s after it.
          lines_.push_back("welcome: channel " + std::to_string(m.channel));
        }
        region_ = m.region, channel_ = m.channel;
        break;
      case kPong:
        pong(m, now_ms, utc_ms);
        break;
      case kMid:
      case kFar: {
        Set &s = m.kind == kMid ? mid_set_ : far_set_;
        if (!s.any || newer(m.rel, s.tick))
          s.any = true, s.tick = m.rel, s.count = m.count;
        else if (m.rel == s.tick)
          s.count += m.count;
        ++s.batches;
        break;
      }
      case kBye:
        end_ = End::bye, bye_ = m.bye;
        return;
      case kAck: { // The next number the relay expects: every one before it is delivered.
        const size_t freed = uint16_t(m.rel - rel_base_);
        if (freed == 0 || freed > flying_)
          break; // Covers no message in flight: ignored.
        rels_.erase(rels_.begin(), rels_.begin() + freed);
        flying_ -= freed, rel_base_ = m.rel;
        rel_ms_ = now_ms, rel_wait_ms_ = kRelWaitMs, resends_ = 0;
        break;
      }
      default:
        break;
      }
    }
  }

  // bye leave three times at the next due(), then End::left.
  void leave() {
    if (end_ == End::none)
      leaving_ = true;
  }

  // A new clock sample since the last call: the measure of the lowest rtt among the last kClockSamples pongs, in ms
  // of server time minus the PC's UTC clock.
  bool clock(int64_t &measured_ms) {
    if (!sample_new_)
      return false;
    sample_new_ = false;
    size_t best = 0;
    for (size_t i = 1; i < samples_; ++i)
      if (rtts_[i] < rtts_[best])
        best = i;
    measured_ms = measures_[best];
    return true;
  }

  uint32_t region() const { return region_; }
  uint16_t channel() const { return channel_; }
  uint32_t rtt() const { return rtt_; }
  size_t roster() const { return roster_.size(); }
  const std::map<uint8_t, Member> &members() const { return roster_; }
  uint32_t mids() const { return mid_set_.count; }
  uint32_t fars() const { return far_set_.count; }
  uint64_t batches() const { return mid_set_.batches + far_set_.batches; }
  // The log lines since the last call: welcome, roster changes, chat, notices, pull asks, channel moves.
  std::vector<std::string> take_lines() { return std::move(lines_); }
  // The world lines (wire 2, online/mmo/world.h) since the last call, in order.
  std::vector<std::string> take_world() { return std::move(world_); }

private:
  struct Set {
    bool any = false;
    uint16_t tick = 0;
    uint32_t count = 0;
    uint64_t batches = 0;
  };

  void deliver(const In &m) {
    switch (m.kind) {
    case kRosterAdd: { // The same SteamID in her slot again: a rename (wire 3), a new SBO name or a staff reset.
      const auto had = roster_.find(m.slot);
      const bool rename = had != roster_.end() && had->second.id == m.id;
      roster_[m.slot] = Member{m.id, clean(m.text, kMaxName), m.flags == 1};
      lines_.push_back((rename ? "roster rename: slot " : "roster add: slot ") + std::to_string(m.slot) + ", " +
                       roster_[m.slot].name + (m.flags == 1 && !rename ? " (group)" : ""));
      break;
    }
    case kRosterRemove:
      roster_.erase(m.slot);
      lines_.push_back("roster remove: slot " + std::to_string(m.slot));
      break;
    case kChannel:
      region_ = m.region, channel_ = m.channel;
      lines_.push_back("channel: " + std::to_string(m.channel));
      break;
    case kChatIn: {
      std::string who = "#" + std::to_string(m.id % 10000); // relay.md's log rule: never a full SteamID.
      for (auto &e : roster_)
        if (e.second.id == m.id)
          who = e.second.name;
      lines_.push_back(std::string("chat ") + (m.scope ? "channel" : "say") + " " + who + ": " +
                       clean(m.text, kMaxChat));
      break;
    }
    case kNotice:
      lines_.push_back(std::string("notice: ") + notice_word(m.code));
      break;
    case kPullAsk:
      lines_.push_back("pull ask: not answered in milestone 1"); // The asker gets expired after 10 s.
      break;
    case kWorld:
      world_.push_back(m.text);
      break;
    default: // near: none in milestone 1.
      break;
    }
  }

  void pong(const In &m, uint64_t now_ms, int64_t utc_ms) {
    const uint32_t rtt = static_cast<uint32_t>(now_ms) - m.echo; // The ping's ms wraps like ours.
    if (rtt > 60000)
      return; // Not one of our pings.
    rtt_ = rtt;
    const size_t at = next_sample_++ % kClockSamples;
    rtts_[at] = rtt;
    measures_[at] = int64_t(m.server_ms) + int64_t(rtt / 2) - utc_ms;
    if (samples_ < size_t(kClockSamples))
      ++samples_;
    sample_new_ = true;
  }

  uint8_t caps_ = 0;
  uint32_t look_ = 0;
  std::string name_;
  uint64_t hello_ms_ = 0, presence_ms_ = 0, ping_ms_ = 0, last_in_ms_ = 0;
  int hellos_ = 0;
  bool welcomed_ = false, leaving_ = false, ack_due_ = false, sample_new_ = false;
  End end_ = End::none;
  Bye bye_ = Bye::leave;
  uint16_t expect_ = 0, pseq_ = 0, channel_ = 0;
  uint32_t region_ = 0, rtt_ = 0;
  std::deque<std::string> rels_; // Our rels not acked, oldest first: flying_ sent, then the queue.
  size_t flying_ = 0;
  uint16_t rel_base_ = 0; // The number of rels_.front().
  uint64_t rel_ms_ = 0, rel_wait_ms_ = kRelWaitMs;
  int resends_ = 0;
  std::map<uint8_t, Member> roster_;
  Set mid_set_, far_set_;
  std::array<uint32_t, kClockSamples> rtts_{};
  std::array<int64_t, kClockSamples> measures_{};
  size_t samples_ = 0, next_sample_ = 0;
  std::vector<std::string> lines_, world_;
};

} // namespace coop::mmo
