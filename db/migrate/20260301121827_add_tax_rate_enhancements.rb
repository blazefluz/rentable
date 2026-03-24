class AddTaxRateEnhancements < ActiveRecord::Migration[8.1]
  def change
    # Add application method for tax calculation behavior
    add_column :tax_rates, :application_method, :integer, default: 0, null: false

    # Add is_default flag for default tax profiles
    add_column :tax_rates, :is_default, :boolean, default: false, null: false

    # Add scope flags
    add_column :tax_rates, :is_product_default, :boolean, default: false, null: false
    add_column :tax_rates, :is_customer_default, :boolean, default: false, null: false

    # Add description for tax profile
    add_column :tax_rates, :description, :text

    # Add indexes for common queries
    add_index :tax_rates, [:company_id, :is_default]
    add_index :tax_rates, [:company_id, :is_product_default]
    add_index :tax_rates, [:company_id, :is_customer_default]
    add_index :tax_rates, [:company_id, :active, :application_method]
  end
end
