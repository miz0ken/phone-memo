class CreateCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :categories do |t|
      t.string :title, null: false
      t.integer :visibility, null: false, default: 1
      t.integer :sort_order, null: false

      t.timestamps
    end
  end
end
