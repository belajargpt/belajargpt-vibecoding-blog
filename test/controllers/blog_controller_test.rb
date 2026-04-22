require "test_helper"

class BlogControllerTest < ActionDispatch::IntegrationTest
  def create_published(title:, published_at: 1.day.ago)
    post = Post.new(title: title, excerpt: "x", category: "cerita", body: "<p>#{title} body</p>", published_at: published_at)
    post.hero_image.attach(io: File.open(Rails.root.join("test/fixtures/files/hero.png")), filename: "hero.png", content_type: "image/png")
    post.save!
    post
  end

  test "index renders 200 with empty state when no published posts" do
    get blog_path
    assert_response :success
    assert_select ".post-empty"
  end

  test "index lists published posts newest first and excludes drafts" do
    older = create_published(title: "Older Post", published_at: 3.days.ago)
    newer = create_published(title: "Newer Post", published_at: 1.hour.ago)
    Post.create!(title: "Draft", excerpt: "x", category: "resep", body: "<p>draft</p>")

    get blog_path
    assert_response :success
    assert_select ".post-card h2", count: 2
    assert_select ".post-card h2:first", text: /Newer Post/
    assert_no_match(/Draft/, response.body)
  end

  test "show renders a published post" do
    post = create_published(title: "Published Post")
    get blog_post_path(post.slug)
    assert_response :success
    assert_select "article.post-show h1", text: /Published Post/
    assert_select ".post-cta .btn"
  end

  test "show returns 404 for a draft" do
    draft = Post.create!(title: "Draft Post", excerpt: "x", category: "budaya", body: "<p>draft</p>")
    get blog_post_path(draft.slug)
    assert_response :not_found
  end

  test "show returns 404 for unknown slug" do
    get blog_post_path("nonexistent-slug")
    assert_response :not_found
  end

  test "show renders comments section with empty state when no comments" do
    post = create_published(title: "Empty Comments Post")
    get blog_post_path(post.slug)
    assert_response :success
    assert_select "section#comments"
    assert_select "h2#comments-heading", /Komentar \(0\)/
    assert_select "#comments-empty", /Belum ada komentar/
    assert_select "#comment-form form"
    assert_select "input[name=?]", "comment[name]"
    assert_select "textarea[name=?]", "comment[body]"
    assert_select "input[name=?]", "comment[website_url]"
  end

  test "show renders existing comments oldest-first" do
    post = create_published(title: "With Comments Post")
    post.comments.create!(name: "Anna", body: "Enak banget!", created_at: 2.days.ago)
    post.comments.create!(name: "Budi", body: "Mantap resepnya.", created_at: 1.day.ago)

    get blog_post_path(post.slug)
    assert_response :success
    assert_select "h2#comments-heading", /Komentar \(2\)/
    assert_select "#comments-list article", count: 2
    assert_no_match(/comments-empty/, response.body)

    article_texts = css_select("#comments-list article").map(&:text)
    assert article_texts[0].include?("Anna"), "expected oldest comment (Anna) to render first"
    assert article_texts[1].include?("Budi")
  end

  test "index card omits komentar segment when post has zero comments" do
    create_published(title: "Zero Comments Card")
    get blog_path
    assert_response :success
    assert_no_match(/komentar/i, response.body)
  end

  test "index card shows N komentar when post has comments" do
    post = create_published(title: "Commented Card")
    post.comments.create!(name: "A", body: "body a")
    post.comments.create!(name: "B", body: "body b")
    post.comments.create!(name: "C", body: "body c")

    get blog_path
    assert_response :success
    assert_match(/3 komentar/, response.body)
  end

  test "show escapes HTML in commenter name and body" do
    post = create_published(title: "XSS Guard Post")
    post.comments.create!(name: "<script>alert(1)</script>", body: "<img onerror=x>")

    get blog_post_path(post.slug)
    assert_response :success
    assert_no_match(/<script>alert/, response.body)
    assert_no_match(/<img onerror/, response.body)
  end
end
