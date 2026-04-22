---
title: "feat: Add public comments to blog posts"
type: feat
status: completed
date: 2026-04-22
origin: docs/brainstorms/2026-04-22-blog-comments-requirements.md
---

# feat: Add public comments to blog posts

## Overview

Nambah fitur komentar publik di tiap blog post (`/blog/:slug`) supaya pembaca anonim punya sinyal sosial (*"orang lain udah komentar"*) yang nambah trust sebelum tap tombol WhatsApp. Commenter isi **Nama + Komentar** (tanpa email, tanpa login), comment langsung tampil (auto-publish), dilindungi honeypot + Rails 8 `rate_limit` + URL-in-body rejection. Owner moderasi lewat `/admin/comments` dengan **badge unread count** di admin nav sebagai notifikasi (bukan email).

Scope di-narrow dari requirements doc v1 — email field + Action Mailer di-drop (lihat origin errata).

---

## Problem Frame

Pembaca mendarat dari Google ke blog post, baca konten, tapi halaman kerasa "kosong": nggak ada bukti ada orang lain yang peduli/tertarik sama konten ini. Social proof = pendorong kuat konversi WhatsApp untuk brand makanan berbasis kepercayaan warisan. Target: tiap post nampilin `N komentar` dengan list komentar asli di atas CTA WA, supaya pembaca pihak-ketiga ngeliat "tempat ini hidup" sebelum tap WA.

Referensi origin: [`docs/brainstorms/2026-04-22-blog-comments-requirements.md`](../brainstorms/2026-04-22-blog-comments-requirements.md), §1 & §2.

---

## Requirements Trace

- **R1.** Form comment di `/blog/:slug` dengan field `name` (wajib, public) + `body` (wajib, plain text). (origin §4.1 — modified per errata: email dropped)
- **R2.** Comment list di post page, oldest-first, di atas CTA WhatsApp. (origin §4.2 & §5)
- **R3.** Auto-publish tanpa antrian approval. (origin §4.3)
- **R4.** Anti-spam baseline: honeypot field + rate limit per-IP (1/menit, 5/jam) + reject URL dalam body + length caps (name 60, body 2000). (origin §4.4)
- **R5.** Admin moderation surface di `/admin/comments` dengan hard delete. (origin §4.5)
- **R6.** Admin kenotif tiap ada comment baru — **via badge unread count di admin nav**, bukan email (narrowed per errata from origin §4.6).
- **R7.** Comment count tampil di card blog index (`/blog`). (origin §4.7)
- **R8.** Empty state ramah di post yang belum ada komentar. (origin §4.8)
- **R9.** Anti-abuse mitigations terhadap off-topic / spam tetap mendukung identitas produk: bukan forum, bukan support channel. (origin §Scope / §Risks)

---

## Scope Boundaries

- Tidak ada reply / threading / nested comments — flat saja. (origin §"Outside product identity")
- Tidak ada edit/delete untuk commenter (nggak ada auth flow buat pembaca).
- Tidak ada Gravatar / avatar (konsekuensi dari menghapus email field).
- Tidak ada Akismet / reCAPTCHA / captcha visual — honeypot + rate limit + URL reject cukup sebagai baseline.
- Tidak ada email notifikasi atau Action Mailer production setup (narrowed per errata — kalau mailer dibutuhkan di masa depan, itu plan terpisah).
- Tidak ada like / upvote / flag button.
- Tidak ada commenter notification (misal "reply to you" — memang nggak ada reply).
- Tidak ada integrasi ke analytics dashboard admin (lihat PRD §6 — itu v2 terpisah).

---

## Context & Research

### Relevant Code and Patterns

