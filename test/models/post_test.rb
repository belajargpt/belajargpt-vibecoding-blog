require "test_helper"

class PostTest < ActiveSupport::TestCase
  def valid_attrs(overrides = {})
    {
      title: "Kenapa Cuko Direbus Enam Jam",
      excerpt: "Cerita singkat tentang cuko",
      category: "cerita",
      body: "<p>Isi artikel tentang cuko.</p>"
    }.merge(overrides)
  end

  def attach_hero(post)
    post.hero_image.attach(
      io: File.open(Rails.root.join("test/fixtures/files/hero.png")),
      filename: "hero.png",
      content_type: "image/png"
    )
  end

  test "auto-generates slug from title on create" do
    post = Post.create!(valid_attrs(title: "Resep Pempek Kapal Selam"))
    assert_equal "resep-pempek-kapal-selam", post.slug
  end

  test "published? reflects published_at presence" do
    draft = Post.new(valid_attrs)
    assert_not draft.published?

    draft.published_at = Time.current
    assert draft.published?
  end

  test "published scope returns only published posts newest first" do
    older = Post.new(valid_attrs(title: "Older", published_at: 2.days.ago))
    attach_hero(older)
    older.save!

    newer = Post.new(valid_attrs(title: "Newer", published_at: 1.hour.ago))
    attach_hero(newer)
    newer.save!

    Post.create!(valid_attrs(title: "Draft"))

    assert_equal [ newer, older ], Post.published.to_a
  end

  test "to_param returns slug" do
    post = Post.create!(valid_attrs(title: "Slug Me"))
    assert_equal "slug-me", post.to_param
  end

  test "duplicate titles produce unique slugs with numeric suffix" do
    Post.create!(valid_attrs(title: "Pempek"))
    second = Post.create!(valid_attrs(title: "Pempek"))
    third = Post.create!(valid_attrs(title: "Pempek"))

    assert_equal "pempek-2", second.slug
    assert_equal "pempek-3", third.slug
  end

  test "display_excerpt falls back to truncated plain-text body when excerpt blank" do
    long_body = "Satu dua tiga empat lima enam tujuh delapan. " * 20
    post = Post.create!(valid_attrs(excerpt: "", body: "<p>#{long_body}</p>"))

    assert post.display_excerpt.length <= 163
    assert post.display_excerpt.start_with?("Satu dua tiga")
  end

  test "rejects invalid category via enum" do
    post = Post.new(valid_attrs)
    assert_raises(ArgumentError) { post.category = "tidak-valid" }
  end

  test "cannot publish without a hero image" do
    post = Post.new(valid_attrs(published_at: Time.current))
    assert_not post.valid?
    assert_includes post.errors[:hero_image], I18n.t("errors.messages.blank")
  end

  test "draft can save without hero image" do
    post = Post.new(valid_attrs)
    assert post.valid?, post.errors.full_messages.inspect
  end

  test "requires body to be present" do
    post = Post.new(valid_attrs(body: ""))
    assert_not post.valid?
    assert_includes post.errors[:body], I18n.t("errors.messages.blank")
  end

  test "persists rich-text body and round-trips HTML" do
    post = Post.create!(valid_attrs(body: "<h2>Judul</h2><p>Isi <strong>tebal</strong>.</p>"))
    reloaded = Post.find(post.id)
    assert_includes reloaded.body.to_s, "<strong>tebal</strong>"
    assert_equal "JudulIsi tebal.", reloaded.body.to_plain_text
  end

  test "accepts a hero image attachment" do
    post = Post.new(valid_attrs(published_at: Time.current))
    attach_hero(post)
    assert post.save, post.errors.full_messages.inspect
    assert post.hero_image.attached?
    assert_equal "hero.png", post.hero_image.filename.to_s
  end
end
