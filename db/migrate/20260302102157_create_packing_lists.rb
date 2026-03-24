class CreatePackingLists < ActiveRecord::Migration[8.1]
  def change
    create_table :packing_lists, id: :uuid do |t|
      t.references :company, null: false, foreign_key: true, type: :bigint
      t.references :booking, null: false, foreign_key: true, type: :bigint
      t.string :packing_list_number, null: false
      t.date :issue_date, null: false
      t.string :packed_by
      t.string :verified_by
      t.text :notes
      t.integer :status, default: 0, null: false
      t.boolean :deleted, default: false, null: false

      t.timestamps
    end

    add_index :packing_lists, :packing_list_number, unique: true
    add_index :packing_lists, :status
    add_index :packing_lists, :deleted
  end
end
