---
title: "feat: Blog MVP for Pempek Musi"
type: feat
status: active
date: 2026-04-22
origin: docs/PRD.md
---

# feat: Blog MVP for Pempek Musi

## Overview

Ship v1 of `pempekmusi.com`: the existing landing page + an SEO-friendly blog + a single-admin CMS. Blog is the discovery engine; WhatsApp is the only conversion path. All analytics/tracking is explicitly deferred to v2.

Stack: Rails 8.1.3, Ruby 4.0.3, SQLite + Solid suite, Propshaft, Importmap, Minitest. Rails-conventional throughout — no extra gems unless unavoidable.

---

## Problem Frame

Orang yang nyari pempek asli Palembang di Jabodetabek nggak nemu Pempek Musi di Google. Kami butuh blog SEO-friendly yang ngerank untuk query kuliner Palembang, menceritakan warisan resep tiga generasi, dan mengarahkan pembaca ke WhatsApp. Landing page sudah ada. Tinggal bangun blog + admin CMS + SEO basics + deploy. (see origin: `docs/PRD.md`)

---

## Requirements Trace

- **R1.** Blog index `/blog` dengan grid card (hero image + judul + excerpt + kategori + tanggal), urut terbaru dulu *(origin §5.1)*
- **R2.** Blog post page `/blog/:slug` — hero full-bleed, H1, meta, body rich text, CTA WhatsApp *(origin §5.2)*
- **R3.** Category enum: `cerita`, `resep`, `bahan`, `budaya` *(origin §5.3)*
- **R4.** Admin auth via Rails 8 `bin/rails generate authentication`, single user *(origin §5.4)*
- **R5.** Admin CRUD: ActionText body, Active Storage hero image, draft/published (via `published_at`), slug auto dari title *(origin §5.5)*
- **R6.** SEO: per-page `<title>` + `meta description`, Open Graph tags, dynamic `/sitemap.xml`, `robots.txt` allow-all, H1 sekali per page *(origin §5.6)*
- **R7.** Mobile-first responsive, estetika konsisten landing (Fraunces serif, cuko/terracotta) *(origin §5.7)*

**Success criteria** *(origin §8)*:
- **SC1.** Blog live di `pempekmusi.com/blog` dengan minimal 3 post published
- **SC2.** Admin bisa login + publish post tanpa redeploy
- **SC3.** Terindex di Google Search Console dalam 2 minggu setelah launch
- **SC4.** Lighthouse mobile >90 (Performance, Accessibility, SEO)

---

## Scope Boundaries

- **Online ordering / cart / checkout** — tetap via WhatsApp, out of v1
- **Payment integration** (Mayar, QRIS, Xendit) — out of v1
- **Multi-author blog** — single admin only
- **Customer accounts / login untuk pembaca** — out of v1
- **Komentar publik di post** — v2
- **Analytics / tracking** (WhatsApp click counter, view counter, dashboard) — v2
- **Reservasi meja, image gallery, newsletter, multi-bahasa** — out of v1

### Deferred to Follow-Up Work

- **Phase 5 operational tasks (domain DNS + VPS provisioning + Kamal secrets)**: Covered by U7 at a high level, but VPS hardening details follow the `dhh-vibecoding:vps-basics` skill at execution time, not here.

---

## Context & Research

### Relevant Code and Patterns

- `app/views/home/index.html.erb` — existing landing page with inline `<style>` using Fraunces + CSS variables (`--cream`, `--cuko`, `--terracotta`). Blog views must match this aesthetic.
- `app/controllers/home_controller.rb` — uses `layout false` because the landing page is a complete HTML document. Blog pages will instead use `app/views/layouts/application.html.erb` (needs to be fleshed out) since they need dynamic meta tags.
- `config/routes.rb` — `root "home#index"` already set; add blog + admin routes.
- `app/views/layouts/application.html.erb` — currently minimal; will be the layout for blog + admin pages. Needs `yield :head` for per-page meta tags (already present).
- `test/test_helper.rb` — Minitest with `parallelize` and `fixtures :all`. Tests go to `test/models/`, `test/controllers/`, `test/integration/`.

### Institutional Learnings

