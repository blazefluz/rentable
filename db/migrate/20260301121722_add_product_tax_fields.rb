class AddProductTaxFields < ActiveRecord::Migration[8.1]
  def change
    add_reference :products, :tax_rate, foreign_key: true, index: true
    add_column :products, :taxable, :boolean, default: true, null: false
    add_column :products, :tax_exempt_reason, :string

    # Add index for common queries
    add_index :products, [:company_id, :taxable]
  end
end
