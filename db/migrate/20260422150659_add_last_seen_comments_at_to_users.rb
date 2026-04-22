class AddLastSeenCommentsAtToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :last_seen_comments_at, :datetime
  end
end
