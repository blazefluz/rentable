class CreateQuotes < ActiveRecord::Migration[8.1]
  def change
    create_table :quotes do |t|
      t.references :company, null: false, foreign_key: true
      t.references :booking, null: false, foreign_key: true
      t.string :quote_number, null: false
      t.date :valid_until
      t.integer :status, default: 0, null: false
      t.text :notes
      t.text :terms
      t.integer :subtotal_cents, default: 0, null: false
      t.string :subtotal_currency, default: 'USD', null: false
      t.integer :tax_cents, default: 0, null: false
      t.string :tax_currency, default: 'USD', null: false
      t.integer :total_cents, default: 0, null: false
      t.string :total_currency, default: 'USD', null: false
      t.datetime :accepted_at
      t.datetime :declined_at
      t.text :decline_reason
      t.datetime :converted_to_booking_at
      t.boolean :deleted, default: false

      t.timestamps
    end

    add_index :quotes, :quote_number, unique: true
    add_index :quotes, :status
  end
end
