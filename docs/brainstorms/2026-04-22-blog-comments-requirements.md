# Blog Comments — Requirements

**Date:** 2026-04-22
**Status:** Shipped — lihat `docs/plans/2026-04-22-002-feat-blog-comments-plan.md`
**Related:** `docs/PRD.md` §6 (v2 nice-to-have), §7 (was out-of-scope v1)

> **Errata 2026-04-22 (planning-time scope narrow):** Field `email` di form comment dan notifikasi email ke owner di-drop. Identitas commenter cukup `Nama` saja; admin kenotif via **badge unread count** di admin nav (bukan email). Konsekuensi: Action Mailer nggak perlu dikonfigurasi untuk fitur ini, schema `comments` nggak punya kolom email, Gravatar nggak mungkin di v2. Keputusan tercatat di plan §"Key Technical Decisions".

---

## 1. Problem

Pembaca yang mendarat di `pempekmusi.com/blog` dari Google belum punya sinyal sosial — tiap post terasa "kosong" dan tidak terbukti ada orang lain yang tertarik. Social proof = salah satu pendorong terkuat buat konversi dari pembaca anonim ke tap tombol WhatsApp, terutama untuk brand makanan yang ngandelin kepercayaan.

## 2. Goal (mengapa ini dibangun)

**Primary:** Nambah social proof di setiap blog post biar pembaca pihak-ketiga ngeliat "ada orang lain yang ngomentarin" → trust naik → tap WhatsApp CTA lebih gampang.

**Secondary:** Nambah konten organik per halaman (sinyal engagement ke Google, freshness, long-tail keyword dari komentar).

**Explicit non-goal:** Bukan tempat diskusi/komunitas. Bukan pengganti WhatsApp. Pembaca nggak pakai comment buat tanya pesanan — itu tetep via WA CTA.

## 3. Users

- **Pembaca umum** (anonymous visitor dari Google) — bisa baca + post komentar tanpa login.
- **Admin / owner** (sudah ada via Rails 8 auth) — moderasi: delete comment yang gak layak.

## 4. Scope

### In scope

1. **Comment form di setiap blog post** (`/blog/:slug`) dengan field: `name` (wajib, public), `email` (wajib, private/disimpan tapi nggak tampil), `body` (wajib, plain text).
2. **List komentar** di bawah body post, di atas/sekitar CTA WhatsApp. Urut **oldest-first** (kronologis, kerasa kayak percakapan yang tumbuh).
3. **Auto-publish** begitu submit — comment langsung tampil tanpa antrian approval.
4. **Anti-spam baseline** (wajib, karena auto-publish):
   - Honeypot field (hidden `url`/`website` yang harus kosong)
   - Rate limit per IP: max 1 comment / 60 detik dan 5 / jam
   - Reject body yang mengandung URL (regex `http://` / `https://` / `www.`) — motivasi utama spammer hilang
   - Max panjang body: 2000 karakter; max panjang name: 60 karakter
5. **Admin moderation surface** di `/admin/comments`:
   - List comment semua post, newest first, dengan kolom: post title, name, email, body, created_at
   - Tombol **Delete** per comment (hard delete — tidak perlu audit trail untuk MVP)
   - Filter per post (opsional di v1, optional kalau cepat)
6. **Email notification ke admin** tiap comment masuk — simple plain-text email ke email owner, berisi isi comment + link ke `/admin/comments`.
7. **Comment count di blog index cards** (`/blog`) — angka kecil, mis. `3 komentar`, sebagai social-proof signal sebelum klik.
8. **Empty state** di post yang belum ada komentar — prompt hangat: *"Belum ada komentar. Jadi yang pertama cerita."*

### Deferred for later (v2+)

- Admin reply / conversation (owner-as-commenter cukup via form biasa kalau perlu)
- Threading / nested replies
- Edit/delete untuk commenter (butuh auth / token)
- Like/upvote
- Avatar (Gravatar) — bisa ditambah kalau email-based, tapi skip dulu
- Notifikasi ke commenter kalau ada balasan
- Akismet / reCAPTCHA (tambah kalau honeypot + rate limit ternyata bocor)
- Integrasi ke analytics dashboard admin (PRD §6)
- Flag/report button buat pembaca lain

### Outside product identity

- **Bukan forum diskusi.** Nggak ada reply, nggak ada mention, nggak ada threading — ini identitas produk, bukan sekadar "belum sempat".
- **Bukan channel support.** Tanya pesanan / stok / harga tetep ke WhatsApp. Kalau ada comment nanya pesanan, owner balas pendek + arahkan ke WA CTA (manual social-media manners, bukan fitur aplikasi).

## 5. User flows