- **Rails 8 auth concern:** `app/controllers/concerns/authentication.rb` — admin access lewat `require_authentication` yang sudah dipakai di `Admin::BaseController`.
- **Admin controller style:** `app/controllers/admin/posts_controller.rb` — pola `set_post` private + `redirect_to ... notice: "..."` pake Bahasa Indonesia. Plan ngikut persis.
- **Admin namespace entry:** `app/controllers/admin/base_controller.rb` — `before_action :require_authentication`, `layout "admin"`. Admin comments controller inherit dari sini.
- **Admin nav:** `app/views/layouts/admin.html.erb` — nav flat; tempat ideal untuk tab "Komentar" + badge unread.
- **Post model:** `app/models/post.rb` — enum kategori, slug parameterize, `published` scope. `has_many :comments, dependent: :destroy` ditambahin di sini.
- **Blog show layout:** `app/views/blog/show.html.erb` — article prose max-w-2xl, diikuti CTA WhatsApp block. Section komentar nempel **sebelum** CTA (biar social proof → CTA flow berurutan), tetep max-w-2xl.
- **Blog index card:** `app/views/blog/index.html.erb` — baris meta `<category> · <date>`. Comment count masuk sebagai segmen ketiga: `<category> · <date> · <N komentar>` (kalau > 0).
- **Design tokens:** Tailwind v4 colors `cuko`, `terracotta`, `cream`, `ink`, `muted`; font serif Fraunces + sans Plus Jakarta Sans. Semua styling komentar pakai token ini.
- **Tidak ada** `AGENTS.md`, `CLAUDE.md`, atau `docs/solutions/` — jadi konvensi diambil dari kode langsung.

### External References

Tidak dikumpulkan — stack (Rails 8.1, Hotwire, Solid Cache) well-documented dan pola dalam-repo sudah cukup. Dua hal yang berguna untuk implementer saat coding:

- Rails 8 `ActionController::RateLimiting` (`rate_limit to:, within:, only:`) — bekerja otomatis di atas `Rails.cache` (Solid Cache sudah terinstal di Gemfile).
- Turbo Stream response (`format.turbo_stream`) + `turbo_stream.append` / `turbo_stream.replace` / `turbo_stream.update` — turbo-rails sudah terinstal.

---

## Key Technical Decisions

- **Email field dibuang, mailer di-skip.** Scope narrow dari origin. Konsekuensi: schema comments tanpa `email`, zero infra mailer, Gravatar nggak feasible di v2. Notifikasi owner pakai badge unread count di admin nav.
- **Tracking unread di `User#last_seen_comments_at`.** Cuma ada satu admin. Kolom timestamp di `users`. Pas admin buka `/admin/comments`, kolom di-update ke `Time.current`. Badge = `Comment.where("created_at > ?", user.last_seen_comments_at || Time.at(0)).count`. Sederhana, satu kolom, nggak perlu table baru.
- **`comments_count` counter_cache di `posts`.** Biar query di `/blog` nggak N+1 pas nampilin `N komentar` di setiap card. Rails `belongs_to :post, counter_cache: true`.
- **Auto-publish via `Comment.create`, tanpa status column.** Status `pending`/`approved`/`rejected` nggak dibutuhkan karena moderation = hard delete. Simpler schema.
- **Rate limiting pakai Rails 8 built-in `rate_limit`** di `CommentsController#create`, dua entries (1/menit + 5/jam), cache store = Solid Cache default.
- **Honeypot field bernama `website_url`** (hidden via CSS, bukan `type="hidden"`, supaya bot kerja). Kalau ke-isi = drop silent (return 204 tanpa error, bot nggak belajar).
- **URL-in-body = regex reject di model validation.** Pattern: `/\b(https?:\/\/|www\.)\S+/i`. Validation error ditampilkan ke user (bukan silent drop) supaya user beneran nggak frustrasi.
- **Turbo Stream response** untuk `create` success — append comment baru ke list, reset form, flash success. `format.html` tetap ada sebagai fallback (non-JS).
- **IP + user-agent disimpan** di comment (`ip_address`, `user_agent`) untuk audit / abuse trace, tidak ditampilkan ke publik. Dibersihin via GDPR-style purge kalau dibutuhkan nanti (out of scope sekarang).
- **Order:** oldest-first di post page (kronologis, kayak percakapan yang tumbuh). Newest-first di `/admin/comments` (moderation list).
- **No slug/permalink per comment.** Cukup anchor `#comment-<id>` di post page.

---

## Open Questions

### Resolved During Planning

- **SMTP provider** → N/A. Mailer di-drop.
- **Rate limit values** → pakai yang di origin: 1 comment / 60 detik dan 5 / jam per IP.
- **URL policy** → reject semua URL di body dengan error message ("Link nggak bisa dimasukin di komentar ya.").
- **Tracking unread admin** → timestamp di `User`, tidak table terpisah.

### Deferred to Implementation