- No `docs/solutions/` yet — greenfield project.

### External References

- Rails 8 built-in authentication: `bin/rails generate authentication` ships `User`, `Session`, `SessionsController`, `PasswordsController`, and `Authentication` concern. No Devise needed.
- ActionText & Active Storage ship with Rails and install via `bin/rails action_text:install` and `bin/rails active_storage:install`.
- Sitemap: for <1000 posts, a dynamic `/sitemap.xml` route (Rails view rendering XML) is simpler than the `sitemap_generator` gem.

---

## Key Technical Decisions

- **Auth:** Rails 8 built-in generator, not Devise. Single admin — seed via `bin/rails console`. Public blog does not require login.
- **Category:** Plain string column + Rails `enum` (not a join table). Only 4 fixed values; join table is over-engineering for v1.
- **Slug:** Auto-generated from `title` via `before_validation` callback using `parameterize`. Editable manually on edit form to preserve old URLs if a title changes.
- **Draft vs published:** `published_at:datetime` — `nil` = draft, non-nil = published. Public scopes filter with `where.not(published_at: nil)`. Admin can toggle via form.
- **Hero image:** Active Storage `has_one_attached`. Required for published posts (validation: if `published_at` present, `hero_image` must be attached). Optional for drafts.
- **Rich text:** ActionText `has_rich_text :body`. Default sanitization trusted.
- **Sitemap:** Dynamic route `GET /sitemap.xml` → `SitemapsController#show` rendering `sitemap.xml.builder` from `Post.published`. No gem.
- **Admin URL:** `/admin/posts` via `namespace :admin do resources :posts end`. `Admin::BaseController` inherits `ApplicationController` with `before_action :require_authentication`.
- **Blog URLs:** `/blog` (index) and `/blog/:slug` (show) for SEO — never IDs. Use `to_param` on `Post` to return `slug`.
- **Meta tags:** Thin `MetaTagsHelper` with `page_title(post)`, `page_description(post)`, `page_og_image(post)`. Called from layout `yield :head`. Falls back to site defaults if unset.
- **Test strategy:** DHH-Rails style — Minitest for models + controllers, integration tests for critical flows (admin publish, public read, sitemap). No fixtures beyond what's needed; use `Post.create!` inline.

---

## Open Questions

### Resolved During Planning

- **Q: Devise or Rails 8 built-in auth?** → Rails 8 built-in. Simpler, zero deps. *(PRD §5.4)*
- **Q: Category as enum column or separate Category model?** → enum column. 4 fixed values, no admin CRUD of categories needed.
- **Q: Sitemap gem or hand-rolled?** → hand-rolled via `sitemap.xml.builder`. <1000 posts expected in v1+v2 horizon.
- **Q: Hero image required?** → Required on publish only. Drafts can be saved without.
- **Q: Slug editable after create?** → Yes, but auto-populated from title on create. Preserves flexibility for SEO tuning.

### Deferred to Implementation

- **Exact markup for blog card hover/focus states** — decide while styling, match landing page interaction vocabulary.
- **WhatsApp pre-fill message text on blog posts** — may differ slightly from landing ("Halo, saya baca artikel X di blog…"). Decide during U5 styling.
- **Exact excerpt auto-truncation rule** (if author leaves excerpt empty) — decide during U3: likely `body.to_plain_text.truncate(160, separator: /\s/)`.

---

## Output Structure

```
app/
  controllers/
    admin/
      base_controller.rb          (new)
      posts_controller.rb         (new)
    blog_controller.rb            (new)
    sitemaps_controller.rb        (new)
  helpers/
    meta_tags_helper.rb           (new)
  models/
    post.rb                       (new)
    user.rb                       (generated by auth, modified for seed)
  views/
    admin/
      posts/
        index.html.erb            (new)
        new.html.erb              (new)
        edit.html.erb             (new)
        _form.html.erb            (new)
    blog/
      index.html.erb              (new)
      show.html.erb               (new)
    layouts/
      admin.html.erb              (new)
      application.html.erb        (modify: add meta helpers)
    sitemaps/
      show.xml.builder            (new)
config/
  routes.rb                       (modify: add blog + admin + sitemap routes)
db/
  migrate/
    NNN_create_posts.rb           (new)
    NNN_create_users_and_sessions.rb  (generated by auth)
    NNN_create_active_storage_tables.rb  (generated)
    NNN_create_action_text_tables.rb     (generated)
public/
  robots.txt                      (modify: allow all, reference sitemap)
test/
  models/post_test.rb             (new)
  controllers/admin/posts_controller_test.rb  (new)
  controllers/blog_controller_test.rb         (new)
  controllers/sitemaps_controller_test.rb     (new)
  integration/admin_publish_flow_test.rb      (new)
```