**Pembaca ninggalin comment:**
1. Baca post → scroll sampai bawah → lihat form comment di bawah body, di atas CTA WA
2. Isi Nama + Email + Comment → submit
3. Halaman reload (atau Turbo Stream append) → commentnya tampil paling bawah list
4. Kalau form invalid (honeypot, rate limit, contain URL, kosong) → tampil pesan error yang ramah, data nggak hilang

**Pembaca baca social proof:**
1. Di `/blog` grid → tiap card nunjukin `N komentar` (kalau > 0)
2. Klik card → post detail → lihat komentar existing → kesan "tempat ini hidup" → lanjut scroll ke CTA WA

**Admin moderasi:**
1. Dapet email "Ada comment baru di [Post X]" berisi isi comment + link
2. Kalau bermasalah → klik link → login ke `/admin/comments` → tombol Delete
3. Kalau oke → tutup email, selesai

## 6. Success criteria

- Minimal 1 blog post punya ≥3 komentar asli (bukan seed owner) dalam 30 hari setelah launch — sinyal fitur kepakai.
- Zero spam publik yang tahan > 1 hari setelah muncul (owner respon via email notif).
- Tap rate CTA WhatsApp di post berkomentar ≥ tap rate di post tanpa komentar (directional, diukur manual kalau analytics belum ada).
- Owner nggak ngerasa moderasi = beban harian (ekspektasi: < 5 aksi delete / minggu).

## 7. Dependencies & assumptions

**Dependencies (yang harus ada sebelum ini jalan):**
- Authentikasi admin sudah jalan (✅ ada, `sessions_controller.rb`)
- Blog public sudah live (✅ ada, `BlogController`)
- Mailer sudah bisa kirim email dari production — **belum diverifikasi**. Kalau belum, plan harus include config Action Mailer + SMTP/Postmark/Resend, dan seed alamat email owner.

**Assumptions (belum diverifikasi, perlu dikonfirmasi di planning):**
- Belum ada model `Comment` atau migration terkait — plan harus buat baru. (Di-scan: `app/models/` cuma `post.rb`, `user.rb`, `session.rb`; migrations: users, sessions, active_storage, action_text, posts — sesuai.)
- Rate limiting pakai cache store bawaan Rails 8 (Solid Cache) — cukup untuk traffic awal, tidak perlu Redis.
- Comment count di `/blog` cards bisa dihitung dari `counter_cache` di Post (`comments_count`) biar nggak N+1 query.

## 8. Open questions

- **Link policy final:** 100% strip/reject URL, atau allow tapi nofollow + rate limit lebih ketat? *Default doc: reject.*
- **Filter per post di `/admin/comments`:** wajib v1 atau bisa nunggu? *Default doc: nice-to-have, skip kalau nambah > 30 menit kerja.*
- **Email notification throughput:** kalau tiba-tiba 50 comment sehari, 50 email masuk ke owner oke atau perlu digest? *Default doc: per-comment email sampai kebukti mengganggu.*
- **Tone form label:** bahasa Indonesia casual (`Nama`, `Email (nggak tampil)`, `Komentar`) vs formal (`Nama Anda`, `Alamat Email`, `Komentar Anda`). *Default doc: casual, nyambung dengan tone landing.*

## 9. Risks

1. **Spam bocor lewat honeypot** — plan mitigation: honeypot + rate limit + no-URL. Kalau masih kebocor, tambahin Akismet atau reCAPTCHA di v2.
2. **First-impression risk dengan auto-publish** — pembaca kebetulan buka pas ada comment jelek sebelum owner delete. Mitigation: email notification real-time + owner aktif buka email. Terima risiko ini sebagai tradeoff pilihan auto-publish.
3. **Off-topic complaints about orders** — kalau pembaca pakai comment buat keluhan pesanan (bukan WA), brand kerasa buruk di halaman SEO sendiri. Mitigation: copy form bilang *"Tanya pesanan langsung ke WhatsApp ya 👇"*, plus delete kalau keluar jalur.
4. **Beban moderasi nyuruh-nyuruh** — kalau traffic naik, email notif jadi noise. Mitigation: v2 pindah ke digest / filter.

---

## Apa yang sudah diputusin di brainstorm ini

| Decision | Pilihan |
|---|---|
| Primary goal | Social proof + engagement (→ konversi WA) |
| Identitas commenter | Nama + email wajib, email private |
| Moderation flow | Auto-publish (post-moderation lewat delete) |
| Structure | Flat, no replies, no threading |
| Anti-spam baseline | Honeypot + rate limit + reject URL in body + length caps |
| Moderation surface | `/admin/comments` dengan hard delete |
| Admin notification | Email per comment |
| Social proof surface | `N komentar` di blog index cards |
| Order | Oldest-first di post page |

Implementasi (schema, kolom, controller layout, Turbo/Stimulus, dll) **belum** diputusin — itu pekerjaan `/ce-plan`.
