class CreateReceipts < ActiveRecord::Migration[8.1]
  def change
    create_table :receipts, id: :uuid do |t|
      t.references :company, null: false, foreign_key: true, type: :bigint
      t.references :booking, null: false, foreign_key: true, type: :bigint
      t.references :payment, null: false, foreign_key: true, type: :bigint
      t.string :receipt_number, null: false
      t.date :issue_date, null: false
      t.integer :amount_cents, default: 0, null: false
      t.string :amount_currency, default: 'USD', null: false
      t.string :payment_method
      t.text :notes
      t.boolean :deleted, default: false, null: false

      t.timestamps
    end

    add_index :receipts, :receipt_number, unique: true
    add_index :receipts, :deleted
  end
end
