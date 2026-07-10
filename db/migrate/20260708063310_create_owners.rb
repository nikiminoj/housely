class CreateOwners < ActiveRecord::Migration[8.1]
  def change
    create_table :owners, id: :uuid do |t|
      t.uuid :organization_id, null: false
      t.uuid :user_id
      t.string :name, null: false
      t.string :email
      t.string :phone

      t.timestamps
    end

    add_index :owners, :organization_id
    add_index :owners, :user_id
    add_foreign_key :owners, :organizations
    add_foreign_key :owners, :users, optional: true
  end
end
