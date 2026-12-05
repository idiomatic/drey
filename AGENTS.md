# drey

Backup of a collection to a buddy's machine, over a direct peer-to-peer link that pierces NATs.

Each component's section gives its decisions, its prior art, and, as **Unresolved:** bullets, what's still open.

## Terms

* **Buddy:** each of two paired people is the other's buddy, whichever is owner or keeper. Roles belong to a collection and its stash, not to a person, so one buddy may stash with the other, keep for the other, or both.
* **Owner:** the endpoint whose collection is backed up, the source of a backup; it stashes copies with a keeper, and on a restore gets them back.
* **Keeper:** the endpoint keeping a stash, the destination; the owner's buddy. It stores copies, and on a restore sends them back.
* **Collection:** a named set of files from one or more directory trees, possibly on several drives. The origin, and the unit of backup.
* **Stash:** a keeper's space for one collection: the capacity lent, possibly across several of its drives, and the copies in it. One collection per stash.
* **Shard:** a part of a collection or stash: a range of paths. A collection or stash spanning drives is split into shards, each on one drive; a shard may also be all that one endpoint holds of the other's data. A drive may hold several shards.
* **Drive:** a physical or removable device that holds the shards placed on it, which may belong to several stashes, as when a keeper stashes several small collections on one large drive.
* **Copy:** a collection's files as stored in a stash, with a seal.
* **Seal:** a copy's property: open (readable by the keeper) or sealed (ciphertext, names obscured).
* **Seal key:** the secret that encrypts and decrypts sealed copies; it stays with the owner, and one seal key may seal copies at several keepers.
* **Transport key:** a peer's static Noise key pair, whose public half a buddy pins. It authenticates a connection and protects data in flight, never at rest, and is distinct from the seal key.

"Source" and "destination" mean the owner's and keeper's sides where filesystems matter.

## Project

