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
end
