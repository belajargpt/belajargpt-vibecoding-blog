module Admin
  class PostsController < BaseController
    before_action :set_post, only: %i[ edit update destroy ]

    def index
      @posts = Post.order(updated_at: :desc)
    end

    def new
      @post = Post.new
    end

    def create
      @post = Post.new(post_params)
      if @post.save
        redirect_to admin_posts_path, notice: "Post tersimpan."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @post.update(post_params)
        redirect_to admin_posts_path, notice: "Post diperbarui."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @post.destroy
      redirect_to admin_posts_path, notice: "Post dihapus.", status: :see_other
    end

    private
      def set_post
        @post = Post.find_by!(slug: params[:id])
      end

      def post_params
        raw = params.require(:post).permit(
          :title, :slug, :excerpt, :category,
          :meta_title, :meta_description,
          :body, :hero_image, :publish
        )
        publish_flag = ActiveModel::Type::Boolean.new.cast(raw.delete(:publish))
        raw[:published_at] = publish_flag ? (@post&.published_at || Time.current) : nil
        raw
      end
  end
end
