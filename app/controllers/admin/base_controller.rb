module Admin
  class BaseController < ApplicationController
    before_action :require_authentication
    layout "admin"

    helper_method :unread_comments_count

    private
      def unread_comments_count
        since = Current.user&.last_seen_comments_at
        since ? Comment.where("created_at > ?", since).count : Comment.count
      end
  end
end
