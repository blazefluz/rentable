class AddClientTaxFields < ActiveRecord::Migration[8.1]
  def change
    add_reference :clients, :tax_rate, foreign_key: true, index: true
    add_column :clients, :tax_exempt, :boolean, default: false, null: false
    add_column :clients, :tax_exempt_id, :string
    add_column :clients, :tax_exempt_reason, :string

    # Add index for filtering tax-exempt clients
    add_index :clients, [:company_id, :tax_exempt]
  end
end