- **Exact Tailwind class composition** untuk comment list + form + badge — dirapikan pas nulis view, ngikut token yang ada di blog show/index.
- **Exact wording copy** untuk error messages, empty state, form labels — draft Indonesian casual, finalize pas ngoding.
- **Apakah butuh Stimulus controller** untuk auto-resize textarea / character counter — optional polish, putusin pas coding view.
- **Cache invalidation untuk `/blog` card comment count** — Rails counter_cache otomatis update kolom, tapi kalau ada fragment cache di view, invalidation perlu diperiksa (saat ini view blog index nggak pake fragment cache, jadi aman).
- **Seeds / fixture comments** untuk development — opsional, diputusin pas implementasi kalau butuh.

---

## High-Level Technical Design

> *Directional guidance untuk reviewer, bukan spec yang harus diimplementasikan persis.*

### Data model

```
Post
 └─ has_many :comments, dependent: :destroy
 └─ comments_count :integer (counter_cache)

Comment
 ├─ belongs_to :post, counter_cache: true
 ├─ name         :string   (required, max 60)
 ├─ body         :text     (required, max 2000, rejects URLs)
 ├─ ip_address   :string
 ├─ user_agent   :string
 ├─ created_at / updated_at
 └─ index on post_id, (post_id, created_at)

User (existing admin)
 └─ last_seen_comments_at :datetime (nullable)
```

### Request flow (post a comment)

```
POST /blog/:slug/comments (Turbo)
 └─ CommentsController#create
     ├─ rate_limit 1/min, 5/hr (Rails 8 built-in, Solid Cache)
     ├─ honeypot check (website_url present? → 204 no-op)
     ├─ @post = Post.published.find_by!(slug:)
     ├─ @comment = @post.comments.build(...)
     ├─ @comment.ip_address / user_agent dari request
     ├─ valid? → save + counter_cache increment
     │   └─ respond turbo_stream: append to #comments-list + reset form + flash
     └─ invalid? → respond turbo_stream: replace form with errors
```

### Admin flow (moderation)

```
GET /admin/comments
 └─ Admin::CommentsController#index
     ├─ @comments = Comment.includes(:post).order(created_at: :desc)
     ├─ mark Current.user.last_seen_comments_at = Time.current
     └─ render index with Delete buttons per row

DELETE /admin/comments/:id
 └─ destroy + redirect_to admin_comments_path, notice: "Komentar dihapus."
```

### Admin nav badge

```
count = Comment.where(
  "created_at > ?", Current.user&.last_seen_comments_at || Time.at(0)
).count
# render next to "Komentar" link, hide kalau 0
```

---

## Implementation Units

- [x] U1. **Comment model + migrations**

**Goal:** Schema baru buat comments, counter_cache di posts, timestamp last_seen di users. Model Comment dengan associations + validations + URL-body reject.

**Requirements:** R1, R3, R4, R7 (partial — schema support)

**Dependencies:** None

**Files:**
- Create: `db/migrate/<ts>_create_comments.rb`
- Create: `db/migrate/<ts>_add_comments_count_to_posts.rb`
- Create: `db/migrate/<ts>_add_last_seen_comments_at_to_users.rb`
- Create: `app/models/comment.rb`
- Modify: `app/models/post.rb` (add `has_many :comments, dependent: :destroy`)
- Test: `test/models/comment_test.rb`

**Approach:**
- Schema comments: `post_id` (fk + index + not null), `name` (string), `body` (text), `ip_address`, `user_agent`, timestamps. Compound index `(post_id, created_at)` untuk ordered query di post show.
- `comments_count` integer default 0 not null di posts; `reset_counters` untuk posts yang sudah ada (empty karena belum ada comment, aman).
- `last_seen_comments_at` nullable datetime di users.
- Model validations: `name` presence + length ≤ 60; `body` presence + length ≤ 2000 + custom `no_urls_in_body` validator rejecting `http(s)://` / `www.` matches. Associations: `belongs_to :post, counter_cache: true`.

**Patterns to follow:**
- Migration style: `app/models/post.rb` (existing Post migration) — snake_case, fk dengan `foreign_key: true`.
- Validation style: presence + custom validate method (mirip `body_must_be_present` di `Post`).

