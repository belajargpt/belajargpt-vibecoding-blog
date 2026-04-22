require "test_helper"

class CommentTest < ActiveSupport::TestCase
  def post_for_comments
    @post ||= Post.create!(
      title: "Kapal Selam Isi Telur",
      excerpt: "x",
      category: "resep",
      body: "<p>Resep kapal selam.</p>"
    )
  end

  def valid_attrs(overrides = {})
    { name: "Bu Rina", body: "Pempeknya enak banget!" }.merge(overrides)
  end

  test "valid comment saves and increments post counter_cache" do
    post = post_for_comments
    assert_difference -> { post.reload.comments_count }, 1 do
      assert post.comments.create(valid_attrs).persisted?
    end
  end

  test "name at 60 chars is valid, 61 chars is invalid" do
    c60 = post_for_comments.comments.build(valid_attrs(name: "a" * 60))
    assert c60.valid?

    c61 = post_for_comments.comments.build(valid_attrs(name: "a" * 61))
    assert_not c61.valid?
    assert_includes c61.errors[:name].to_sentence.downcase, "too long"
  end

  test "body at 2000 chars is valid, 2001 is invalid" do
    c2000 = post_for_comments.comments.build(valid_attrs(body: "a" * 2000))
    assert c2000.valid?

    c2001 = post_for_comments.comments.build(valid_attrs(body: "a" * 2001))
    assert_not c2001.valid?
  end

  test "blank body is invalid" do
    c = post_for_comments.comments.build(valid_attrs(body: "   "))
    assert_not c.valid?
    assert_includes c.errors[:body], "can't be blank"
  end

  test "blank name is invalid" do
    c = post_for_comments.comments.build(valid_attrs(name: ""))
    assert_not c.valid?
    assert_includes c.errors[:name], "can't be blank"
  end

  test "body containing http URL is rejected" do
    c = post_for_comments.comments.build(valid_attrs(body: "cek di http://example.com ya"))
    assert_not c.valid?
    assert_includes c.errors[:body].to_sentence, "link"
  end

  test "body containing https URL is rejected" do
    c = post_for_comments.comments.build(valid_attrs(body: "ini https://foo.com keren"))
    assert_not c.valid?
  end

  test "body containing www URL is rejected" do
    c = post_for_comments.comments.build(valid_attrs(body: "kunjungi www.foo.com"))
    assert_not c.valid?
  end

  test "URL rejection is case-insensitive" do
    c = post_for_comments.comments.build(valid_attrs(body: "HTTPS://FOO.COM"))
    assert_not c.valid?
  end

  test "destroying post destroys its comments" do
    post = post_for_comments
    post.comments.create!(valid_attrs)
    post.comments.create!(valid_attrs(name: "Dina"))

    assert_difference -> { Comment.count }, -2 do
      post.destroy
    end
  end

  test "destroying a comment decrements post comments_count" do
    post = post_for_comments
    comment = post.comments.create!(valid_attrs)
    assert_equal 1, post.reload.comments_count

    comment.destroy
    assert_equal 0, post.reload.comments_count
  end

  test "newest_first orders by created_at desc" do
    post = post_for_comments
    a = post.comments.create!(valid_attrs(name: "A", created_at: 2.days.ago))
    b = post.comments.create!(valid_attrs(name: "B", created_at: 1.day.ago))
    assert_equal [ b, a ], post.comments.newest_first.to_a
  end
end
