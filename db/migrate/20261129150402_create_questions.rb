class CreateQuestions < ActiveRecord::Migration[8.1]
  def change
    create_table :questions do |t|
      t.references :category, null: false, foreign_key: true
      t.string :content, null: false
      t.integer :answer_type, null: false
      t.boolean :required, null: false
      t.integer :sort_order, null: false

      t.timestamps
    end
  end
end
