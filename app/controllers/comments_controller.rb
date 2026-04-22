class CommentsController < ApplicationController
  allow_unauthenticated_access only: :create

  RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new(size: 1.megabyte)

  rate_limit to: 1, within: 1.minute,
    only: :create,
    by: -> { request.remote_ip },
    with: -> { head :too_many_requests },
    store: RATE_LIMIT_STORE,
    name: "comments-minute"

  rate_limit to: 5, within: 1.hour,
    only: :create,
    by: -> { request.remote_ip },
    with: -> { head :too_many_requests },
    store: RATE_LIMIT_STORE,
    name: "comments-hour"

  def create
    return head :no_content if honeypot_tripped?

    @post = Post.published.find_by!(slug: params[:post_slug])
    @comment = @post.comments.build(comment_params)
    @comment.ip_address = request.remote_ip
    @comment.user_agent = request.user_agent

    respond_to do |format|
      if @comment.save
        format.turbo_stream
        format.html { redirect_to blog_post_path(@post.slug, anchor: "comment-#{@comment.id}"), notice: "Komentar terkirim. Makasih ya!" }
      else
        format.turbo_stream { render :create, status: :unprocessable_entity }
        format.html { redirect_to blog_post_path(@post.slug, anchor: "comment-form"), alert: @comment.errors.full_messages.to_sentence }
      end
    end
  end

  private
    def comment_params
      params.require(:comment).permit(:name, :body)
    end

    def honeypot_tripped?
      params.dig(:comment, :website_url).present?
    end
end