---

## Implementation Units

- [ ] U1. **Rails 8 authentication generator**

**Goal:** Boot admin auth via Rails 8 built-in generator. Seed a single admin user (`owner@pempekmusi.com`).

**Requirements:** R4, SC2

**Dependencies:** None

**Files:**
- Create: generated by `bin/rails generate authentication` — `app/models/user.rb`, `app/models/session.rb`, `app/controllers/sessions_controller.rb`, `app/controllers/passwords_controller.rb`, `app/controllers/concerns/authentication.rb`, migrations
- Modify: `config/routes.rb` (auth routes added by generator; verify)
- Modify: `db/seeds.rb` — create admin user idempotently (`User.find_or_create_by!(email_address: ...)`)

**Approach:**
- Run `bin/rails generate authentication` — accept defaults.
- `bin/rails db:migrate`.
- Add admin seed to `db/seeds.rb`: read email + password from `ENV` with fallback to dev-only defaults.
- Run `bin/rails db:seed` once to create the admin locally.
- Do not protect any routes yet — that happens in U4.

**Patterns to follow:**
- Rails 8 generator output — no customization beyond seed.

**Test scenarios:**
- Happy path: visiting `/session/new` renders the login form with email + password fields.
- Happy path: POST `/session` with seeded admin credentials redirects and sets a session cookie.
- Error path: POST `/session` with bad password re-renders `new` with an error message.
- Edge case: `User.find_or_create_by!` seed runs twice without raising.

**Verification:**
- `bin/rails db:seed` creates one admin user; rerunning does not duplicate.
- Login flow works end-to-end in the browser.

---

- [ ] U2. **Install ActionText + Active Storage**

**Goal:** Make rich text + file attachments available. No UI yet.

**Requirements:** R2, R5

**Dependencies:** U1

**Files:**
- Create: migrations from `bin/rails action_text:install` and `bin/rails active_storage:install`
- Modify: `app/javascript/application.js` (importmap pins added by ActionText installer; verify)
- Modify: `config/storage.yml` (default `local` service already configured; verify)
- Modify: `Gemfile` (installer may add `image_processing`; verify installed)

**Approach:**
- Run `bin/rails action_text:install` — installs trix + ActionText migrations.
- Run `bin/rails active_storage:install` — creates blob/attachment/variant tables.
- `bin/rails db:migrate`.
- Confirm `image_processing` gem is in Gemfile (required for variants); run `bundle install` if installer added it.

**Patterns to follow:**
- Vanilla installers, no customization.

**Test scenarios:**
- Test expectation: none — pure scaffolding. Behavior exercised by U3–U4 tests.

**Verification:**
- `bin/rails db:migrate:status` shows ActionText + Active Storage migrations applied.
- `Rails.application.config.active_storage.service` returns the configured service in console.

---

- [ ] U3. **Post model + associations**

**Goal:** `Post` with all v1 fields, associations, validations, slug auto-gen, category enum, scopes.

**Requirements:** R1, R2, R3, R5

**Dependencies:** U2

**Files:**
- Create: `db/migrate/NNN_create_posts.rb`
- Create: `app/models/post.rb`
- Create: `test/models/post_test.rb`

