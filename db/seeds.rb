# Idempotent seeds. Safe to re-run.
# Production: set ADMIN_EMAIL and ADMIN_PASSWORD. Sample posts are skipped.

admin_email = ENV.fetch("ADMIN_EMAIL", "admin@pempekmusi.com")
admin_password = ENV.fetch("ADMIN_PASSWORD") do
  Rails.env.production? ? raise("ADMIN_PASSWORD must be set in production") : "changeme123"
end

User.find_or_create_by!(email_address: admin_email) do |user|
  user.password = admin_password
end

# Sample blog posts — only in development/test. Replace hero images via admin.
if Rails.env.local?
  placeholder_hero = Rails.root.join("test/fixtures/files/hero.png")

  sample_posts = [
    {
      title: "Kenapa Cuko Pempek Musi Direbus Enam Jam",
      category: "cerita",
      excerpt: "Rahasia rasa pempek bukan di ikan, tapi di cuko yang sabar — direbus perlahan dengan gula aren, asam jawa, dan ebi.",
      meta_title: "Rahasia Cuko Pempek Musi — Direbus Enam Jam",
      meta_description: "Cuko yang gelap, pekat, dan berpadu rasa manis-asam-pedas itu bukan kebetulan. Ini cerita enam jam di dapur Pempek Musi.",
      body: <<~HTML,
        <p>Di dapur Pempek Musi, cuko tidak direbus — ia diasuh. Enam jam, di atas api kecil, dengan satu aturan: jangan terburu-buru.</p>
        <h2>Gula aren dulu</h2>
        <p>Kami mulai dari gula aren Sumatera. Bukan merek sembarangan — pemasok kami sudah tiga generasi. Gula aren yang dicetak tebal, wangi karamel yang muncul saat panci baru panas.</p>
        <h2>Asam jawa, bukan cuka</h2>
        <p>Banyak tempat pakai cuka untuk asam. Kami tidak. Asam jawa memberikan kesan "nagih" yang tidak bisa ditiru bumbu buatan pabrik. Asam jawa juga yang membuat cuko Pempek Musi bisa disimpan berhari-hari tanpa rusak rasa.</p>
        <h2>Ebi dan bawang putih</h2>
        <p>Terakhir ebi yang digoreng kering dan bawang putih yang ditumbuk halus. Keduanya masuk di jam ke-lima, ketika cuko sudah hampir jadi. Kalau terlalu awal, aromanya hilang. Kalau terlalu akhir, tidak menyatu.</p>
        <blockquote>"Cuko yang gelap, itu rahasia sebenarnya." — Emak Rusmini, 1968</blockquote>
        <p>Resep ini sudah tiga generasi. Dan kami belum berencana mengubahnya.</p>
      HTML
      published_at: 3.days.ago
    },
    {
      title: "Resep Sederhana Pempek Lenjer di Rumah",
      category: "resep",
      excerpt: "Lima bahan, tiga langkah, dan satu kunci: tepung sagu yang dingin. Berikut cara membuat pempek lenjer yang kenyal dan gurih.",
      meta_title: "Resep Pempek Lenjer untuk Pemula",
      meta_description: "Resep pempek lenjer versi rumahan dari dapur Pempek Musi. Lima bahan utama, tiga langkah, dan satu kunci rahasia.",
      body: <<~HTML,
        <p>Pempek lenjer adalah pempek paling dasar — bentuknya memanjang seperti sosis, teksturnya kenyal, rasanya gurih lembut. Kalau Anda baru mau coba bikin pempek di rumah, mulai dari sini.</p>
        <h2>Bahan</h2>
        <ul>
          <li>500 gram ikan tenggiri giling, dingin</li>
          <li>400 gram tepung sagu tani</li>
          <li>200 ml air es</li>
          <li>2 sendok teh garam</li>
          <li>1 sendok teh kaldu bubuk (opsional)</li>
        </ul>
        <h2>Cara membuat</h2>
        <ol>
          <li><strong>Campur basah dulu.</strong> Aduk ikan giling, air es, dan garam sampai rata. Harus dingin — kalau hangat, pempek akan liat.</li>
          <li><strong>Masukkan tepung sagu bertahap.</strong> Aduk pelan dengan tangan, jangan diuleni seperti roti. Berhenti saat adonan masih lembek tapi bisa dibentuk.</li>
          <li><strong>Bentuk dan rebus.</strong> Bentuk silinder sepanjang 10-12 cm. Rebus di air mendidih sampai mengapung (sekitar 15 menit). Angkat, tiriskan.</li>
        </ol>
        <p>Goreng sebentar sebelum disajikan supaya pinggirnya kering. Siram cuko panas-panas. Selesai.</p>
        <h3>Tips dari dapur kami</h3>
        <p>Kalau ikan segar susah dapat, tenggiri beku yang dicairkan perlahan di kulkas (bukan di suhu ruang) juga bagus. Kuncinya dingin — dari ikan sampai air adonan.</p>
      HTML
      published_at: 2.days.ago
    },
    {
      title: "Sungai Musi, Tempat Pempek Lahir",
      category: "budaya",
      excerpt: "Sebelum jadi jajanan kaki lima di seluruh Indonesia, pempek adalah makanan nelayan. Cerita singkat asal-usulnya.",
      meta_title: "Asal-Usul Pempek dari Sungai Musi Palembang",
      meta_description: "Dari mana datangnya pempek? Cerita singkat tentang Sungai Musi, nelayan tenggiri, dan pengaruh kuliner Tionghoa yang menjadikannya ikon Palembang.",
      body: <<~HTML,
        <p>Setiap sore di tepi Sungai Musi, perahu nelayan pulang membawa tenggiri. Ikan-ikan itu harus diolah cepat — kalau tidak, busuk sebelum pasar pagi. Dari situlah pempek lahir.</p>
        <h2>Dari "apek" ke "pempek"</h2>
        <p>Kata "pempek" berasal dari panggilan "apek" — sebutan hormat untuk lelaki tua Tionghoa di Palembang. Konon, seorang apek tua yang sudah bosan makan ikan goreng mulai mencampur ikan gilingnya dengan tepung sagu, lalu merebusnya. Hasilnya: camilan yang tahan lebih lama dan bisa dijual keliling.</p>
        <h2>Sagu, bukan tapioka</h2>
        <p>Palembang dekat dengan Bangka dan Belitung — sumber sagu terbaik Nusantara. Tepung sagu tani memberi tekstur kenyal yang khas, berbeda dengan tapioka yang lebih keras. Ini salah satu alasan pempek autentik selalu dari daerah Sumatera Selatan.</p>
        <h2>Cuko: kontribusi lokal</h2>
        <p>Kalau ikan-sagu adalah warisan migran, cuko adalah kontribusi asli Palembang. Gula aren Sumatera, asam jawa, ebi, dan bawang putih — campuran yang tidak ada duanya di dapur Asia lain.</p>
        <p>Di Pempek Musi, kami menjaga cerita ini. Setiap piring yang kami sajikan membawa jejak sungai, perahu, dan dapur-dapur kecil di tepi air.</p>
      HTML
      published_at: 1.day.ago
    }
  ]

  sample_posts.each do |attrs|
    next if Post.exists?(slug: attrs[:title].parameterize)

    post = Post.new(attrs)
    post.hero_image.attach(
      io: File.open(placeholder_hero),
      filename: "hero-placeholder.png",
      content_type: "image/png"
    )
    post.save!
    puts "Seeded: #{post.title}"
  end
end
