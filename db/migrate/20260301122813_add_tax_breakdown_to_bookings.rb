class AddTaxBreakdownToBookings < ActiveRecord::Migration[8.1]
  def change
    add_column :bookings, :tax_breakdown, :jsonb, default: {}
    add_index :bookings, :tax_breakdown, using: :gin
  end
end