**Approach:**
- Generate: `bin/rails generate model Post title:string slug:string:uniq excerpt:string meta_title:string meta_description:string category:string published_at:datetime`.
- Add indexes: `slug` unique (from generator), `published_at` for ordering, `category` for filtering (v2 may need it but cheap now).
- In `Post`:
  - `has_rich_text :body`
  - `has_one_attached :hero_image`
  - `enum :category, { cerita: "cerita", resep: "resep", bahan: "bahan", budaya: "budaya" }` — string-backed so future changes don't shift integers.
  - `validates :title, :excerpt, :category, presence: true`
  - Custom validation: `validate :hero_image_required_if_published` and `validate :body_present` (ActionText `body.blank?`).
  - `before_validation :generate_slug` — from `title.parameterize`, only if `slug` blank. Retry with `-2`, `-3`, etc. if collision.
  - `scope :published, -> { where.not(published_at: nil).order(published_at: :desc) }`
  - `scope :drafts, -> { where(published_at: nil) }`
  - `def to_param; slug; end`
  - `def published?; published_at.present?; end`
  - Excerpt fallback helper for views: `def display_excerpt; excerpt.presence || body.to_plain_text.truncate(160, separator: /\s/); end`

**Patterns to follow:**
- Fat model, thin controllers (DHH convention).
- String-backed enum for forward-compat.

**Test scenarios:**
- Happy path: `Post.create!(title:, excerpt:, category: "cerita", body: "...")` auto-generates slug from title.
- Happy path: `post.published?` returns false when `published_at` is nil, true when set.
- Happy path: `Post.published` returns only posts with `published_at` set, ordered newest first.
- Happy path: `to_param` returns `slug`.
- Edge case: creating two posts with identical title generates unique slugs (`-2`, `-3` suffix).
- Edge case: `display_excerpt` falls back to first 160 chars of plain-text body when `excerpt` is blank.
- Error path: invalid category rejects save (Rails enum raises `ArgumentError` or adds validation error — confirm behavior in test).
- Error path: attempting to publish a post without `hero_image` attached fails validation.
- Error path: attempting to save a post with blank `body` fails validation.
- Integration: `has_rich_text :body` persists and round-trips HTML via ActionText.
- Integration: `has_one_attached :hero_image` accepts an uploaded fixture file and produces a variant.

**Verification:**
- All model tests pass.
- Can create, update, and destroy a Post via console end-to-end including rich text + hero image.

---

- [ ] U4. **Admin posts CRUD**

**Goal:** Authenticated admin can list, create, edit, publish, unpublish, and delete posts through the browser.

**Requirements:** R4, R5, SC2

**Dependencies:** U3

**Files:**
- Create: `app/controllers/admin/base_controller.rb`
- Create: `app/controllers/admin/posts_controller.rb`
- Create: `app/views/admin/posts/index.html.erb`
- Create: `app/views/admin/posts/new.html.erb`
- Create: `app/views/admin/posts/edit.html.erb`
- Create: `app/views/admin/posts/_form.html.erb`
- Create: `app/views/layouts/admin.html.erb`
- Create: `test/controllers/admin/posts_controller_test.rb`
- Create: `test/integration/admin_publish_flow_test.rb`
- Modify: `config/routes.rb` — `namespace :admin do resources :posts end`

**Approach:**
- `Admin::BaseController < ApplicationController` with `before_action :require_authentication` (from the generated `Authentication` concern) and `layout "admin"`.
- `Admin::PostsController < Admin::BaseController` with `index` / `new` / `create` / `edit` / `update` / `destroy`.
- `PostParams`: title, slug, excerpt, category, meta_title, meta_description, published_at, body, hero_image.
- Index shows drafts + published with a status badge; sort by `updated_at DESC`.
- Form: text inputs, select for category (options from `Post.categories.keys`), file field for hero image, rich text area for body, checkbox "Publish now" that sets `published_at: Time.current` on save (unchecked = nil).
- Admin layout: minimal, single-column, no landing-page CSS. Plain `<link rel="stylesheet" href="admin.css">` not needed — inline `<style>` in the layout for v1 (versi sederhana).
- Redirect after create/update to index with flash.

**Patterns to follow:**
- Rails `resources` conventions.
- Strong params in a private method named `post_params`.

