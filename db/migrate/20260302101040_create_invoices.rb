class CreateInvoices < ActiveRecord::Migration[8.1]
  def change
    create_table :invoices, id: :uuid do |t|
      t.references :company, null: false, foreign_key: true, type: :bigint
      t.references :booking, null: false, foreign_key: true, type: :bigint
      t.string :invoice_number, null: false
      t.date :issue_date, null: false
      t.date :due_date
      t.integer :status, default: 0, null: false
      t.integer :subtotal_cents, default: 0, null: false
      t.string :subtotal_currency, default: 'USD', null: false
      t.integer :tax_cents, default: 0, null: false
      t.string :tax_currency, default: 'USD', null: false
      t.integer :total_cents, default: 0, null: false
      t.string :total_currency, default: 'USD', null: false
      t.integer :paid_cents, default: 0, null: false
      t.string :paid_currency, default: 'USD', null: false
      t.integer :balance_cents, default: 0, null: false
      t.string :balance_currency, default: 'USD', null: false
      t.text :notes
      t.text :terms
      t.text :payment_instructions
      t.boolean :deleted, default: false, null: false

      t.timestamps
    end

    add_index :invoices, :invoice_number, unique: true
    add_index :invoices, :status
    add_index :invoices, :deleted
  end
end
