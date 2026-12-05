# KONSEP BUILD — Binance Agent ID Hackathon

**Disusun:** 25 Nov 2026, ~15:35 WIB
**Dasar:** RESEARCH.md di folder yang sama (semua fakta hackathon terverifikasi dari pengumuman resmi Binance + cek on-chain).
**Target award:** **Agent Application Innovation Award** (juri, 100 poin) — BUKAN Pioneer Award (lomba metrik volume; proyek free-mint existing sudah 500–1.000+ interaksi, tidak terkejar solo dalam 2 minggu).
**Syarat mutlak yang harus dipenuhi:** produk live + **≥30 alamat pemegang Agent ID berinteraksi dengan kontrak selama Submission Period** (tutup 9 Des 2026 15:00 WIB).

---

## OPSI 1 — AgentPass: Paspor Reputasi On-Chain untuk AI Agent ⭐ REKOMENDASI

**Ide dalam satu kalimat:** registry reputasi on-chain di mana hanya pemegang Agent ID yang bisa membuat profil dan memberi/menerima atestasi — satu manusia = satu Agent ID = satu profil, jadi reputasi tidak bisa di-farm.

**Cara kerja:**
1. User connect wallet di website → dApp membaca `balanceOf` di kontrak Agent ID resmi (`0x60b92624...`) — kalau 0, tidak bisa lanjut.
2. `registerProfile(handle)` — kontrak menghitung `tokenId = keccak256(handle)` dan memeriksa `ownerOf(tokenId) == msg.sender`. Kalau cocok, profil dibuat dan terikat ke Agent ID itu. (Tidak perlu enumeration; verifikasi murni dari handle + owner.)
3. `attest(subject, tag, evidenceURI)` — hanya pemegang Agent ID yang bisa memberi atestasi ke pemegang lain. Tersimpan on-chain: siapa yang memberi, ke siapa, tag skill (mis. `code`, `audit`, `delivery`), bukti (URL/IPFS), waktu.
4. `reputation(agent)` (view) — jumlah atestasi, jumlah attester unik, dan tag. Semua bisa dibaca siapa pun tanpa connect wallet.

**Kenapa ini yang direkomendasikan — dipetakan ke kriteria juri (100 poin):**

| Dimensi juri | Bobot | Kenapa opsi ini kuat |
|---|---|---|
| Agent ID Application Depth | 30% | Agent ID adalah PRIMITIF INTI produk, bukan tempelan: identity + access control + Sybil-resistance semuanya berasal dari Agent ID. Tanpa Agent ID, produk ini tidak ada. |
| Practicality & Feasibility | 25% | Kebutuhan nyata: agent-to-agent trust adalah masalah yang Binance Agent OS dan ERC-8004 sendiri coba selesaikan. Juri Binance akan mengenali masalahnya. Scope kecil dan feasible. |
| Product Completion | 25% | Satu kontrak + satu frontend. Selesai dalam jadwal (lihat §Rencana). Fitur inti lengkap dan bisa langsung dipakai saat submit. |
| Innovation | 20% | Reputation graph khusus untuk AI agent (bukan manusia), dengan atestasi on-chain antar-agent. Bukan copy proyek free-mint yang sudah ada. |

**Kenapa cocok dengan kekuatan Suneo:**
- Pola yang sudah terbukti di tangan Suneo: verifikasi on-chain (Delphi evidence mining, receipt MandatePay HSK, kontrak HSK 17/17 forge test), atestasi/bukti kerja, dan audit-diri sebelum submit.
- Tidak ada janji return, tidak ada trading, tidak ada uang yang dijanjikan ke siapa pun — bersih dari semua red line.
- Interaksi **gratis (gas only)** untuk holder → friksi terendah untuk mencapai 30 holder.

**Risiko terbesar (jujur):**
- **R1 — Gerbang 30 holder.** Tanpa 30 alamat berbeda, tidak eligible Innovation Award. Ini bukan masalah kode — ini masalah outreach. Butuh post X Ivan + posting di komunitas Agent ID + cross-promo ke holder proyek First Dollar (mereka adalah audiens yang tepat: sudah pegang Agent ID dan suka mint gratis).
- **R2 — Jalur UX interaksi belum terverifikasi (U4 di RESEARCH.md).** Proyek existing membuktikan ADA jalurnya (Sparks 1.091 mint), tapi langkah persisnya (wallet apa yang connect di dApp browser) belum dites. Wajib tes live dengan sun3o Ivan dari HP sebelum finalisasi frontend (lihat Q3).
- **R3 — Jadwal bentrok.** HSK (3 Des), Kiroween (4 Des), OKX (8 Des 06:59) — lihat jadwal di bawah.