**Test scenarios:**
- Happy path: authenticated admin GET `/admin/posts` renders index listing all posts.
- Happy path: authenticated admin POST `/admin/posts` with valid params creates post, redirects to index with flash.
- Happy path: authenticated admin PATCH `/admin/posts/:id` with `published_at` param publishes a draft.
- Happy path: authenticated admin PATCH `/admin/posts/:id` clearing `published_at` unpublishes.
- Happy path: authenticated admin DELETE `/admin/posts/:id` removes the post.
- Error path: unauthenticated GET `/admin/posts` redirects to `/session/new`.
- Error path: POST with missing title re-renders `new` with errors.
- Error path: PATCH to publish without attached `hero_image` re-renders `edit` with validation error.
- Edge case: creating a post with no excerpt succeeds (auto-derived at display time).
- Integration (publish flow): full round-trip — login → new post form → submit with hero image fixture + rich text body + publish checkbox → follow redirect → post appears in index marked published → visiting `/blog/:slug` (tested in U5) would render it.

**Verification:**
- Admin can complete full create→edit→publish→unpublish→delete cycle in a browser.
- All controller + integration tests pass.

---

- [ ] U5. **Public blog: index, show, and landing nav**

**Goal:** Readers can browse `/blog`, read posts at `/blog/:slug`, and reach the WhatsApp CTA. Landing nav links to blog.

**Requirements:** R1, R2, R7

**Dependencies:** U3 (can overlap with U4 but reads published posts so U3 must land first)

**Files:**
- Create: `app/controllers/blog_controller.rb`
- Create: `app/views/blog/index.html.erb`
- Create: `app/views/blog/show.html.erb`
- Create: `test/controllers/blog_controller_test.rb`
- Modify: `config/routes.rb` — `get "/blog", to: "blog#index"` and `get "/blog/:slug", to: "blog#show", as: :blog_post`
- Modify: `app/views/home/index.html.erb` — add "Blog" link to nav `<ul>`
- Modify: `app/views/layouts/application.html.erb` — flesh out for blog pages with semantic structure

**Approach:**
- `BlogController#index` → `@posts = Post.published`. View renders grid card (hero thumbnail via `image_tag post.hero_image.variant(resize_to_fill: [800, 450])`, title H2, excerpt, category, formatted `published_at`).
- `BlogController#show` → `@post = Post.published.find_by!(slug: params[:slug])` — 404s on draft or missing slug via `RecordNotFound`.
- Blog views use inline `<style>` (matching landing approach for v1) OR reference a shared stylesheet under `app/assets/stylesheets/blog.css`. Decide at implementation time; prefer shared stylesheet if CSS exceeds ~100 lines.
- CSS variables `--cream`, `--cuko`, `--terracotta`, `--muted` copied to blog styles (or extracted to `app/assets/stylesheets/application.css` — decide U5b).
- Blog post page structure per origin §9: hero full-bleed → H1 → meta row → ActionText body (prose width ~640px) → divider → CTA button ("Pesan Pempek Musi via WhatsApp →") linking to the landing's WhatsApp href.
- Landing nav: add `<li><a href="/blog">Blog</a></li>` to existing `<ul>` in `app/views/home/index.html.erb`.

**Patterns to follow:**
- Existing landing page's typographic hierarchy and color tokens.
- Rails `find_by!` for 404-ing on missing.

**Test scenarios:**
- Happy path: GET `/blog` returns 200 and lists only published posts, newest first.
- Happy path: GET `/blog/:slug` for a published post returns 200 and renders title, body, and CTA.
- Error path: GET `/blog/:slug` for a draft post returns 404.
- Error path: GET `/blog/:slug` for a non-existent slug returns 404.
- Edge case: `/blog` with zero published posts renders an empty state (not a 500).
- Edge case: published post without an optional `meta_title` still renders show page successfully.
- Integration: after admin publishes a post via the U4 flow, visiting `/blog` lists it and `/blog/:slug` renders it.

**Verification:**
- Open `/blog` in a browser after publishing a post; click through; tap WhatsApp CTA → opens WhatsApp.
- Landing page nav link to Blog works.
- All blog controller tests pass.

---

- [ ] U6. **SEO: meta tags, Open Graph, sitemap, robots**

**Goal:** Every public page emits a per-page `<title>`, meta description, and OG tags. `/sitemap.xml` lists published posts. `robots.txt` allows everything and references the sitemap.

