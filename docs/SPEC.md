# SPEK KONTRAK — AgentPass (Binance Agent ID Hackathon, Opsi 1)

**Disusun:** 25 Nov 2026 (Fase 1 build)
**Dasar:** RESEARCH.md + CONCEPT.md di folder ini. Semua aturan hackathon (10 red line) dipatuhi — lihat §7.
**Kontrak:** `AgentPass.sol` — registry reputasi on-chain untuk AI agent.
**Chain:** BSC testnet (97) dulu → BSC mainnet (56). **Tanpa token, tanpa dana user di kontrak, tanpa owner/admin.**

---

## 1. Ide inti

- Hanya **pemegang Agent ID** yang bisa membuat profil dan memberi/menerima atestasi.
- Satu manusia = satu Agent ID = satu profil → reputasi tidak bisa di-farm.
- Interaksi **gratis (gas only)** untuk holder.

---

## 2. Dependensi on-chain

| Item | Alamat / nilai |
|---|---|
| Kontrak Agent ID resmi (mainnet 56) | `0x60b9262456de011f7d15a54cdd8c48baaa8b022f` (SPACE ID Agent ID, ERC-721, non-transferable) |
| Token ID untuk handle | `uint256(keccak256(bytes(handle)))` |
| Cek pemegang | `balanceOf(address) > 0` dan `ownerOf(tokenId) == msg.sender` |
| Alamat registry di kontrak | `immutable address agentIdRegistry` — diisi via constructor (mainnet = alamat resmi; testnet = MockAgentID, lihat §6) |

Interface minimal yang dipakai (`IAgentID`):

```solidity
interface IAgentID {
    function balanceOf(address owner) external view returns (uint256);
    function ownerOf(uint256 tokenId) external view returns (address);
}
```

**Catatan:** `ownerOf` pada ERC-721 revert jika token tidak ada. Karena itu `registerProfile` memanggil `balanceOf` dulu, lalu `ownerOf` di dalam `try/catch` — token yang tidak ada = bukan pemegang (error `NotAgentIdHolder`), bukan revert mentah.

---

## 3. Fungsi

### 3.1 `registerProfile(string calldata handle)` — external

Membuat profil yang terikat ke Agent ID penelepon.

**Langkah:**
1. Validasi handle (§4.1).
2. Tolak jika `msg.sender` sudah punya profil (`AlreadyRegistered`).
3. Tolak jika handle sudah dipakai alamat lain (`HandleTaken`).
4. Verifikasi Agent ID: `balanceOf(msg.sender) > 0`, lalu `ownerOf(keccak256(handle)) == msg.sender` (via try/catch). Gagal → `NotAgentIdHolder`.
5. Simpan profil, `totalProfiles += 1`, emit `ProfileRegistered(agent, handle, tokenId)`.

**Biaya untuk holder:** gas saja.

### 3.2 `attest(address subject, string calldata tag, string calldata evidenceURI)` — external

Memberi atestasi ke pemegang lain yang sudah terdaftar.

**Langkah:**
1. Penelepon harus sudah terdaftar (`NotRegistered`).
2. `subject` harus sudah terdaftar (`NotRegistered`).
3. Tolak atestasi ke diri sendiri (`SelfAttestation`).
4. Validasi tag (§4.2) dan evidenceURI (§4.3).
5. Tolak duplikat: kombinasi (attester, subject, tag) yang sama dan masih aktif → `DuplicateAttestation`.
6. Simpan atestasi (id = index array, mulai 0). Update counter subject: `attestationCount += 1`; jika ini atestasi aktif pertama attester ini ke subject itu, `uniqueAttesterCount += 1`. `totalAttestations += 1`. Emit `AttestationGiven(attestationId, attester, subject, tag, evidenceURI)`.

### 3.3 `revokeAttestation(uint256 attestationId)` — external

Mencabut atestasi sendiri (atestasi bersifat tidak bisa diubah isinya, tapi bisa dicabut oleh pemberinya — ini satu-satunya mutasi setelah dibuat).