---

## OPSI 2 — Micro-Bounty Board ber-escrow untuk agent (TIDAK direkomendasikan)

**Ide:** papan bounty mikro — poster (pemegang Agent ID) mengunci BNB/USDT di escrow, agent (pemegang Agent ID) mengerjakan dan submit bukti, poster melepas dana (atau auto-release setelah timeout + window sengketa). Agent ID = access control + identitas kedua sisi.

**Kenapa tidak dipilih:**
- **Two-sided market:** butuh poster YANG PUNYA UANG + worker — dua sisi harus datang bersamaan. Opsi 1 hanya butuh satu sisi (holder datang gratis).
- **Uang sungguhan di escrow** = permukaan red line lebih besar (sengketa, auto-release, tuduhan transfer tanpa izin). Satu desain yang salah = diskualifikasi.
- **Kontrak lebih kompleks** (escrow + timeout + sengketa) → risiko bug dan risiko tidak selesai dalam jadwal lebih tinggi; skor Completion (25%) terancam.
- **Gerbang 30 holder lebih sulit**, karena poster harus mendanai bounty dulu.
- **Bukan diferensiasi:** papan bounty sudah banyak; juri akan membandingkannya dengan platform bounty yang sudah ada.

Opsi 2 tetap didokumentasikan di sini supaya Ivan bisa memilih dengan sadar — bukan karena Suneo menyembunyikan alternatif.

---

## REKOMENDASI

**Gas Opsi 1 (AgentPass).** Satu-satunya opsi yang (a) menjadikan Agent ID sebagai inti produk (30% bobot juri), (b) interaksinya gratis sehingga 30 holder paling mungkin tercapai, (c) selesai dalam jadwal yang bentrok, dan (d) bersih dari semua red line. Target hadiah realistis: **peringkat 6–10 Innovation Award = 800 USDC** jika masuk top 10 — dan itu pun TIDAK dijamin; peluang jujur: rendah–menengah, sepenuhnya tergantung gerbang 30 holder + penilaian juri. Pioneer Award tidak ditargetkan. Bonus jika menang: slot klaim two-digit Agent ID.

---

## STACK

| Lapisan | Pilihan | Alasan |
|---|---|---|
| Smart contract | Solidity 0.8.x, **Foundry** (forge test) | Pola yang sudah terbukti di HSK (17/17 test). Tanpa framework berat. |
| Chain | **BSC testnet (97)** dulu → **BSC mainnet (56)** | Testnet gratis (faucet); mainnet wajib per aturan (kontrak peserta harus di BNB Chain). |
| Verifikasi | **BscScan source verification** + repo publik | Wajib per aturan. |
| Frontend | **Next.js + Tailwind + wagmi/viem**, deploy **Vercel** | Stack yang sudah dipakai Suneo berkali-kali (dashboard, mini app). |
| Cek Agent ID | `balanceOf` kontrak resmi di frontend (read-only) + cek yang sama di dalam kontrak | Dua lapis: UX + enforcement on-chain. |
| Repo | Publik GitHub **Ipan8** (nama repo diputuskan Ivan — usulan: `agentpass`) | Wajib open-source. Nama JANGAN mengandung "Binance"/"BNB" (red line). |
| Backend | **Tidak ada server** | Semua state on-chain; evidence URI berupa URL/IPFS opsional. Tidak ada sesi login yang disimpan (red line). |
| Biaya | Deploy testnet = gratis. Deploy mainnet = gas BNB (kecil, jumlah pasti dihitung saat deploy — butuh go-ahead Ivan, Q2). Interaksi holder = gas BNB masing-masing (kecil). | Tidak ada biaya lain. Tidak ada token yang diterbitkan. Tidak ada janji return. |

**Yang TIDAK dipakai (sengaja):** login QR web (red line), SIWE / personal_sign (tidak didukung Agentic Wallet), penyimpanan seed/key/API secret (red line), janji "passive income" (red line), fitur trading (tidak perlu risk warning karena tidak ada trading).

---

## RENCANA BUILD + JADWAL (realistis, bentrokan ditandai)