**Test scenarios:**
- Happy path: valid comment (name + body) saves under a post, increments `post.comments_count`.
- Edge case: name 60 chars valid, 61 chars invalid with specific error.
- Edge case: body 2000 chars valid, 2001 chars invalid.
- Edge case: body yang cuma whitespace → invalid (presence fail).
- Error path: body contains `http://example.com` → invalid dengan error key `:body` pesan "Link nggak bisa dimasukin di komentar ya.".
- Error path: body contains `www.foo.com` → invalid.
- Error path: body `HTTPS://FOO.COM` (uppercase) → invalid (case-insensitive).
- Integration: `post.destroy` menghapus semua comment miliknya (`dependent: :destroy`).
- Integration: creating + destroying comments menjaga `comments_count` sinkron.

**Verification:**
- `bin/rails db:migrate` sukses; `schema.rb` menunjukkan 3 kolom baru.
- Semua test di `test/models/comment_test.rb` lulus.
- `Post.new.comments` returns association relation.

---

- [x] U2. **Public comment posting (controller + routes + spam defenses)**

**Goal:** Endpoint `POST /blog/:slug/comments` yang menerima submission, menjalankan honeypot + rate limit + validations, dan balikin Turbo Stream response.

**Requirements:** R1, R3, R4

**Dependencies:** U1

**Files:**
- Create: `app/controllers/comments_controller.rb`
- Modify: `config/routes.rb` (nested `resources :comments, only: :create` di bawah blog slug route)
- Test: `test/controllers/comments_controller_test.rb`

**Approach:**
- Controller: `allow_unauthenticated_access only: :create` (inherit concern dari ApplicationController). Action `create` cari post via `Post.published.find_by!(slug:)`; bangun comment via `@post.comments.build(comment_params)`, isi `ip_address = request.remote_ip` + `user_agent = request.user_agent`.
- Rate limit Rails 8:
  - `rate_limit to: 1, within: 1.minute, only: :create, with: -> { head :too_many_requests }`
  - `rate_limit to: 5, within: 1.hour, only: :create, with: -> { head :too_many_requests }`
  - Key: `request.remote_ip` (default).
- Honeypot: strong params nggak whitelist `website_url`, tapi controller nge-check `params[:comment][:website_url].present?` → kalau ada → `head :no_content` (204), nggak simpan, nggak kasih feedback.
- Respond: `format.turbo_stream` saat sukses (append to `#comments-list`, replace `#comment-form`, flash success); `format.html` redirect fallback. Saat invalid, Turbo Stream replace form dengan errors.
- Route baru: `resources :comments, only: :create, path: "blog/:post_slug/comments"` — atau nested di bawah custom route. Prefer satu helper path: `post_comments_path(post.slug)`.

**Patterns to follow:**
- `app/controllers/admin/posts_controller.rb` — controller compact + Bahasa Indonesia flash.
- `app/controllers/concerns/authentication.rb` — `allow_unauthenticated_access` class method.

**Test scenarios:**
- Happy path: POST valid params dengan Accept turbo-stream → 200, comment saved, turbo_stream body includes append + form reset.
- Happy path: POST valid params dengan HTML accept → 302 redirect ke post page dengan flash success.
- Edge case: post draft (published_at nil) → 404, no comment saved.
- Edge case: slug nggak ada → 404.
- Error path: body kosong → 422, form re-rendered dengan error message.
- Error path: body berisi URL → 422, form re-rendered dengan error message yang jelas.
- Error path: honeypot `website_url` terisi → 204 no content, comment NOT saved, rate limit counter NOT affected.
- Error path: 2 request dalam 1 menit dari IP yang sama → request kedua 429.
- Error path: 6 request dalam 1 jam → request ke-6 429.
- Integration: sukses create nge-trigger counter_cache increment (cek `post.reload.comments_count`).

**Verification:**
- Controller tests lulus.
- Manual: submit form dari `/blog/:slug` di browser → comment tampil via Turbo Stream tanpa full reload.

---

- [x] U3. **Comment list + form + empty state di blog show**

**Goal:** Render comment list, form, dan empty state di `/blog/:slug`, persis di atas CTA WhatsApp. Turbo-targetable section.

**Requirements:** R2, R8, R1

**Dependencies:** U1, U2