**Requirements:** R6, SC3, SC4

**Dependencies:** U5

**Files:**
- Create: `app/helpers/meta_tags_helper.rb`
- Create: `app/controllers/sitemaps_controller.rb`
- Create: `app/views/sitemaps/show.xml.builder`
- Create: `test/controllers/sitemaps_controller_test.rb`
- Modify: `app/views/layouts/application.html.erb` — render meta tags from helper; use `yield :head` overrides.
- Modify: `config/routes.rb` — `get "/sitemap.xml", to: "sitemaps#show", defaults: { format: :xml }`
- Modify: `public/robots.txt` — allow all, reference sitemap URL.
- Modify: `app/views/blog/show.html.erb`, `app/views/blog/index.html.erb`, `app/views/home/index.html.erb` — call `content_for :head` to override defaults.

**Approach:**
- `MetaTagsHelper` exposes: `page_title(suffix = nil)`, `page_description(text)`, `page_og(title:, description:, image_url: nil, url:, type: "website")`.
- Layout `<head>`: default `<title>Pempek Musi — Warisan Rasa Palembang</title>`, meta description, OG tags. Each page can override via `content_for(:page_title) { post.meta_title.presence || post.title }` and same for description.
- Blog show page sets OG image to `url_for(post.hero_image)` via `rails_blob_url` (absolute URL required for OG).
- `SitemapsController#show` loads `Post.published` and renders `show.xml.builder` with `<urlset>`, `<url>` per post (`<loc>`, `<lastmod>`, `<changefreq>weekly</changefreq>`), plus `/` and `/blog`.
- `robots.txt`: replace Rails default with `User-agent: *\nAllow: /\nSitemap: https://pempekmusi.com/sitemap.xml`.
- Ensure each public page has exactly one `<h1>` — audit landing, blog index, blog show.

**Patterns to follow:**
- Rails `content_for` / `yield` for per-page head content.
- Builder template for XML generation.

**Test scenarios:**
- Happy path: GET `/sitemap.xml` returns 200 with `Content-Type` `application/xml`.
- Happy path: sitemap XML includes `<loc>` for `/`, `/blog`, and each published post's `/blog/:slug`.
- Happy path: sitemap `<lastmod>` reflects the post's `updated_at` in W3C datetime format.
- Happy path: GET `/blog/:slug` HTML response contains `<title>` matching `post.meta_title` (or `post.title` when meta_title blank).
- Happy path: GET `/blog/:slug` response contains `og:title`, `og:description`, `og:image`, `og:url` meta tags.
- Edge case: sitemap excludes draft posts.
- Edge case: sitemap with zero published posts still returns 200 with a valid empty `<urlset>`.
- Edge case: post without `meta_description` falls back to `display_excerpt` in the meta description tag.
- Edge case: `robots.txt` response contains `Sitemap:` directive pointing at the canonical host.

**Verification:**
- View-source of landing, `/blog`, and a post page each shows complete meta + OG tags.
- `curl -I https://pempekmusi.com/sitemap.xml` returns 200 `application/xml`.
- All three public pages have exactly one `<h1>` (manual audit).

---

- [ ] U7. **Launch: domain, Kamal deploy, seed posts**

**Goal:** `pempekmusi.com` resolves to the app, 3 seed posts are live, sitemap submitted to Google Search Console.

**Requirements:** SC1, SC3, SC4

**Dependencies:** U6

**Files:**
- Modify: `config/deploy.yml` — set host, domain, registry credentials via `.kamal/secrets`
- Modify: `.kamal/secrets` — fill in registry + server SSH values (do **not** commit plaintext secrets; use `KAMAL_REGISTRY_PASSWORD` env)
- Modify: `config/environments/production.rb` — set `config.hosts << "pempekmusi.com"` if needed