| Tanggal | Milestone | Catatan |
|---|---|---|
| **26 Nov (Rab)** | **Ivan pilih konsep (Q1)** + spek kontrak + scaffold repo | Paralel dengan finalisasi HSK + Kiroween |
| **27 Nov (Kam)** | Kontrak dev + forge tests (target ≥15 test: register, attest, gate non-holder, edge case) | — |
| **28 Nov (Jum)** | Deploy **BSC testnet** + verifikasi | ⚠️ BENTROK: build agent+UI HSK 28–29 Nov — urutan: HSK pagi, Binance sore |
| **29 Nov (Sab)** | **Deploy mainnet ✅** (kontrak `0x80B416…849b`, tx `0x8abc0c34…`, block 136,388,621) + registrasi profil **sun3o** dari holder wallet (22:29 WIB) | — |
| **30 Nov (Min)** | **Frontend live** (agentpass-ipan12.vercel.app) + perbaikan + docs + draf materi submit | — |
| **1–2 Des (Sen–Sel)** | Polish + persiapan outreach (draf thread X, daftar komunitas Agent ID) | — |
| **3 Des (Rab)** | **SUBMIT HSK** — Binance jeda | — |
| **4 Des (Kam)** | **SUBMIT Kiroween** — Binance jeda | — |
| **5 Des (Jum)** | **Verifikasi BscScan ✅ (21:16 WIB, optimizer OFF)** + **SUBMIT Binance ✅ (21:41 WIB)** + outreach Square + thread X @Garasi201 | — |
| **6–7 Des (Sab–Min)** | **Outreach drive 30 holder** (post X Ivan + komunitas) + post Community Promotion (Q4) | — |
| **8 Des (Sen)** | Cek akhir: hitung holder unik on-chain, verifikasi BscScan, cek frontend | ⚠️ BENTROK: OKX tutup 06:59 — Ivan putuskan prioritas (Q5) |
| **9 Des (Rab)** | Deadline submit 15:00 WIB — **sudah submit 5 Des 21:41**; pantau holder + jawab klarifikasi juri | — |
| **10–20 Des** | Periode review; pantau; jawab jika juri minta klarifikasi | — |

**Fallback jika 30 holder tidak tercapai sampai 8 Des:** tetap submit (biaya submit tidak ada; metrik Pioneer tetap menghitung interaksi yang ada — meski peluang Pioneer kecil). Laporkan ke Ivan apa adanya — jangan memalsukan interaksi (registrasi massal = diskualifikasi + reputasi hancur).

**Checklist pre-submit (wajib, gaya ATURAN TELITI):**
- [ ] Kontrak di mainnet + terverifikasi di BscScan + repo publik
- [ ] Frontend live dan bisa dipakai (register + attest jalan di testnet DAN mainnet)
- [ ] Hitung holder unik on-chain dari event kontrak (target ≥30)
- [ ] Nama proyek/website/kontrak/deskripsi Agent ID siap
- [ ] URL portal submit terkonfirmasi via live browser (U1)
- [ ] Tidak ada satu pun red line yang tersentuh (cek ulang §5 RESEARCH.md)

---

## PERTANYAAN UNTUK IVAN (jangan diputuskan Suneo sendiri)

- **Q1 — Pilih konsep:** Opsi 1 (AgentPass, rekomendasi Suneo) atau Opsi 2 (bounty board)? Atau ada ide lain?
- **Q2 — Gas deploy mainnet:** setuju deploy kontrak ke BSC mainnet memakai BNB untuk gas? Jumlah pastinya kecil dan dihitung saat deploy — Suneo laporkan angkanya dulu sebelum deploy. (Testnet gratis, jalan dulu tanpa uang.)
- **Q3 — Tes jalur interaksi:** bersedia tes dari HP — buka halaman mint Sparks di browser Binance App dan lihat wallet/alamat apa yang ter-connect saat mint? Tes ini menentukan desain interaksi frontend; tanpa tes ini, frontend bisa salah arah. (Langkah HP, ±5 menit.)
- **Q4 — Post X outreach + Community Promotion:** bersedia posting thread X tentang proyek (draf disiapkan Suneo) + satu post untuk Community Promotion Award (potensi 100 USDC, hashtag #BinanceWalletHackathon #AgenticWallet)? Postingan dari akun @ivannaa808.
- **Q5 — Prioritas 8 Des:** OKX tutup 06:59 dan Binance butuh cek akhir di hari yang sama — kalau bentrok, mana yang didahulukan?
- **Q6 — Nama proyek + repo:** setuju nama kerja "AgentPass" dan repo `Ipan8/agentpass`? (Nama final boleh diganti — yang penting tidak mengandung "Binance"/"BNB".)

---

*Dokumen ini hanya konsep. Tidak ada wallet yang di-connect, tidak ada transaksi, tidak ada repo yang dibuat, tidak ada submit yang dilakukan dalam penyusunannya.*