**Files:**
- Modify: `app/views/blog/show.html.erb` (insert comments section sebelum CTA block)
- Create: `app/views/comments/_list.html.erb`
- Create: `app/views/comments/_comment.html.erb`
- Create: `app/views/comments/_form.html.erb`
- Create: `app/views/comments/create.turbo_stream.erb`
- Test: `test/system/blog_comments_test.rb` *(opsional system test — decide pas coding)*

**Approach:**
- Section wrapper: `<section id="comments" class="max-w-2xl mx-auto ...">` dengan heading `"Komentar (<%= @post.comments_count %>)"`.
- `<turbo-frame id="comments-list">` atau `<div id="comments-list">` berisi iterasi `@post.comments.order(:created_at)`; partial `_comment.html.erb` render nama + body + timestamp relatif (mis. "2 jam yang lalu" pake `time_ago_in_words`).
- Empty state tampil kalau `comments_count == 0` — copy: *"Belum ada komentar. Jadi yang pertama cerita."* dengan styling muted italic.
- `<div id="comment-form">` berisi `_form.html.erb` — form dengan `Komentar Baru`, field Nama + textarea Komentar + honeypot (`website_url`, hidden via `class="hidden"` absolute left -9999px), submit button Indonesian casual.
- `create.turbo_stream.erb`: 3 turbo_stream actions — `append` ke `#comments-list`, `update` `#comment-form` dengan form kosong, `update` `#comments-heading` dengan counter baru.
- Styling ngikut tokens post body: font-sans untuk form, font-sans untuk comment body, serif untuk headings. Spacing konsisten dengan CTA block berikutnya.

**Patterns to follow:**
- `app/views/blog/show.html.erb` max-w-2xl prose pattern.
- `app/views/blog/index.html.erb` card styling sebagai referensi token.
- Turbo Stream sintaks standard Rails 8.

**Test scenarios:**
- Happy path (system test atau request test): buka post tanpa comments → lihat empty state copy.
- Happy path: buka post dengan 3 comments → lihat 3 entries oldest-first dengan nama + body + timestamp.
- Happy path: submit form valid → comment baru muncul di bawah tanpa page reload; form reset; heading count naik.
- Error path: submit form dengan body kosong → form re-render dengan error message, comment existing nggak ilang.
- Edge case: comment body yang punya newline render dengan `simple_format` atau `<br>` (bukan raw HTML).
- Edge case: nama commenter yang punya `<script>` (XSS attempt) ter-escape dengan benar (Rails auto).

**Verification:**
- Buka `/blog/:slug` di browser, lihat section komentar di atas CTA WA.
- Submit valid comment → tampil tanpa reload.
- Konten commenter ter-escape (cek view-source).

---

- [x] U4. **Comment count di blog index cards**

**Goal:** Tampilkan `<N komentar>` di meta line card di `/blog` sebagai signal social proof sebelum klik.

**Requirements:** R7

**Dependencies:** U1

**Files:**
- Modify: `app/views/blog/index.html.erb`
- Test: covered oleh existing blog controller tests *(atau tambah assertion di test/controllers/blog_controller_test.rb kalau ada)*

**Approach:**
- Ubah meta line di card: `<category> · <date>` → `<category> · <date> · <N komentar>` (hanya tampil kalau `post.comments_count > 0`).
- Gunakan `post.comments_count` (counter_cache) — tidak trigger query tambahan.
- Copy: `"<%= pluralize(post.comments_count, 'komentar') %>"` atau manual `"<%= post.comments_count %> komentar"` (Indonesian punya plural yang sama).

**Patterns to follow:**
- Span meta existing di `app/views/blog/index.html.erb:27-30`.

**Test scenarios:**
- Happy path: post dengan 0 comment → meta line tanpa segmen "komentar".
- Happy path: post dengan 3 comment → meta line memuat "3 komentar".
- Edge case: counter_cache di-reset → displayed count tetap sesuai `comments_count` column.

**Verification:**
- Buka `/blog` di browser, confirm meta line sesuai.
- No N+1 query (cek log dev — harusnya cuma 1 SELECT posts).

---

- [x] U5. **Admin moderation surface**

**Goal:** `/admin/comments` dengan list semua comment (newest first), delete button per row, tab nav.

**Requirements:** R5, R9

**Dependencies:** U1

