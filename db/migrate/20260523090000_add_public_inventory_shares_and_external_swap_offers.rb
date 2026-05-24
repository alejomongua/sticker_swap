class AddPublicInventorySharesAndExternalSwapOffers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :public_inventory_share_token, :string
    add_index :users, :public_inventory_share_token, unique: true

    create_table :external_swap_offers do |t|
      t.references :user, null: false, foreign_key: true
      t.string :sender_name, null: false
      t.string :sender_contact, null: false
      t.integer :offered_sticker_ids, array: true, default: [], null: false
      t.integer :requested_sticker_ids, array: true, default: [], null: false
      t.integer :status, default: 0, null: false
      t.datetime :responded_at
      t.text :source_inventory_text, default: "", null: false
      t.timestamps
    end

    add_index :external_swap_offers, [ :user_id, :status ]
  end
end