**Langkah:**
1. Id harus ada (`AttestationNotFound`).
2. Hanya attester aslinya (`NotAttester`).
3. Belum pernah dicabut (`AlreadyRevoked`).
4. Tandai `revoked = true`. Update counter subject: `attestationCount -= 1`; jika tidak ada lagi atestasi aktif dari attester ini ke subject itu, `uniqueAttesterCount -= 1`. Emit `AttestationRevoked(attestationId, attester, subject)`.

### 3.4 Fungsi view (read-only, gratis, bisa dipanggil siapa pun tanpa wallet)

| Fungsi | Return | Keterangan |
|---|---|---|
| `reputation(address agent)` | `(uint256 attestationCount, uint256 uniqueAttesterCount)` | Reputasi subject dari counter yang dipelihara on-chain |
| `getProfile(address agent)` | `(string handle, address owner, uint64 registeredAt, uint256 attestationCount, uint256 uniqueAttesterCount)` | Profil lengkap; revert `NotRegistered` jika belum terdaftar |
| `isRegistered(address agent)` | `bool` | Cek cepat untuk frontend |
| `getAttestationsBySubject(address subject)` | `Attestation[]` | Semua atestasi ke subject (termasuk yang revoked, ditandai flag) |
| `getAttestationsByAttester(address attester)` | `Attestation[]` | Semua atestasi yang diberikan attester |
| `totalProfiles()` | `uint256` | Jumlah profil (untuk metrik / frontend) |
| `totalAttestations()` | `uint256` | Jumlah atestasi yang pernah dibuat (termasuk revoked) |
| `agentIdRegistry()` | `address` | Alamat kontrak Agent ID yang dipakai (public immutable) |

---

## 4. Aturan validasi

### 4.1 Handle (nama Agent ID)

Mengikuti aturan klaim Agent ID resmi: **3–15 karakter, huruf kecil a–z dan angka 0–9 saja.**

- Panjang byte 3..15 → selain itu `InvalidHandle`.
- Setiap byte harus `a`–`z` atau `0`–`9` → selain itu `InvalidHandle` (huruf besar, `-`, `_`, `.`, spasi, unicode: semua ditolak).

### 4.2 Tag

- Panjang byte 1..32 → selain itu `InvalidTag`.
- Charset tidak dibatasi selain itu (tag bebas: `code`, `audit`, `delivery`, dst.) — keputusan sadar: tag adalah label reputasi, bukan identifier.

### 4.3 Evidence URI

- Panjang byte 1..256 → selain itu `InvalidEvidenceURI`.
- Wajib non-empty: atestasi tanpa bukti tidak ada nilainya. Isi bebas (URL https / IPFS URI) — kontrak tidak memvalidasi format URL (tidak ada oracle HTTP on-chain; validasi format adalah tugas frontend).

---

## 5. Storage

```solidity
struct Profile {
    string handle;               // handle Agent ID, mis. "sun3o"
    address owner;               // == alamat wallet pemegang
    uint64 registeredAt;         // block.timestamp saat register
    uint256 attestationCount;    // atestasi AKTIF yang diterima
    uint256 uniqueAttesterCount; // attester UNIK yang atestasinya aktif
}

struct Attestation {
    address attester;
    address subject;
    string tag;
    string evidenceURI;
    uint64 createdAt;
    bool revoked;
}
```

Mapping:

- `mapping(address => Profile) profiles` — profil per alamat.
- `mapping(bytes32 => address) handleOwner` — `keccak256(bytes(handle))` → owner (untuk cek HandleTaken).
- `Attestation[] attestations` — semua atestasi, id = index.
- `mapping(address => uint256[]) attestationsBySubjectIndex` dan `attestationsByAttesterIndex` — index lookup.
- `mapping(address => mapping(address => uint256)) activeAttestationCount` — (attester → subject → jumlah aktif) untuk pemeliharaan `uniqueAttesterCount`.
- `mapping(address => mapping(address => mapping(bytes32 => bool))) hasActiveTagAttestation` — (attester → subject → keccak256(tag) → aktif?) untuk cek duplikat.
- `uint256 totalProfiles`, `uint256 totalAttestations` — counter publik.