**Files:**
- Create: `app/controllers/admin/comments_controller.rb`
- Create: `app/views/admin/comments/index.html.erb`
- Modify: `config/routes.rb` (tambah `resources :comments, only: %i[index destroy]` di namespace admin)
- Modify: `app/views/layouts/admin.html.erb` (tambah nav link "Komentar")
- Test: `test/controllers/admin/comments_controller_test.rb`

**Approach:**
- Controller extends `Admin::BaseController` (auto auth + layout).
- `index`: `@comments = Comment.includes(:post).order(created_at: :desc)` (no pagination di v1 — asumsi volume rendah; bisa ditambah nanti kalau bottleneck).
- Index action juga update `Current.user.update_column(:last_seen_comments_at, Time.current)` (skip callback, skip validation, one-SQL). Ini bagian dari U6.
- `destroy`: `Comment.find(params[:id]).destroy` → `redirect_to admin_comments_path, notice: "Komentar dihapus.", status: :see_other`.
- View: table minimal — Post (linked), Nama, Komentar (truncated 100 chars dengan tooltip full), IP, Created (`l(..., format: :long)`), Delete button (`button_to` confirm "Yakin hapus komentar ini?").
- Admin nav: tambah `<%= link_to "Komentar", admin_comments_path %>` setelah Posts.

**Patterns to follow:**
- `app/controllers/admin/posts_controller.rb` style (set_post, redirect_to + notice Indonesian, `status: :see_other`).
- Admin layout nav existing.

**Test scenarios:**
- Happy path (authenticated): GET `/admin/comments` → 200, semua comment tampil newest-first.
- Happy path: DELETE `/admin/comments/:id` → comment hilang, redirect dengan notice.
- Edge case: unauthenticated GET → redirect ke login.
- Edge case: destroy nge-decrement `post.comments_count`.
- Integration: index action nge-update `Current.user.last_seen_comments_at` (cek via user.reload).

**Verification:**
- Login, buka `/admin/comments`, lihat semua comment, bisa delete.
- Log out state → nggak bisa akses.

---

- [x] U6. **Unread badge di admin nav**

**Goal:** Tampilkan badge angka di nav admin yang menunjukkan jumlah comment baru sejak admin terakhir buka `/admin/comments`. Kalau 0, sembunyikan.

**Requirements:** R6

**Dependencies:** U1, U5

**Files:**
- Modify: `app/views/layouts/admin.html.erb` (tambah badge di samping link "Komentar")
- Modify: `app/controllers/admin/base_controller.rb` (helper method `unread_comments_count`) **atau** tambah helper di `app/helpers/admin_helper.rb`
- Test: `test/controllers/admin/base_controller_test.rb` atau inline di existing admin tests

**Approach:**
- Helper method `unread_comments_count`:
  - Kalau `Current.user&.last_seen_comments_at` nil → count semua comments
  - Else → `Comment.where("created_at > ?", Current.user.last_seen_comments_at).count`
- Render: kalau `unread_comments_count > 0`, render span kecil bulat dengan angka pakai token terracotta (mirip notif badge).
- `Admin::CommentsController#index` nge-update `last_seen_comments_at` → badge jadi 0 setelah admin buka page.
- Helper dipanggil per-request di admin layout. Cost = 1 SELECT count per admin page — acceptable untuk single-admin, low traffic.

**Patterns to follow:**
- Admin layout `app/views/layouts/admin.html.erb` nav structure.
- Color tokens `terracotta` / `cream` sudah ada di Tailwind config.

**Test scenarios:**
- Happy path: user tanpa `last_seen_comments_at` (nil) + 3 comment → badge menampilkan "3".
- Happy path: user dengan `last_seen_comments_at = 1.hour.ago` + 2 comment dalam jam terakhir + 5 comment lebih lama → badge "2".
- Happy path: 0 comment baru → badge tidak render (atau `hidden` class).
- Integration: buka `/admin/comments` → `last_seen_comments_at` ter-update → badge jadi 0 setelah redirect/navigation berikutnya.

**Verification:**
- Login sebagai admin, buat comment via public form di tab lain, balik ke admin → badge nambah.
- Klik "Komentar" di nav → setelah page load ulang, badge hilang.

---

## System-Wide Impact

