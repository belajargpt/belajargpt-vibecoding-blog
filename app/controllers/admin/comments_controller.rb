module Admin
  class CommentsController < BaseController
    before_action :set_comment, only: :destroy

    def index
      @comments = Comment.includes(:post).newest_first
      Current.user&.update_column(:last_seen_comments_at, Time.current)
    end

    def destroy
      @comment.destroy
      redirect_to admin_comments_path, notice: "Komentar dihapus.", status: :see_other
    end

    private
      def set_comment
        @comment = Comment.find(params[:id])
      end
  end
end
