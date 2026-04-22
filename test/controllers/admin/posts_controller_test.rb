require "test_helper"

module Admin
  class PostsControllerTest < ActionDispatch::IntegrationTest
    setup do
      @user = users(:one)
      @hero = fixture_file_upload("hero.png", "image/png")
    end

    test "unauthenticated index redirects to login" do
      get admin_posts_path
      assert_redirected_to new_session_path
    end

    test "authenticated index renders" do
      sign_in_as(@user)
      Post.create!(title: "Hello", excerpt: "hi", category: "cerita", body: "<p>hi</p>")
      get admin_posts_path
      assert_response :success
      assert_select "h1", /Posts/
    end

    test "new renders the form" do
      sign_in_as(@user)
      get new_admin_post_path
      assert_response :success
      assert_select "form"
    end

    test "creates a draft post" do
      sign_in_as(@user)
      assert_difference -> { Post.count }, 1 do
        post admin_posts_path, params: {
          post: {
            title: "Draft Post",
            excerpt: "short",
            category: "resep",
            body: "<p>body content</p>"
          }
        }
      end
      created = Post.order(:id).last
      assert_nil created.published_at
      assert_redirected_to admin_posts_path
    end

    test "creates and publishes with hero image" do
      sign_in_as(@user)
      assert_difference -> { Post.count }, 1 do
        post admin_posts_path, params: {
          post: {
            title: "Published Post",
            excerpt: "short",
            category: "resep",
            body: "<p>body content</p>",
            hero_image: @hero,
            publish: "1"
          }
        }
      end
      created = Post.order(:id).last
      assert created.published?
      assert created.hero_image.attached?
    end

    test "publish without hero image re-renders with error" do
      sign_in_as(@user)
      post admin_posts_path, params: {
        post: {
          title: "Broken",
          excerpt: "short",
          category: "bahan",
          body: "<p>body</p>",
          publish: "1"
        }
      }
      assert_response :unprocessable_entity
      assert_select ".errors"
    end

    test "create with missing title re-renders" do
      sign_in_as(@user)
      post admin_posts_path, params: {
        post: { title: "", category: "cerita", body: "<p>x</p>" }
      }
      assert_response :unprocessable_entity
    end

    test "update publishes an existing draft" do
      sign_in_as(@user)
      draft = Post.create!(title: "Still Draft", excerpt: "x", category: "budaya", body: "<p>x</p>")

      patch admin_post_path(draft), params: {
        post: {
          title: draft.title,
          excerpt: draft.excerpt,
          category: draft.category,
          body: "<p>x</p>",
          hero_image: @hero,
          publish: "1"
        }
      }

      assert_redirected_to admin_posts_path
      assert draft.reload.published?
    end

    test "update unpublishes a published post" do
      sign_in_as(@user)
      live = Post.new(title: "Live", excerpt: "x", category: "budaya", body: "<p>x</p>", published_at: 1.day.ago)
      live.hero_image.attach(io: File.open(Rails.root.join("test/fixtures/files/hero.png")), filename: "hero.png", content_type: "image/png")
      live.save!

      patch admin_post_path(live), params: {
        post: {
          title: live.title,
          excerpt: live.excerpt,
          category: live.category,
          body: "<p>x</p>"
        }
      }

      assert_redirected_to admin_posts_path
      assert_not live.reload.published?
    end

    test "destroy removes the post" do
      sign_in_as(@user)
      post = Post.create!(title: "To Delete", excerpt: "x", category: "cerita", body: "<p>x</p>")

      assert_difference -> { Post.count }, -1 do
        delete admin_post_path(post)
      end
      assert_redirected_to admin_posts_path
    end
  end
end
