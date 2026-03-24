class CreateDeliveryNotes < ActiveRecord::Migration[8.1]
  def change
    create_table :delivery_notes, id: :uuid do |t|
      t.references :company, null: false, foreign_key: true, type: :bigint
      t.references :booking, null: false, foreign_key: true, type: :bigint
      t.string :delivery_note_number, null: false
      t.date :issue_date, null: false
      t.datetime :delivery_date
      t.string :delivered_by
      t.string :received_by
      t.text :signature
      t.text :notes
      t.integer :status, default: 0, null: false
      t.boolean :deleted, default: false, null: false

      t.timestamps
    end

    add_index :delivery_notes, :delivery_note_number, unique: true
    add_index :delivery_notes, :status
    add_index :delivery_notes, :deleted
  end
end
