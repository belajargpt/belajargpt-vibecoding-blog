require "test_helper"

class CommentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    CommentsController::RATE_LIMIT_STORE.clear

    @post = Post.new(title: "Cuko 6 Jam", excerpt: "x", category: "cerita", body: "<p>Isi</p>", published_at: 1.day.ago)
    @post.hero_image.attach(io: File.open(Rails.root.join("test/fixtures/files/hero.png")), filename: "hero.png", content_type: "image/png")
    @post.save!
  end

  def valid_params(overrides = {})
    { comment: { name: "Bu Rina", body: "Pempeknya juara." }.merge(overrides) }
  end

  test "turbo_stream create renders turbo_stream and persists comment" do
    assert_difference -> { Comment.count }, 1 do
      post post_comments_path(@post.slug),
        params: valid_params,
        headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end
    assert_response :success
    assert_match(/turbo-stream/, response.body)
    assert_match(/Bu Rina/, response.body)
  end

  test "html create redirects back to post with anchor" do
    assert_difference -> { Comment.count }, 1 do
      post post_comments_path(@post.slug), params: valid_params
    end
    assert_redirected_to(/\/blog\/#{@post.slug}#comment-\d+/)
  end

  test "create on a draft post returns 404" do
    draft = Post.create!(title: "Draft", excerpt: "x", category: "bahan", body: "<p>d</p>")
    assert_no_difference -> { Comment.count } do
      post post_comments_path(draft.slug), params: valid_params
    end
    assert_response :not_found
  end

  test "create with unknown slug returns 404" do
    assert_no_difference -> { Comment.count } do
      post post_comments_path("nope-nope"), params: valid_params
    end
    assert_response :not_found
  end

  test "create with blank body re-renders errors via turbo_stream" do
    assert_no_difference -> { Comment.count } do
      post post_comments_path(@post.slug),
        params: valid_params(body: ""),
        headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end
    assert_response :unprocessable_entity
    assert_match(/turbo-stream/, response.body)
  end

  test "create with URL in body is rejected" do
    assert_no_difference -> { Comment.count } do
      post post_comments_path(@post.slug),
        params: valid_params(body: "cek http://spam.com")
    end
    assert_redirected_to(/\/blog\/#{@post.slug}/)
    assert_match(/link/i, flash[:alert])
  end

  test "honeypot trip returns 204 and saves nothing" do
    assert_no_difference -> { Comment.count } do
      post post_comments_path(@post.slug),
        params: valid_params.merge(comment: { name: "Bot", body: "hello", website_url: "http://spam" })
    end
    assert_response :no_content
  end

  test "second request within a minute from same IP is rate-limited" do
    post post_comments_path(@post.slug), params: valid_params
    assert_response :redirect

    assert_no_difference -> { Comment.count } do
      post post_comments_path(@post.slug), params: valid_params(body: "Komentar kedua.")
    end
    assert_response :too_many_requests
  end

  test "increments post.comments_count on success" do
    post post_comments_path(@post.slug), params: valid_params
    assert_equal 1, @post.reload.comments_count
  end
end
