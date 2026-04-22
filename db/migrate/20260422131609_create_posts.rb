class CreatePosts < ActiveRecord::Migration[8.1]
  def change
    create_table :posts do |t|
      t.string :title, null: false
      t.string :slug, null: false
      t.string :excerpt
      t.string :meta_title
      t.string :meta_description
      t.string :category, null: false
      t.datetime :published_at

      t.timestamps
    end
    add_index :posts, :slug, unique: true
    add_index :posts, :published_at
    add_index :posts, :category
  end
end
