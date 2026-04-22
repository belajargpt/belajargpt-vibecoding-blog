# Pempek Musi — PRD (v1)

> **Tagline:** Blog yang bikin orang nemu Pempek Musi lewat Google, lalu pesan via WhatsApp.

**Domain:** pempekmusi.com

---

## 1. Problem

Orang yang nyari pempek asli Palembang di Jabodetabek — "pempek Palembang BSD", "cuko asli Palembang", "resep pempek lenjer" — nggak nemu kami di Google. Kami butuh pintu masuk digital yang menceritakan warisan resep tiga generasi, dan mengarahkan pembaca ke WhatsApp untuk pesan.

## 2. Solusi singkat

Landing page (selesai) + blog SEO-friendly di `pempekmusi.com`. Blog jadi mesin discovery; tombol WhatsApp jadi satu-satunya jalur konversi.

## 3. Target user

**Pembaca:** Diaspora Palembang di Jabodetabek (28–55 tahun) + foodies BSD/Serpong yang cari kuliner regional. Datang dari Google search.

**Admin:** Hanya saya (owner). Nulis blog posts di sela jaga warung.

## 4. User journey

**Pembaca:**
1. Google "pempek Palembang BSD" → klik post blog → baca sampai habis
2. Klik logo/nav → landing page → lihat menu
3. Tap **"Pesan via WhatsApp"** → WhatsApp kebuka dengan pesan pre-filled
4. Transaksi lanjut di WhatsApp

**Admin (saya):**
1. Login `/admin` → New Post → isi judul + body + hero image + kategori
2. Publish → post live di `pempekmusi.com/blog/:slug`

## 5. Must-have features (v1)

1. **Blog index** `/blog` — grid post cards (hero image + judul + excerpt + tanggal + kategori), urut terbaru dulu
2. **Blog post page** `/blog/:slug` — hero image, judul, meta (tanggal + kategori), body rich text, CTA WhatsApp di akhir
3. **Categories:** `cerita`, `resep`, `bahan`, `budaya`
4. **Admin auth** — Rails 8 `bin/rails generate authentication`, single user
5. **Admin CRUD posts** — ActionText (rich text), Active Storage (hero image), draft/published status, slug auto dari judul
6. **SEO dasar:**
   - `<title>` + `<meta name="description">` per halaman (kolom `meta_title`, `meta_description` di post)
   - Open Graph tags (og:title, og:description, og:image)
   - `sitemap.xml` auto-generated dari posts published
   - `robots.txt` allow-all
   - Semantic HTML + heading hierarchy benar
7. **Mobile-first responsive** — konsisten dengan estetika landing page (Fraunces serif, warna cuko/terracotta)

## 6. Nice-to-have (v2)

- **WhatsApp click tracking** (table `whatsapp_clicks` + source)
- **Blog post view counter** (increment per open)
- **Analytics dashboard** admin (visits + WA clicks per hari)
- Related posts di post page (berdasarkan kategori)
- Search bar blog
- Newsletter signup
- Komentar publik (anon, moderasi manual)
- Share buttons (WA, X, copy link)

## 7. Out-of-scope (v1)

1. Online ordering / cart / checkout — **tetap via WhatsApp**
2. Payment integration (Mayar, QRIS, dll)
3. Multi-author blog
4. Customer accounts / login untuk pembaca
5. Komentar publik
6. Analytics / tracking (semua masuk v2)
7. Reservasi meja
8. Image gallery per post (satu hero image aja)
9. Newsletter / email list
10. Multi-bahasa

## 8. Success criteria (v1 launch)

- Blog live di `pempekmusi.com/blog` dengan minimal 3 post published
- Admin bisa login dan publish post tanpa deploy ulang
- Terindex di Google Search Console dalam 2 minggu setelah launch
- Lighthouse mobile score >90 (Performance, Accessibility, SEO)
- Nggak ada PR di sini — ukur success pakai feeling dulu (analytics masuk v2)

## 9. Data model & site map

**Site map:**
```
/                     → Landing page (selesai)
/blog                 → Post list
/blog/:slug           → Post detail
/admin                → Login
/admin/posts          → List posts
/admin/posts/new      → Create
/admin/posts/:id/edit → Edit
/sitemap.xml          → Auto-generated
```

**Data model:**
```
Post
  title:string
  slug:string (unique, indexed)
  excerpt:string
  body:rich_text (ActionText)
  hero_image (Active Storage has_one_attached)
  meta_title:string
  meta_description:string
  category:string (enum: cerita, resep, bahan, budaya)
  published_at:datetime (nil = draft)

User (admin)
  email_address:string
  password_digest:string
```

