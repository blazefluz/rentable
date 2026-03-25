class CreateBookingInspections < ActiveRecord::Migration[7.1]
  def change
    # Main inspection record — one per handover event (checkout or checkin)
    create_table :booking_inspections, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid     :booking_id,      null: false
      t.uuid     :company_id,      null: false
      t.uuid     :conducted_by_id, null: true

      t.integer  :inspection_type,    null: false  # 0=checkout, 1=checkin
      t.integer  :overall_condition,  null: true   # 0=excellent, 1=good, 2=fair, 3=poor, 4=damaged
      t.boolean  :damage_found,       null: false, default: false
      t.text     :notes
      t.string   :signed_by_name
      t.text     :customer_signature
      t.datetime :signed_at
      t.datetime :completed_at
      t.boolean  :deleted,            null: false, default: false

      t.timestamps
    end

    add_foreign_key :booking_inspections, :bookings
    add_foreign_key :booking_inspections, :companies
    add_foreign_key :booking_inspections, :users, column: :conducted_by_id

    add_index :booking_inspections, [:booking_id, :inspection_type], unique: true,
              name: "idx_booking_inspections_unique_per_type"
    add_index :booking_inspections, :company_id
    add_index :booking_inspections, :completed_at

    # Per-item condition record — one per line item per inspection
    create_table :booking_inspection_items, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid    :booking_inspection_id, null: false
      t.uuid    :booking_line_item_id,  null: false
      t.uuid    :product_instance_id,   null: true

      t.integer :condition,    null: true   # mirrors ProductInstance condition enum
      t.boolean :damage_found, null: false, default: false
      t.text    :notes

      t.timestamps
    end

    add_foreign_key :booking_inspection_items, :booking_inspections
    add_foreign_key :booking_inspection_items, :booking_line_items
    add_foreign_key :booking_inspection_items, :product_instances

    add_index :booking_inspection_items,
              [:booking_inspection_id, :booking_line_item_id],
              unique: true,
              name: "idx_inspection_items_unique"
  end
end