* **Purpose:** an owner stashes a collection of directory trees with a keeper, which stores its copies in a stash. The keeper never writes back into the collection.
* **Platforms:** macOS, Linux, and Windows, each on x86_64 and aarch64.
* **Language:** Zig 0.17+, one binary, `drey`; no dependencies except a vendored QUIC (see [Transport](#transport)).
* **Not supported:** collections of anything but directory trees (snapshots, disk images, block-level replication), two-way sync, relaying backup data, DHT discovery, Android, and a graphical interface.
* **Prior art:** buddybackup v0, `~/src/buddybackup-v0`, a specification-only multi-peer directory-tree sync design (QUIC, CPace, Merkle trees, at-rest encryption). A source of ideas; it binds nothing here.

## Command line

* **Synopsis:** `drey [--help | --version]`; the backup commands are unspecified.
* **Exit codes:** 0 success, 1 failure, 2 usage error (synopsis on stderr).

## Trust

* **Untrusted:** the network and the peer, so anything read from either is untrusted input.
* **Trusted:** the local operator and the local collection's files.
* **Fuzzing:** each parser of untrusted input gets a fuzz target and a row in `SECURITY.md`, created with the first parser.

## Connection

### Transport

* **Design:** UDP over IPv4 and IPv6, with a Noise handshake and a reliable, congestion-controlled stream layer written here (Zig std's crypto). Backup code sees only authenticated, reliable, multiplexed streams, so QUIC can replace the stream layer later.
* **Prior art:** the handshake follows [the Noise Protocol Framework](docs/specifications/noise.md); Trevor Perrin's talk [The Noise protocol framework](https://www.youtube.com/watch?v=3gipxdJ22iM) (RWC 2018) introduces it.
* **QUIC allowed:** a third-party Zig QUIC may be vendored: copied in at a pinned commit, license kept, changes minimal and listed, parsers of untrusted input fuzzed and listed in `SECURITY.md`.
* **Unresolved:**
  * the stream layer's wire format, loss recovery, and congestion control; no interoperability with other backup tools is required;
  * which QUIC, if any, is vendored.

### Reaching a buddy

* **Rendezvous:** `drey rendezvous`, a small untrusted UDP service. It tells each peer its observed public address and passes candidates between peers, which punch their NATs at the same time. It never carries backup data; peers authenticate by the Noise handshake.
* **Direct address:** a peer may be configured with a `host:port` for a buddy that is publicly reachable (IPv6, a port forward), needing no rendezvous.
* **Initiator:** either endpoint may initiate, whichever is owner.
* **No data relay:** relaying payload is impractical for collections. If neither a direct address nor punching works (typically symmetric or carrier-grade NAT on both sides), the connection fails and says why.
* **Prior art:** address reflection follows [STUN (RFC 8489)](https://www.rfc-editor.org/rfc/rfc8489), and exchanging candidates to punch simultaneously follows [ICE (RFC 8445)](https://www.rfc-editor.org/rfc/rfc8445), simplified, without TURN's relay.
* **Unresolved:**
  * who hosts the rendezvous;
  * its registration and lookup protocol (keyed by public-key ID);
  * what it learns (who contacts whom);
  * reflection-abuse resistance;
  * resolving a simultaneous connect from both ends to one connection.

### Authentication

* **Design:** pairing code, then pinned keys. Buddies pair once with a short code; a password-authenticated exchange inside the Noise handshake makes each pin the other's transport key, and the code is discarded. Later connections authenticate by the pinned keys, and an unpinned peer is refused. Removing a buddy deletes their pinned key.
* **Prior art:** a short code turned into authenticated keys by a password-authenticated exchange follows [Magic Wormhole](https://magic-wormhole.readthedocs.io/).
* **Unresolved:**
  * whether a transport key identifies a machine or a pairing (a pairing is the idea);
  * the password-authenticated exchange and Noise pattern (XX to pair, IK afterward is the idea);
  * the pairing code's length, lifetime, and guess limit;
  * key storage and replacement, and re-pairing after a key is lost.

## Copies

### Seals

* **Choice:** the owner chooses open or sealed per backup.
* **Open:** the keeper can read the data (for data meant to be shared).
* **Sealed:** the stash holds only ciphertext under the seal key, with names obscured, so the keeper can neither read nor alter it undetected (for private data).
* **One key, many keepers:** one seal key may seal copies at several keepers, so a sealed copy can move from one keeper to another without either being able to unseal it, and the owner can recover from any of them.
* **Unresolved:**
  * the cipher;
  * the seal key's storage and recovery;
  * whether copies at different keepers are identical ciphertext (so one moves as is, but colluding keepers can recognize that they hold the same data) or re-encrypted per keeper;
  * how names are obscured while the keeper can still store them;
  * what the keeper still sees (sizes, counts, directory shape, timing).

### Chains

* **Two collections:** a chain A → B → C, where A holds cleartext and B and C hold only ciphertext, needs no multi-hop mechanism. Configure two collections:
  1. A's collection, sealed, stashed with B;
  2. B's stash of it, a directory tree of ciphertext files, as a collection stashed open with C.
* **Recovery:** B and C hold the same sealed copy under one seal key, so A can recover from either, directly. Neither can unseal it, and each is a plain keeper to the one before it.
* **Direct restore from C:** A pairs with C as with any buddy, and C's person grants A read access to that stash by hand. B plays no part, so B being gone doesn't matter.
* **Stash ID:** a public verification key derived from the seal key, domain-separated from every encryption use of it, and written in the clear in the sealed copy's header. A names a stash to C's person by its ID or a short fingerprint of it, and C finds that ID in the files B stashed.
* **Proof of ownership:** A signs a fresh challenge from C, and C checks the signature against the ID in the header. That proves A holds the seal key without revealing it, so C's person approves a grant on a cryptographic check, not on trust in A's word.
* **Linkability:** every keeper of a sealed copy sees the same ID, so keepers can tell they hold the same collection, as they can from identical ciphertext (see Seals).
* **Scope of a grant:** read-only, one stash. C holds only ciphertext, so a mistaken grant exposes no files and can't alter the copy undetected.
* **Unresolved:**
  * the ID's derivation and fingerprint format, the header's place in a sealed copy, and the challenge and signature scheme;
  * whether C may grant on a valid proof alone, without its person's approval;
  * revoking a grant;
  * the stored form of a stash must be a directory tree that can be a collection.

### Filesystems

* **Differing filesystems:** source and destination may differ (HFS+ to ext4, APFS to NTFS), so the stored form can't assume the source's names, metadata, or case rules.
* **Restore target:** an open copy restores to a filesystem of the keeper's choosing, a sealed one to any.
* **Symlinks:** relative symlinks, which stay inside the collection, may be stored as symlinks in the first version.
* **Deferred past the first version:** file permissions and ownership, how names the destination can't hold are encoded, and file versioning.
* **Unresolved:** how names (case, Unicode normalization, reserved names, length limits), permissions, file ownership, times, other links (absolute symlinks, hard links, and Windows links), and extended attributes carry between filesystems, and what is dropped or flagged when the destination can't hold them.

### Drives and storage

* **Removable media:** drives may be removable, absent at run time or back at a different mount point or drive letter, so a drive is identified by its own identity, not its path.
* **Balance:** shards are balanced when the drives holding them have free space in reasonable proportion to their capacity, so none fills well before the others; a drive's free space is shared by every shard on it. Balance, not equal bytes, is the goal of any rebalancing.
* **Stored form:** an open copy is plain files, a mirror of the collection's directory tree, readable with ordinary file tools; a sealed copy is the same tree of files with obscured names and ciphertext contents.
* **Unresolved:**
  * how a removable drive is recognized when it reappears elsewhere;
  * how a collection is written to a stash and restored from it, including either spanning several drives, and how changes are found without reading every file;
  * how a keeper declares, limits, and enforces a stash's capacity across its drives, and what happens when a stash is full or a drive is missing;
  * whether several collections may share one stash's capacity, and how seals and seal keys would then apply.
  * a helper tool to rebalance shards between drives, partitioning alphabetically (each shard a range of paths). It serves a stash across a keeper's drives and a collection across an owner's, including a restore: restoring B to A1 and A2 may leave earlier-restored files in the wrong shard, which must migrate to the other drive to keep the alphabetical split. Undecided:
    * whether it's a `drey` subcommand or a separate tool;
    * whether a restore avoids migration by writing in alphabetical order, filling A1 and then A2, or restores in any order and rebalances during or after, which also covers drives of unequal capacity;
    * how ranges are chosen to reach balance (not by name count or equal bytes) and recorded, so a path's drive is found by lookup;
    * how it works with sealed copies, whose names are obscured (partition by the obscured names, in an order that stays stable);
    * moving files while backups or restores run, and recovering from an interrupted move;
    * how it handles a missing removable drive, which leaves its shard absent.

### Shards

* **Partial data:** a collection or stash may contain only a shard of the other's data, and shards together may make up the whole. A backup covers only what its shard holds and never treats the rest as deleted.
* **Unresolved:** how a shard is described, how shards combine, and how overlapping shards reconcile.

## Modes

### Backup

* **Unresolved, file versioning (deferred past the first version):** whether the keeper keeps earlier versions, so a wiped, corrupted, or ransomware-encrypted collection doesn't overwrite the only good copy. Undecided:
  * retention (how many, how long), and who prunes;
  * the space cost to the keeper;
  * how sealed copies version names and contents;
  * how versions work with handoff's deletes and shards.

### Handoff

* **Design:** besides backups, an owner may hand off files: those added at the owner are copied to the keeper, and either may delete its copy without affecting the other, so deletions never propagate. It works with either seal.
* **Name:** "handoff" stands in for another product's name; reword it freely.
* **Unresolved:**
  * what the owner's later edits or renames of a handed-off file do (resend, ignore, or keep both);
  * whether it resends a file the keeper deleted;
  * how each side tells a deleted file from one never copied.

### Under consideration: bidirectional mode

Not decided; until it is, the rules it would change stand.

* **Question:** whether the keeper, too, may write files locally and have them copied to the owner. It would reverse Purpose's "never writes back" and Not supported's "two-way sync". Undecided:
  * how it works with sealed copies, shards, and handoff's independent deletes;
  * conflicting edits;
  * whether it's a mode or a separate tool.

## Build and CI

* **Limit:** Windows is type-checked in CI (`zig build check`) but not built or tested natively there, as [.github/zig.sh](.github/zig.sh) installs Zig on Linux and macOS only.

## Agent hazards

* **Network:** tests needing peers run in terrarium VMs or on loopback; never contact a stranger's machine or a public STUN server without the user's say-so.
* **Host:** never run the tool against the user's real files; use scratch directories under `local/`.
