class AddPricingStructureAndTimePricingToProducts < ActiveRecord::Migration[8.1]
  def change
    add_reference :products, :pricing_structure, foreign_key: true, type: :uuid
    add_column :products, :hourly_price_cents, :integer
    add_column :products, :hourly_price_currency, :string, default: 'USD'
    add_column :products, :monthly_price_cents, :integer
    add_column :products, :monthly_price_currency, :string, default: 'USD'

    add_index :products, [:company_id, :pricing_structure_id]
  end
end
