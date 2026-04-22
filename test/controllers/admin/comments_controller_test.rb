require "test_helper"

module Admin
  class CommentsControllerTest < ActionDispatch::IntegrationTest
    setup do
      @user = users(:one)
      @post = Post.create!(title: "With Comments", excerpt: "x", category: "cerita", body: "<p>body</p>")
      @comment = @post.comments.create!(name: "Bu Rina", body: "Enak banget.")
    end

    test "unauthenticated index redirects to login" do
      get admin_comments_path
      assert_redirected_to new_session_path
    end

    test "unauthenticated destroy redirects to login" do
      assert_no_difference -> { Comment.count } do
        delete admin_comment_path(@comment)
      end
      assert_redirected_to new_session_path
    end

    test "authenticated index renders newest-first" do
      sign_in_as(@user)
      Comment.delete_all
      @post.update_column(:comments_count, 0)
      older = @post.comments.create!(name: "A", body: "old", created_at: 2.days.ago)
      newer = @post.comments.create!(name: "B", body: "new", created_at: 1.hour.ago)

      get admin_comments_path
      assert_response :success
      assert_select "h1", /Komentar/
      assert_select "article", count: 2

      ids_in_order = response.body.scan(/admin\/comments\/(\d+)/).flatten.uniq.map(&:to_i)
      assert_equal newer.id, ids_in_order.first, "expected newest comment first"
    end

    test "index updates last_seen_comments_at on current user" do
      sign_in_as(@user)
      assert_nil @user.reload.last_seen_comments_at

      freeze_time do
        get admin_comments_path
        assert_in_delta Time.current.to_f, @user.reload.last_seen_comments_at.to_f, 1.0
      end
    end

    test "destroy removes the comment" do
      sign_in_as(@user)
      assert_difference -> { Comment.count }, -1 do
        delete admin_comment_path(@comment)
      end
      assert_redirected_to admin_comments_path
    end

    test "destroy decrements post counter_cache" do
      sign_in_as(@user)
      assert_equal 1, @post.reload.comments_count
      delete admin_comment_path(@comment)
      assert_equal 0, @post.reload.comments_count
    end

    test "admin nav shows unread badge when last_seen is nil and comments exist" do
      sign_in_as(@user)
      assert_nil @user.reload.last_seen_comments_at

      get admin_posts_path
      assert_response :success
      assert_select "a[href=?]", admin_comments_path do
        assert_select "span", text: @post.comments.count.to_s
      end
    end

    test "admin nav hides badge when no new comments since last_seen" do
      sign_in_as(@user)
      @user.update!(last_seen_comments_at: 1.hour.from_now)

      get admin_posts_path
      assert_response :success
      assert_select "a[href=?]", admin_comments_path do
        assert_select "span", false, "expected no badge span"
      end
    end

    test "admin nav badge counts only comments after last_seen" do
      sign_in_as(@user)
      @comment.update_column(:created_at, 2.hours.ago)
      @user.update!(last_seen_comments_at: 30.minutes.ago)
      @post.comments.create!(name: "Late", body: "baru", created_at: 10.minutes.ago)

      get admin_posts_path
      assert_response :success
      assert_select "a[href=?]", admin_comments_path do
        assert_select "span", text: "1"
      end
    end

    test "visiting admin comments resets unread badge" do
      sign_in_as(@user)
      get admin_comments_path
      get admin_posts_path
      assert_select "a[href=?]", admin_comments_path do
        assert_select "span", false
      end
    end
  end
end