**Approach:**
- Provision VPS per `dhh-vibecoding:vps-basics` skill (deploy user, SSH keys, UFW, Docker, swap).
- Point `pempekmusi.com` A record at VPS IP. Kamal Proxy handles Let's Encrypt TLS.
- `kamal setup` → `kamal deploy`.
- SSH-run seed command in production to create admin user (reading `ADMIN_EMAIL` + `ADMIN_PASSWORD` from Kamal secrets). Do **not** commit credentials.
- Log in to `/session/new` in production and write 3 seed posts — one per category: `cerita`, `resep`, `budaya`. Use real content, real hero images.
- Verify `pempekmusi.com`, `pempekmusi.com/blog`, `pempekmusi.com/sitemap.xml` all respond 200 over HTTPS.
- Add `pempekmusi.com` to Google Search Console, verify ownership, submit sitemap.
- Run Lighthouse mobile audit on `/` and `/blog/:slug`; target >90 all categories.

**Patterns to follow:**
- Vanilla Kamal 2 deployment. No customization beyond hostname/domain.

**Test scenarios:**
- Test expectation: none — operational rollout. Verification is manual sanity checking.

**Verification:**
- HTTPS resolves on `pempekmusi.com` with valid Let's Encrypt cert.
- 3 posts published and visible at `/blog`.
- Sitemap submitted in Google Search Console; no crawl errors reported.
- Lighthouse mobile score >90 on Performance, Accessibility, Best Practices, SEO.

---

## System-Wide Impact

- **Interaction graph:** `ApplicationController` → (new) `Admin::BaseController` (auth-gated) and `BlogController` (public). `HomeController` unchanged. `SitemapsController` reads `Post.published` only.
- **Error propagation:** `Post.published.find_by!(slug:)` → `ActiveRecord::RecordNotFound` → Rails 404. Admin unauth → `require_authentication` redirects to `/session/new`.
- **State lifecycle risks:** Deleting a post with attachments — Active Storage purges attached blobs on `destroy` (default behavior). Confirm in U4 tests.
- **API surface parity:** No external API. Only HTML + one XML endpoint (sitemap).
- **Integration coverage:** U4 integration test covers admin publish → U5 public read flow end-to-end; U6 tests cover meta tags and sitemap; U7 verification covers production TLS + crawlability.
- **Unchanged invariants:** Landing page `/` rendering path stays `layout false`. No changes to existing PWA routes, health check `/up`, or any config already present.

---

## Risks & Dependencies

| Risk | Mitigation |
|------|------------|
| ActionText + Active Storage asset pipeline conflicts with Propshaft + Importmap on Rails 8.1 | Run installers and verify assets compile in dev before U4. If broken, consult Rails 8 upgrade notes. |
| Slug collision when editing title after publish breaks inbound Google links | Slug is editable but auto-populated on create only (blank guard). Document in U4: warn admin in form help-text not to change slug after publishing. v2 could add redirects table. |
| Hero image variant generation slow on first request | Active Storage variants are generated lazily; first hit slow but cached. Acceptable for v1 traffic. |
| Ruby 4.0.3 in `.ruby-version` may be a preview/RC; gem compatibility unknown | Confirm `bundle install` succeeds before U1. If gem breakage, pin to last known-good Ruby 3.x in `.ruby-version`. |
| VPS SSH/Kamal misconfig delays launch | Follow `dhh-vibecoding:vps-basics` step-by-step. Test deploy to staging-ish VPS first if available. |
| OG image absolute URL broken behind reverse proxy | Ensure `config.action_controller.default_url_options = { host: "pempekmusi.com", protocol: "https" }` in production. Verify in U7. |

---

## Documentation / Operational Notes

- Update `README.md` after U4 with admin seed instructions and local dev setup (`bin/setup`, `bin/rails db:seed`, `bin/dev`).
- No runbook needed for v1 (single server, Kamal handles rollback via `kamal rollback`).
- Monitoring: none for v1 (analytics dashboard is v2). Manually check logs via `kamal app logs`.

---

## Sources & References

- **Origin document:** [docs/PRD.md](../PRD.md)
- Rails 8 authentication generator: bundled, run `bin/rails generate authentication --help`
- ActionText install: bundled, run `bin/rails action_text:install`
- Active Storage install: bundled, run `bin/rails active_storage:install`
- Kamal 2 docs: https://kamal-deploy.org
- `dhh-vibecoding:vps-basics` skill (for VPS provisioning in U7)