- **Interaction graph:** `Comment` association callbacks — `counter_cache` nge-update `posts.comments_count` tiap create/destroy. `dependent: :destroy` di Post → delete post nge-hapus semua comment miliknya (cascade lewat Rails, bukan DB-level). Perlu integration test buat verifikasi chain bekerja (bukan cuma mock).
- **Error propagation:** `CommentsController#create` boleh fail di 3 layer — rate limit (429), honeypot (204), validation (422). Tidak ada fallback retry; user melihat error inline di form.
- **State lifecycle risks:** Counter cache bisa drift kalau comment dihapus pake `delete_all` (bypass callback). Risk rendah karena admin cuma pake `destroy` via button. Kalau perlu audit, Rails menyediakan `Post.reset_counters(post.id, :comments)`.
- **API surface parity:** Tidak ada interface lain yang expose comment (no JSON API, no Agent/CLI interface di repo ini). OK.
- **Integration coverage:** Test integration wajib — (1) post.destroy → semua comment hilang, (2) comment create → counter_cache naik, (3) comment destroy → counter_cache turun, (4) admin index load → last_seen_comments_at ter-update. Ini cross-layer chain yang mock unit test nggak bisa buktiin.
- **Unchanged invariants:** Blog public controller (`BlogController`) tetep cuma query published posts — scope tidak berubah. Admin posts CRUD tidak berubah. Auth concern tidak berubah. Post model fields tidak berubah kecuali tambah `comments_count` + `has_many :comments`. User model tidak berubah kecuali tambah `last_seen_comments_at`.

---

## Risks & Dependencies

| Risk | Mitigation |
|------|------------|
| Spam bot bypass honeypot | Rate limit 1/min + 5/hour per IP; URL reject. Kalau bocor signifikan (>5/minggu spam visible), tambah Akismet di v2 plan terpisah. |
| Konten jelek visible sebelum admin lihat (auto-publish) | Admin badge real-time saat buka browser; accept risk — ini tradeoff pilihan auto-publish. |
| Counter cache drift | Hanya destroy path yang dipakai (bukan delete_all). Test integration menjamin increment/decrement. Kalau drift kejadian, `Post.reset_counters` restoran. |
| Commenter pakai nama orang lain (impersonation) | Accept — trivial without email/login. Owner manual delete kalau jelas buruk. Tidak worth verifikasi untuk MVP. |
| Pembaca curhat keluhan pesanan di komentar (off-topic) | Form label/placeholder ngarahin: *"Tanya pesanan? Langsung ke WhatsApp ya."* + owner delete. |
| IP-based rate limit nggak efektif pas banyak user share NAT (kantor, sekolah) | Accept untuk MVP. Traffic rendah, tradeoff wajar. Kalau kasus ini muncul, tambah per-session token di v2. |
| XSS via nama / body commenter | Rails auto-escape `<%= @comment.name %>`. Body render via `simple_format` (safe escape + auto `<br>`). **Jangan pake `raw` atau `html_safe`** untuk konten commenter. |

---

## Documentation / Operational Notes

- **PRD update:** setelah launch fitur ini, pindahkan "Komentar publik (anon, moderasi manual)" dari `docs/PRD.md` §6 (nice-to-have) ke §5 (must-have v1) atau bikin section "v1.1 shipped". Out-of-scope item §7.5 juga direvisi.
- **No new deploy-time config.** Solid Cache sudah ada → rate limit works out of box. No SMTP credentials needed. No env var baru.
- **Rollout:** fitur backward-compatible (pure additive). Post existing tetap jalan tanpa comment. Deploy = migrate + restart.
- **Monitoring:** tidak ada. Owner visual check via admin dashboard.

---

## Sources & References

- **Origin document:** [`docs/brainstorms/2026-04-22-blog-comments-requirements.md`](../brainstorms/2026-04-22-blog-comments-requirements.md)
- **PRD context:** [`docs/PRD.md`](../PRD.md) §6 (v2 nice-to-have item "Komentar publik"), §7 (was out-of-scope v1)
- **Existing plan for reference:** [`docs/plans/2026-04-22-001-feat-blog-mvp-plan.md`](./2026-04-22-001-feat-blog-mvp-plan.md)
- **Rails 8 rate_limit:** `ActionController::RateLimiting` — provides `rate_limit to:, within:, only:, with:`
- **Rails counter_cache:** `belongs_to :post, counter_cache: true` + `comments_count` integer column
