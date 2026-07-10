class CreateProperties < ActiveRecord::Migration[8.1]
  def change
    create_table :properties, id: :uuid do |t|
      t.uuid :organization_id, null: false
      t.uuid :owner_id
      t.string :name, null: false
      t.string :address, null: false
      t.string :city, null: false
      t.string :state, null: false
      t.string :zip_code, null: false
      t.integer :property_type, default: 0, null: false
      t.text :description
      t.decimal :purchase_price, precision: 10, scale: 2

      t.timestamps
    end

    add_index :properties, :organization_id
    add_index :properties, :owner_id
    add_foreign_key :properties, :organizations
    add_foreign_key :properties, :owners, column: :owner_id, optional: true
  end
end