**Blog post layout:**
```
[nav]
[hero image full-bleed, 16:9]
[H1: title]
[meta: date · category]
[body rich text — prose width ~640px]
[divider]
[CTA: "Pesan Pempek Musi via WhatsApp →"]
[footer]
```

---

## 10. Phased build plan

Kerja per-fase, nggak loncat. Tiap fase selesai dulu (bisa dites) sebelum lanjut. Total estimasi ~10 jam kerja.

### Phase 1 — Backend foundation *(±2 jam)*
**Goal:** Post model ada di database, admin bisa login.

- [ ] `bin/rails generate authentication` → User + session controller (Rails 8 built-in)
- [ ] `bin/rails action_text:install`
- [ ] `bin/rails active_storage:install`
- [ ] `bin/rails generate model Post title:string slug:string:uniq excerpt:string meta_title:string meta_description:string category:string published_at:datetime`
- [ ] Di model `Post`: `has_rich_text :body`, `has_one_attached :hero_image`, auto-slug dari title, category enum
- [ ] `bin/rails db:migrate`
- [ ] Seed admin user via `bin/rails console`

**Done =** bisa `Post.create(...)` di console, bisa login di `/session/new`.

### Phase 2 — Admin CRUD *(±3 jam)*
**Goal:** Bisa nulis & publish post dari browser, tanpa console.

- [ ] Namespace `/admin` dengan `before_action :require_authentication`
- [ ] `Admin::PostsController` — index, new, create, edit, update, destroy
- [ ] Form: title, excerpt, kategori (select), hero image upload, ActionText body, meta_title, meta_description, toggle publish
- [ ] Admin layout sederhana (beda dari landing, fokus fungsionalitas)
- [ ] Draft vs published via `published_at` (nil = draft)

**Done =** saya bisa login, tulis post, upload gambar, publish.

### Phase 3 — Public blog *(±2 jam)*
**Goal:** Pembaca bisa baca post di `pempekmusi.com/blog`.

- [ ] `BlogController#index` — `Post.where.not(published_at: nil).order(published_at: :desc)`
- [ ] `BlogController#show` — find by slug, 404 kalau draft
- [ ] View `/blog` — grid card (hero image + judul + excerpt + kategori + tanggal), estetika konsisten landing (Fraunces, cuko, terracotta)
- [ ] View `/blog/:slug` — hero image full-bleed, H1, meta, body rich text, CTA WhatsApp di akhir
- [ ] Update nav landing: tambah link "Blog" ke `/blog`

**Done =** buka `/blog` di browser, klik card, baca post, tap CTA → WhatsApp kebuka.

### Phase 4 — SEO dasar *(±1 jam)*
**Goal:** Google bisa nemu & ranking post.

- [ ] Dynamic `<title>` dari `post.meta_title` (fallback: `post.title`)
- [ ] `<meta name="description">` dari `post.meta_description` (fallback: `post.excerpt`)
- [ ] Open Graph tags: og:title, og:description, og:image (dari hero_image), og:url, og:type
- [ ] Route `/sitemap.xml` → render XML dari `Post.published`
- [ ] `public/robots.txt` — allow all, reference sitemap
- [ ] Pastikan tiap page punya 1 H1, heading hierarchy benar

**Done =** view-source tiap page punya meta tags lengkap, sitemap.xml accessible.

### Phase 5 — Launch *(±2 jam)*
**Goal:** `pempekmusi.com` live dengan 3 post.

- [ ] Point domain `pempekmusi.com` ke VPS (A record)
- [ ] Setup VPS (pakai skill `dhh-vibecoding:vps-basics`)
- [ ] Kamal deploy (`.kamal/` sudah ada, tinggal isi secrets)
- [ ] Tulis 3 seed post: 1 cerita, 1 resep, 1 budaya
- [ ] Submit `sitemap.xml` ke Google Search Console
- [ ] Lighthouse audit mobile — target >90

**Done =** buka `pempekmusi.com/blog` dari HP, baca post, tap WhatsApp, kelar.

---

## How we'll use this PRD

Referensi di setiap prompt:
> *"Based on PRD section 5 item 2, build the blog post page..."*
> *"This drifts into v2 per section 6, let's defer..."*

PRD = source of truth. Kalau berubah, update PRD dulu.
