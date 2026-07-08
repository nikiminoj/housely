class CreateOwners < ActiveRecord::Migration[8.1]
  def change
    create_table :owners do |t|
      t.string :property
      t.string :unit

      t.timestamps
    end
  end
end
