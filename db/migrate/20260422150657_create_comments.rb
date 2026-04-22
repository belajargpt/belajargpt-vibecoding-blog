class CreateComments < ActiveRecord::Migration[8.1]
  def change
    create_table :comments do |t|
      t.references :post, null: false, foreign_key: true
      t.string :name, null: false
      t.text :body, null: false
      t.string :ip_address
      t.string :user_agent

      t.timestamps
    end

    add_index :comments, [ :post_id, :created_at ]
  end
end
