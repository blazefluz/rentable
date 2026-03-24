class CreatePricingStructures < ActiveRecord::Migration[8.1]
  def change
    create_table :pricing_structures, id: :uuid do |t|
      t.string :name, null: false
      t.text :description
      t.references :company, null: false, foreign_key: true, type: :bigint
      t.boolean :active, default: true, null: false
      t.datetime :deleted_at

      t.timestamps
    end

    add_index :pricing_structures, [:company_id, :name]
    add_index :pricing_structures, [:company_id, :active]
    add_index :pricing_structures, :deleted_at
  end
end
