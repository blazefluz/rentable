class CreatePricingTiers < ActiveRecord::Migration[8.1]
  def change
    create_table :pricing_tiers, id: :uuid do |t|
      t.references :pricing_structure, null: false, foreign_key: true, type: :uuid
      t.integer :min_duration, null: false
      t.integer :max_duration
      t.integer :duration_unit, null: false, default: 0
      t.integer :price_per_unit_cents
      t.string :price_per_unit_currency, default: 'USD'
      t.decimal :price_multiplier, precision: 10, scale: 4
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :pricing_tiers, [:pricing_structure_id, :position]
    add_index :pricing_tiers, [:pricing_structure_id, :min_duration]
  end
end