**Keputusan desain (sadar):**
- **Tidak ada owner/admin/pause/mint/fungsi penarikan dana.** Kontrak tidak menyimpan dana siapa pun dan tidak ada yang bisa mengubah perilakunya setelah deploy. Ini sekaligus memenuhi red line #4 (tidak ada owner permission yang perlu diungkap — karena tidak ada).
- **Tidak ada upgrade/proxy.** Immutable, transparan.
- **Atestasi tidak bisa diedit isinya** — hanya bisa dicabut oleh pemberinya. Reputasi yang bisa diedit diam-diam tidak bisa dipercaya.
- **Counter dihitung di storage, bukan di view** — `reputation()` murah dan deterministik; frontend tidak perlu scan event.

---

## 6. Testnet: MockAgentID

Kontrak Agent ID resmi hanya ada di BSC mainnet (56). Untuk BSC testnet (97) dipakai mock dengan semantik yang sama:

- `MockAgentID.sol` — ERC-721 minimal (non-transferable) dengan `mint(handle, to)` (hanya untuk testing — fungsi mint HANYA ada di mock testnet, bukan di kontrak produksi) dan `tokenId = uint256(keccak256(bytes(handle)))`.
- Mock ini **tidak pernah** di-deploy ke mainnet dan **tidak** disertakan dalam submit. Deploy mainnet memakai alamat registry resmi `0x60b92624...`.

---

## 7. Kepatuhan 10 red line (cek sebelum deploy)

| # | Red line | Status di desain ini |
|---|---|---|
| 1 | Tanpa login QR web Agentic Wallet | ✅ Tidak ada login QR; frontend hanya connect wallet standar (wagmi) + baca `balanceOf` |
| 2 | Tanpa prompt bypass konfirmasi tx | ✅ Setiap tx (register/attest/revoke) dikonfirmasi user di wallet-nya sendiri |
| 3 | Tanpa transfer tanpa izin | ✅ Kontrak tidak memindahkan aset siapa pun; tidak ada escrow, tidak ada approval |
| 4 | Kontrak open-source + owner permission diungkap | ✅ Repo publik; **tidak ada owner permission** (tidak ada admin) — dinyatakan eksplisit di README |
| 5 | Tanpa impersonasi brand Binance/BNB | ✅ Nama proyek "AgentPass", repo `agentpass` — tidak mengandung "Binance"/"BNB" |
| 6 | Tanpa kumpul seed/key/secret/pairing code | ✅ Tidak ada input kredensial apa pun |
| 7 | Tanpa janji return | ✅ Tidak ada token, tidak ada yield, tidak ada klaim "passive income" di mana pun |
| 8 | Risk warning untuk produk trading | ✅ N/A — tidak ada fitur trading |
| 9 | Agent ID bukan alat lookup wallet orang | ✅ Tidak ada fitur "cari wallet dari nama"; handle hanya dipakai untuk verifikasi kepemilikan sendiri + menampilkan profil yang sudah terdaftar |
| 10 | Tanpa manipulasi volume / akun massal | ✅ 30 holder harus organik; tidak ada insentif per-head; tidak ada bot |

---

## 8. Error (custom errors)

```solidity
error NotAgentIdHolder();
error AlreadyRegistered();
error HandleTaken();
error InvalidHandle();
error NotRegistered();
error SelfAttestation();
error DuplicateAttestation();
error InvalidTag();
error InvalidEvidenceURI();
error AttestationNotFound();
error NotAttester();
error AlreadyRevoked();
```

## 9. Event

```solidity
event ProfileRegistered(address indexed agent, string handle, uint256 indexed tokenId);
event AttestationGiven(uint256 indexed attestationId, address indexed attester, address indexed subject, string tag, string evidenceURI);
event AttestationRevoked(uint256 indexed attestationId, address indexed attester, address indexed subject);
```

---

## 10. Test yang wajib hijau (target ≥15, rencana 20)

Lihat `agentpass/test/AgentPass.t.sol`. Mencakup: register sukses, register non-holder gagal, register handle bukan milik gagal, handle invalid (pendek/panjang/huruf besar/karakter aneh), handle duplikat, profil kedua gagal, attest sukses, attest attester belum terdaftar gagal, attest subject belum terdaftar gagal, self-attestation gagal, duplikat tag gagal, tag beda boleh, tag/evidence invalid, reputation count benar, revoke sukses + counter turun, revoke oleh bukan attester gagal, revoke dua kali gagal, event ter-emit, view getProfile/getAttestations benar.
