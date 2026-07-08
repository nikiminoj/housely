class CreateUnits < ActiveRecord::Migration[8.1]
  def change
    create_table :units, id: :uuid do |t|
      t.uuid :property_id, null: false
      t.string :unit_number, null: false
      t.integer :status, default: 0, null: false
      t.integer :market_rent_cents, null: false
      t.text :description

      t.timestamps
    end

    add_index :units, :property_id
    add_index :units, [:property_id, :unit_number], unique: true
    add_foreign_key :units, :properties
  end
end
