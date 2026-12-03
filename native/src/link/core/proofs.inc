// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of link/core.h, inside class Link (see there).
// The SBO peer proofs of Public lobbies (a Public online session, a Public match lobby): the host writes hers in
// kProofKey, a joiner checks it before her first hello to the host and sends her own in that hello, the host checks
// it at that first hello. In a Public match lobby every guest greets every member: each of her hellos carries her proof
// and she checks another guest's at that guest's first hello. The link carries proofs as opaque text: the glue's
// checker judges them. A running session is never checked again (design: the check is at join). A proof that passed
// gives its SBO name (the nam claim, through the glue's reader): the Public lobby shows that name for its player in
// place of her Steam name. The host of a Public online session writes hers in sbo_host.
public:
  // The glue's checker. Null or never set: every proof fails. wait: the glue fetches the key the proof's kid names;
  // the link asks again at a later pass.
  void set_proof_check(std::function<ProofCheck(uint64_t id, const std::string &proof)> check) {
    proof_check_ = std::move(check);
  }
  // The glue's reader of a proof's SBO name (its nam claim), "" for none. Null or never set: Steam names stay.
  void set_proof_name(std::function<std::string(const std::string &proof)> name) { proof_name_ = std::move(name); }
  // Our proof from the glue's login, "" for none. The host of a proof lobby writes it to kProofKey at once.
  void set_proof(const std::string &proof) {
    proof_ = proof;
    if (proofs_)
      put(kProofKey, proof_);
  }
  // In a lobby that asks proofs, as host or guest.
  bool public_play() const { return lobby_ && proofs_; }
  // A guest of such a lobby who has not checked its host yet for lack of a proof of ours: her hello waits.
  bool waits_proof() const { return public_play() && !host_ && !host_checked_ && proof_.empty(); }
  // The glue's login ended without a proof: a guest who waits for one leaves (true), anyone else stays (false).
  bool proof_failed() {
    if (!waits_proof())
      return false;
    leave("no SBO sign-in for this public lobby");
    return true;
  }
  ProofCounts proof_counts() const { return proof_counts_; }
private:

  ProofCheck check_proof(uint64_t id, const std::string &proof) const {
    return proof_check_ ? proof_check_(id, proof) : ProofCheck::fail;
  }
  // The SBO name of a proof, cleaned to kMaxName, "" for none or with no reader.
  std::string sbo_name(const std::string &proof) const {
    return proof_name_ && !proof.empty() ? clean(proof_name_(proof), kMaxName) : std::string();
  }
  // The SBO name of a proof that passed for this SteamID, kept while the lobby lasts: name_of() shows it.
  void keep_sbo_name(uint64_t id, const std::string &proof) {
    if (const std::string n = sbo_name(proof); !n.empty())
      sbo_names_[id] = n;
  }
  // Whom a guest of a proof lobby proves herself to: the host; in a Public match lobby, every member.
  bool proves_to(const Peer &peer) const { return proofs_ && !host_ && (match() || peer.id == host_id_); }
  // She holds those hellos until the host's proof passed (check_host()), which needs a proof of hers.
  bool holds_hello(const Peer &peer) const { return proves_to(peer) && !host_checked_; }
  // Our hello to her: with our proof where we prove ourselves, else with none.
  std::string my_hello(const Peer &peer) const {
    return hello(kProtocol, mod_, build_, proves_to(peer) ? proof_ : std::string());
  }
  // A guest of a proof lobby with a proof of ours checks the host's kProofKey (raw: the checker refuses junk). A fail
  // leaves the lobby (a Public match lobby: requeue() searches again) and counts her; a wait asks again next pass.
  // False when we left.
  bool check_host() {
    if (!proofs_ || host_ || host_checked_ || proof_.empty())
      return true;
    const char *theirs = api_.lobby_data(mm_, lobby_, kProofKey);
    const ProofCheck check = check_proof(host_id_, theirs ? theirs : "");
    host_checked_ = check == ProofCheck::pass;
    if (host_checked_)
      keep_sbo_name(host_id_, theirs);
    if (check != ProofCheck::fail)
      return true;
    ++proof_counts_.hosts;
    event("the host of lobby " + std::to_string(lobby_) + " has no valid SBO sign-in");
    if (match())
      requeue("its host has no valid SBO sign-in");
    else
      leave("its host has no valid SBO sign-in");
    return false;
  }
