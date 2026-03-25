# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_03_25_100000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"

  create_table "active_storage_attachments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "blob_id"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.uuid "record_id"
    t.string "record_type", null: false
  end

  create_table "active_storage_blobs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "blob_id"
    t.string "variation_digest", null: false
  end

  create_table "addresses", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "address_type"
    t.uuid "addressable_id"
    t.string "addressable_type", null: false
    t.string "city"
    t.uuid "company_id"
    t.string "country"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.boolean "is_primary"
    t.string "postal_code"
    t.string "state"
    t.string "street_line1"
    t.string "street_line2"
    t.datetime "updated_at", null: false
  end

  create_table "asset_assignments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "assigned_to_id"
    t.string "assigned_to_type", null: false
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.datetime "end_date"
    t.uuid "instance_id"
    t.text "notes"
    t.uuid "product_id"
    t.string "purpose"
    t.datetime "returned_date"
    t.datetime "start_date"
    t.integer "status"
    t.datetime "updated_at", null: false
  end

  create_table "asset_flags", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "color"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.text "description"
    t.string "icon"
    t.uuid "instance_id"
    t.string "name"
    t.datetime "updated_at", null: false
  end

  create_table "asset_group_products", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "asset_group_id"
    t.datetime "created_at", null: false
    t.uuid "product_id"
    t.datetime "updated_at", null: false
  end

  create_table "asset_group_watchers", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "asset_group_id"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.boolean "notify_on_change"
    t.datetime "updated_at", null: false
    t.uuid "user_id"
  end

  create_table "asset_groups", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.text "description"
    t.uuid "instance_id"
    t.string "name"
    t.datetime "updated_at", null: false
  end

  create_table "asset_logs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.integer "log_type"
    t.datetime "logged_at"
    t.jsonb "metadata"
    t.uuid "product_id"
    t.datetime "updated_at", null: false
    t.uuid "user_id"
  end

  create_table "booking_comments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "booking_id"
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.boolean "deleted", default: false, null: false
    t.datetime "updated_at", null: false
    t.uuid "user_id"
    t.index ["created_at"], name: "index_booking_comments_on_created_at"
    t.index ["deleted"], name: "index_booking_comments_on_deleted"
  end

  create_table "booking_inspection_items", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "booking_inspection_id", null: false
    t.uuid "booking_line_item_id", null: false
    t.integer "condition"
    t.datetime "created_at", null: false
    t.boolean "damage_found", default: false, null: false
    t.text "notes"
    t.uuid "product_instance_id"
    t.datetime "updated_at", null: false
    t.index ["booking_inspection_id", "booking_line_item_id"], name: "idx_inspection_items_unique", unique: true
  end

  create_table "booking_inspections", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "booking_id", null: false
    t.uuid "company_id", null: false
    t.datetime "completed_at"
    t.uuid "conducted_by_id"
    t.datetime "created_at", null: false
    t.text "customer_signature"
    t.boolean "damage_found", default: false, null: false
    t.boolean "deleted", default: false, null: false
    t.integer "inspection_type", null: false
    t.text "notes"
    t.integer "overall_condition"
    t.datetime "signed_at"
    t.string "signed_by_name"
    t.datetime "updated_at", null: false
    t.index ["booking_id", "inspection_type"], name: "idx_booking_inspections_unique_per_type", unique: true
    t.index ["company_id"], name: "index_booking_inspections_on_company_id"
    t.index ["completed_at"], name: "index_booking_inspections_on_completed_at"
  end

  create_table "booking_line_item_instances", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "booking_line_item_id"
    t.datetime "created_at", null: false
    t.uuid "product_instance_id"
    t.datetime "updated_at", null: false
  end

  create_table "booking_line_items", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "actual_return_date"
    t.uuid "bookable_id"
    t.string "bookable_type", null: false
    t.uuid "booking_id"
    t.text "comment"
    t.datetime "created_at", null: false
    t.integer "days", default: 1, null: false
    t.integer "days_overdue", default: 0
    t.boolean "deleted", default: false, null: false
    t.datetime "delivered_at"
    t.uuid "delivered_by_id"
    t.string "delivery_carrier"
    t.integer "delivery_cost_cents", default: 0
    t.string "delivery_cost_currency", default: "USD"
    t.datetime "delivery_end_date"
    t.uuid "delivery_location_id"
    t.integer "delivery_method", default: 0
    t.text "delivery_notes"
    t.datetime "delivery_start_date"
    t.integer "delivery_status", default: 0
    t.string "delivery_tracking_number"
    t.decimal "discount_percent", precision: 5, scale: 2, default: "0.0"
    t.datetime "expected_return_date"
    t.uuid "fulfillment_location_id"
    t.datetime "late_fee_calculated_at"
    t.integer "late_fee_cents", default: 0
    t.string "late_fee_currency", default: "USD"
    t.uuid "location_transfer_id"
    t.datetime "overdue_notified_at"
    t.datetime "picked_at"
    t.uuid "pickup_location_id"
    t.integer "price_cents", default: 0, null: false
    t.string "price_currency", default: "USD", null: false
    t.integer "quantity", default: 1, null: false
    t.datetime "ready_for_pickup_at"
    t.boolean "requires_transfer", default: false
    t.datetime "signature_captured_at"
    t.boolean "signature_required", default: false
    t.integer "tax_amount_cents"
    t.string "tax_amount_currency"
    t.uuid "tax_rate_id"
    t.boolean "taxable"
    t.integer "transfer_status", default: 0
    t.datetime "updated_at", null: false
    t.integer "workflow_status", default: 0, null: false
    t.index ["actual_return_date"], name: "index_booking_line_items_on_actual_return_date"
    t.index ["days_overdue"], name: "index_booking_line_items_on_days_overdue"
    t.index ["deleted"], name: "index_booking_line_items_on_deleted"
    t.index ["delivery_method"], name: "index_booking_line_items_on_delivery_method"
    t.index ["delivery_start_date"], name: "index_booking_line_items_on_delivery_start_date"
    t.index ["delivery_status"], name: "index_booking_line_items_on_delivery_status"
    t.index ["delivery_tracking_number"], name: "index_booking_line_items_on_delivery_tracking_number"
    t.index ["expected_return_date", "actual_return_date"], name: "index_line_items_on_return_dates"
    t.index ["expected_return_date"], name: "index_booking_line_items_on_expected_return_date"
    t.index ["requires_transfer"], name: "index_booking_line_items_on_requires_transfer"
    t.index ["transfer_status"], name: "index_booking_line_items_on_transfer_status"
    t.index ["workflow_status"], name: "index_booking_line_items_on_workflow_status"
  end

  create_table "booking_templates", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "archived", default: false
    t.jsonb "booking_data", default: {}
    t.string "category"
    t.uuid "client_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.uuid "created_by_id"
    t.boolean "deleted", default: false
    t.text "description"
    t.integer "estimated_duration_days", default: 1
    t.boolean "favorite", default: false
    t.boolean "is_public", default: false
    t.datetime "last_used_at"
    t.string "name", null: false
    t.string "tags", default: [], array: true
    t.integer "template_type", default: 0, null: false
    t.string "thumbnail_url"
    t.datetime "updated_at", null: false
    t.integer "usage_count", default: 0
    t.index ["archived"], name: "index_booking_templates_on_archived"
    t.index ["category"], name: "index_booking_templates_on_category"
    t.index ["deleted"], name: "index_booking_templates_on_deleted"
    t.index ["favorite"], name: "index_booking_templates_on_favorite"
    t.index ["is_public"], name: "index_booking_templates_on_is_public"
    t.index ["tags"], name: "index_booking_templates_on_tags", using: :gin
    t.index ["template_type"], name: "index_booking_templates_on_template_type"
  end

  create_table "bookings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "aging_bucket", default: 0
    t.boolean "archived", default: false, null: false
    t.datetime "booking_confirmed_email_sent_at"
    t.string "campaign_id"
    t.integer "cancellation_deadline_hours", default: 168
    t.decimal "cancellation_fee_percentage", precision: 5, scale: 2, default: "0.0"
    t.integer "cancellation_policy", default: 0, null: false
    t.text "cancellation_reason"
    t.datetime "cancelled_at"
    t.uuid "cancelled_by_id"
    t.uuid "client_id"
    t.uuid "collection_assigned_to_id"
    t.text "collection_notes"
    t.integer "collection_status", default: 0
    t.uuid "company_id"
    t.boolean "converted_from_quote", default: false
    t.datetime "created_at", null: false
    t.string "customer_email", null: false
    t.string "customer_name", null: false
    t.string "customer_phone"
    t.integer "days_past_due", default: 0
    t.decimal "default_discount", precision: 5, scale: 2, default: "0.0"
    t.uuid "default_tax_rate_id"
    t.boolean "deleted", default: false, null: false
    t.datetime "delivery_end_date"
    t.datetime "delivery_start_date"
    t.datetime "end_date", null: false
    t.datetime "equipment_due_notified_at"
    t.datetime "equipment_overdue_notified_at"
    t.integer "grand_total_cents"
    t.string "grand_total_currency"
    t.uuid "instance_id"
    t.text "invoice_notes"
    t.datetime "last_payment_reminder_sent_at"
    t.uuid "lead_id"
    t.string "lead_source"
    t.uuid "manager_id"
    t.text "notes"
    t.date "payment_due_date"
    t.integer "payment_reminder_count", default: 0
    t.uuid "project_type_id"
    t.datetime "quote_approved_at"
    t.uuid "quote_approved_by_id"
    t.text "quote_decline_reason"
    t.datetime "quote_declined_at"
    t.datetime "quote_expires_at"
    t.string "quote_number"
    t.datetime "quote_sent_at"
    t.integer "quote_status", default: 0
    t.text "quote_terms"
    t.integer "quote_valid_days", default: 30
    t.datetime "quote_viewed_at"
    t.uuid "recurring_booking_id"
    t.string "reference_number"
    t.string "referral_code"
    t.integer "refund_amount_cents", default: 0
    t.string "refund_amount_currency", default: "USD"
    t.datetime "refund_processed_at"
    t.integer "refund_status", default: 0
    t.boolean "reverse_charge_applied"
    t.integer "security_deposit_cents"
    t.string "security_deposit_currency", default: "USD"
    t.datetime "security_deposit_refunded_at"
    t.integer "security_deposit_status", default: 0
    t.datetime "start_date", null: false
    t.datetime "start_reminder_sent_at"
    t.integer "status", default: 0, null: false
    t.integer "subtotal_cents"
    t.string "subtotal_currency"
    t.jsonb "tax_breakdown", default: {}
    t.boolean "tax_exempt"
    t.string "tax_exempt_certificate"
    t.text "tax_exempt_reason"
    t.boolean "tax_override"
    t.integer "tax_override_amount_cents"
    t.uuid "tax_override_by_id"
    t.text "tax_override_reason"
    t.integer "tax_total_cents"
    t.string "tax_total_currency"
    t.integer "total_price_cents", default: 0, null: false
    t.string "total_price_currency", default: "USD", null: false
    t.datetime "updated_at", null: false
    t.string "utm_campaign"
    t.string "utm_medium"
    t.string "utm_source"
    t.uuid "venue_location_id"
    t.index ["aging_bucket"], name: "index_bookings_on_aging_bucket"
    t.index ["archived"], name: "index_bookings_on_archived"
    t.index ["cancellation_policy"], name: "index_bookings_on_cancellation_policy"
    t.index ["cancelled_at"], name: "index_bookings_on_cancelled_at"
    t.index ["collection_status"], name: "index_bookings_on_collection_status"
    t.index ["converted_from_quote"], name: "index_bookings_on_converted_from_quote"
    t.index ["customer_email"], name: "index_bookings_on_customer_email"
    t.index ["days_past_due"], name: "index_bookings_on_days_past_due"
    t.index ["deleted"], name: "index_bookings_on_deleted"
    t.index ["delivery_start_date", "delivery_end_date"], name: "index_bookings_on_delivery_start_date_and_delivery_end_date"
    t.index ["equipment_due_notified_at"], name: "idx_bookings_equipment_due_unsent", where: "((equipment_due_notified_at IS NULL) AND (deleted = false))"
    t.index ["equipment_overdue_notified_at"], name: "idx_bookings_equipment_overdue_unsent", where: "((equipment_overdue_notified_at IS NULL) AND (deleted = false))"
    t.index ["payment_due_date"], name: "index_bookings_on_payment_due_date"
    t.index ["quote_expires_at"], name: "index_bookings_on_quote_expires_at"
    t.index ["quote_number"], name: "index_bookings_on_quote_number", unique: true
    t.index ["quote_status"], name: "index_bookings_on_quote_status"
    t.index ["reference_number"], name: "index_bookings_on_reference_number", unique: true
    t.index ["refund_status"], name: "index_bookings_on_refund_status"
    t.index ["security_deposit_status"], name: "index_bookings_on_security_deposit_status"
    t.index ["start_date", "end_date"], name: "index_bookings_on_start_date_and_end_date"
    t.index ["start_reminder_sent_at"], name: "idx_bookings_start_reminder_unsent", where: "((start_reminder_sent_at IS NULL) AND (deleted = false))"
    t.index ["status"], name: "index_bookings_on_status"
    t.index ["tax_breakdown"], name: "index_bookings_on_tax_breakdown", using: :gin
  end

  create_table "business_entities", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.uuid "client_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.string "entity_type"
    t.uuid "instance_id"
    t.string "legal_name"
    t.string "name"
    t.text "notes"
    t.string "tax_id"
    t.datetime "updated_at", null: false
  end

  create_table "client_communications", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "attachment"
    t.uuid "client_id"
    t.datetime "communicated_at"
    t.integer "communication_type"
    t.uuid "company_id"
    t.uuid "contact_id"
    t.datetime "created_at", null: false
    t.integer "direction"
    t.text "notes"
    t.string "subject"
    t.datetime "updated_at", null: false
    t.uuid "user_id"
  end

  create_table "client_metrics", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.decimal "average_rental_duration"
    t.uuid "client_id"
    t.datetime "created_at", null: false
    t.integer "items_rented"
    t.date "metric_date"
    t.integer "rentals_count"
    t.integer "revenue_cents"
    t.string "revenue_currency"
    t.datetime "updated_at", null: false
    t.decimal "utilization_rate"
  end

  create_table "client_segments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.boolean "auto_update"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.jsonb "filter_rules"
    t.string "name"
    t.datetime "updated_at", null: false
  end

  create_table "client_surveys", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "booking_id"
    t.uuid "client_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.text "feedback"
    t.integer "nps_score"
    t.integer "response_time_hours"
    t.integer "satisfaction_score"
    t.datetime "survey_completed_at"
    t.datetime "survey_sent_at"
    t.integer "survey_type"
    t.datetime "updated_at", null: false
    t.boolean "would_recommend"
  end

  create_table "client_taggings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "client_id"
    t.uuid "client_tag_id"
    t.datetime "created_at", null: false
    t.datetime "tagged_at"
    t.uuid "tagged_by_id"
    t.datetime "updated_at", null: false
  end

  create_table "client_tags", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.string "color"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "icon"
    t.string "name"
    t.datetime "updated_at", null: false
  end

  create_table "client_users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.uuid "client_id"
    t.datetime "confirmation_sent_at"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.uuid "contact_id"
    t.datetime "created_at", null: false
    t.datetime "current_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "email"
    t.string "encrypted_password"
    t.string "invite_token"
    t.datetime "invited_at"
    t.datetime "last_sign_in_at"
    t.string "last_sign_in_ip"
    t.string "password_digest"
    t.datetime "password_reset_sent_at"
    t.string "password_reset_token"
    t.jsonb "portal_permissions", default: {}
    t.integer "sign_in_count"
    t.datetime "updated_at", null: false
    t.index ["invite_token"], name: "index_client_users_on_invite_token", unique: true
  end

  create_table "clients", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "account_manager_id"
    t.integer "account_value_cents"
    t.string "account_value_currency", default: "USD"
    t.text "address"
    t.date "approved_credit_date"
    t.boolean "archived", default: false, null: false
    t.integer "average_booking_value_cents"
    t.string "average_booking_value_currency"
    t.integer "churn_risk"
    t.uuid "company_id"
    t.string "company_size"
    t.datetime "created_at", null: false
    t.integer "credit_limit_cents"
    t.string "credit_limit_currency"
    t.text "credit_notes"
    t.integer "credit_status"
    t.jsonb "custom_fields"
    t.boolean "deleted", default: false, null: false
    t.decimal "deposit_percentage"
    t.string "email"
    t.string "facebook_url"
    t.date "first_rental_date"
    t.integer "health_score"
    t.string "industry"
    t.string "instagram_handle"
    t.uuid "instance_id"
    t.datetime "last_activity_at"
    t.date "last_rental_date"
    t.integer "lifetime_value_cents"
    t.string "lifetime_value_currency"
    t.string "linkedin_url"
    t.string "market_segment"
    t.string "name", null: false
    t.text "notes"
    t.integer "outstanding_balance_cents"
    t.string "outstanding_balance_currency"
    t.uuid "parent_client_id"
    t.string "payment_method"
    t.integer "payment_terms_days"
    t.string "phone"
    t.integer "position"
    t.integer "priority", default: 1
    t.integer "priority_level"
    t.boolean "requires_deposit"
    t.string "service_tier"
    t.boolean "tax_exempt", default: false, null: false
    t.string "tax_exempt_id"
    t.string "tax_exempt_reason"
    t.uuid "tax_rate_id"
    t.integer "total_rentals"
    t.string "twitter_handle"
    t.datetime "updated_at", null: false
    t.string "website"
    t.string "website_url"
    t.index ["archived"], name: "index_clients_on_archived"
    t.index ["deleted"], name: "index_clients_on_deleted"
    t.index ["email"], name: "index_clients_on_email"
  end

  create_table "collection_views", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "ip_address"
    t.uuid "product_collection_id"
    t.string "referrer"
    t.string "session_id"
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.uuid "user_id"
    t.datetime "viewed_at"
    t.index ["session_id"], name: "index_collection_views_on_session_id"
    t.index ["viewed_at"], name: "index_collection_views_on_viewed_at"
  end

  create_table "comment_upvotes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "comment_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "user_id"
  end

  create_table "comments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "commentable_id"
    t.string "commentable_type", null: false
    t.text "content"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.uuid "instance_id"
    t.uuid "parent_comment_id"
    t.datetime "updated_at", null: false
    t.integer "upvotes_count"
    t.uuid "user_id"
  end

  create_table "companies", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.text "address"
    t.string "business_email"
    t.string "business_phone"
    t.datetime "created_at", null: false
    t.string "custom_domain"
    t.string "default_currency", default: "USD"
    t.boolean "deleted", default: false, null: false
    t.datetime "deleted_at"
    t.string "logo"
    t.string "name", null: false
    t.string "primary_color", default: "#3B82F6"
    t.string "secondary_color", default: "#10B981"
    t.jsonb "settings", default: {}
    t.integer "status", default: 0, null: false
    t.string "subdomain", null: false
    t.datetime "subscription_cancelled_at"
    t.datetime "subscription_started_at"
    t.integer "subscription_tier", default: 0
    t.string "timezone", default: "UTC"
    t.datetime "trial_ends_at"
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_companies_on_active"
    t.index ["custom_domain"], name: "index_companies_on_custom_domain", unique: true, where: "(custom_domain IS NOT NULL)"
    t.index ["deleted"], name: "index_companies_on_deleted"
    t.index ["status"], name: "index_companies_on_status"
    t.index ["subdomain"], name: "index_companies_on_subdomain", unique: true
  end

  create_table "company_settings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "category", default: "general"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.jsonb "default_value", default: {}
    t.text "description"
    t.boolean "editable", default: true, null: false
    t.string "setting_key", null: false
    t.integer "setting_type", default: 0, null: false
    t.jsonb "setting_value", default: {}
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_company_settings_on_category"
    t.index ["setting_type"], name: "index_company_settings_on_setting_type"
  end

  create_table "contacts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "client_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "decision_maker"
    t.string "email"
    t.string "first_name"
    t.boolean "is_primary"
    t.string "last_name"
    t.string "mobile"
    t.text "notes"
    t.string "phone"
    t.boolean "receives_invoices"
    t.string "title"
    t.datetime "updated_at", null: false
  end

  create_table "contract_signatures", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "accepted_terms", default: false
    t.uuid "contract_id"
    t.datetime "created_at", null: false
    t.boolean "deleted", default: false
    t.string "ip_address"
    t.text "signature_data"
    t.integer "signature_type", default: 0, null: false
    t.datetime "signed_at"
    t.string "signer_email", null: false
    t.string "signer_name", null: false
    t.integer "signer_role", default: 0, null: false
    t.string "terms_version"
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.uuid "user_id"
    t.string "witness_name"
    t.text "witness_signature"
    t.index ["accepted_terms"], name: "index_contract_signatures_on_accepted_terms"
    t.index ["deleted"], name: "index_contract_signatures_on_deleted"
    t.index ["signature_type"], name: "index_contract_signatures_on_signature_type"
    t.index ["signed_at"], name: "index_contract_signatures_on_signed_at"
    t.index ["signer_email"], name: "index_contract_signatures_on_signer_email"
    t.index ["signer_role"], name: "index_contract_signatures_on_signer_role"
  end

  create_table "contracts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "booking_id"
    t.uuid "company_id"
    t.text "content"
    t.string "contract_number"
    t.integer "contract_type", default: 0, null: false
    t.datetime "created_at", null: false
    t.boolean "deleted", default: false
    t.date "effective_date"
    t.date "expiry_date"
    t.string "pdf_file"
    t.boolean "requires_signature", default: true
    t.integer "status", default: 0, null: false
    t.boolean "template", default: false
    t.string "template_name"
    t.string "terms_url"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.jsonb "variables", default: {}
    t.string "version", default: "1.0"
    t.index ["contract_number"], name: "index_contracts_on_contract_number", unique: true
    t.index ["contract_type"], name: "index_contracts_on_contract_type"
    t.index ["deleted"], name: "index_contracts_on_deleted"
    t.index ["effective_date"], name: "index_contracts_on_effective_date"
    t.index ["status"], name: "index_contracts_on_status"
    t.index ["template"], name: "index_contracts_on_template"
    t.index ["template_name"], name: "index_contracts_on_template_name"
  end

  create_table "damage_reports", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "booking_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.uuid "product_id"
    t.integer "repair_cost_cents"
    t.string "repair_cost_currency"
    t.uuid "reported_by_id"
    t.text "resolution_notes"
    t.boolean "resolved", default: false
    t.datetime "resolved_at"
    t.integer "severity", default: 0
    t.datetime "updated_at", null: false
    t.index ["resolved"], name: "index_damage_reports_on_resolved"
    t.index ["severity"], name: "index_damage_reports_on_severity"
  end

  create_table "delivery_notes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "booking_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted", default: false, null: false
    t.string "delivered_by"
    t.datetime "delivery_date"
    t.string "delivery_note_number", null: false
    t.date "issue_date", null: false
    t.text "notes"
    t.string "received_by"
    t.text "signature"
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["deleted"], name: "index_delivery_notes_on_deleted"
    t.index ["delivery_note_number"], name: "index_delivery_notes_on_delivery_note_number", unique: true
    t.index ["status"], name: "index_delivery_notes_on_status"
  end

  create_table "document_number_sequences", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.integer "current_number", default: 1, null: false
    t.string "format_pattern", default: "{prefix}{number}"
    t.string "prefix", default: ""
    t.integer "sequence_type", null: false
    t.datetime "updated_at", null: false
    t.boolean "year_reset", default: false
  end

  create_table "document_templates", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active", default: true
    t.uuid "company_id"
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.text "custom_css"
    t.boolean "deleted", default: false
    t.text "description"
    t.string "name", null: false
    t.integer "template_type", null: false
    t.datetime "updated_at", null: false
    t.jsonb "variables", default: {}
    t.index ["active"], name: "index_document_templates_on_active"
    t.index ["template_type"], name: "index_document_templates_on_template_type"
  end

  create_table "email_campaigns", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.integer "campaign_type"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.integer "delay_hours"
    t.datetime "ends_at"
    t.string "name"
    t.datetime "starts_at"
    t.integer "status"
    t.jsonb "trigger_conditions"
    t.datetime "updated_at", null: false
  end

  create_table "email_queues", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "attempts"
    t.text "body"
    t.text "bounce_reason"
    t.datetime "bounced_at"
    t.datetime "clicked_at"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.datetime "delivered_at"
    t.uuid "email_campaign_id"
    t.uuid "email_sequence_id"
    t.text "error_message"
    t.uuid "instance_id"
    t.datetime "last_attempt_at"
    t.jsonb "metadata"
    t.datetime "opened_at"
    t.string "recipient"
    t.datetime "sent_at"
    t.integer "status"
    t.string "subject"
    t.datetime "unsubscribed_at"
    t.datetime "updated_at", null: false
    t.index ["email_campaign_id"], name: "index_email_queues_on_email_campaign_id"
    t.index ["email_sequence_id"], name: "index_email_queues_on_email_sequence_id"
  end

  create_table "email_sequences", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.text "body_template"
    t.datetime "created_at", null: false
    t.uuid "email_campaign_id", null: false
    t.integer "send_delay_hours"
    t.integer "sequence_number"
    t.text "subject_template"
    t.datetime "updated_at", null: false
    t.index ["email_campaign_id"], name: "index_email_sequences_on_email_campaign_id"
  end

  create_table "email_templates", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.integer "category"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.text "html_body"
    t.string "name"
    t.string "subject"
    t.text "text_body"
    t.datetime "updated_at", null: false
    t.jsonb "variable_schema"
  end

  create_table "expense_budgets", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "budgeted_amount_cents"
    t.string "budgeted_amount_currency"
    t.integer "category"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.date "end_date"
    t.integer "period_type"
    t.date "start_date"
    t.datetime "updated_at", null: false
  end

  create_table "expenses", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "amount_cents"
    t.string "amount_currency"
    t.integer "category"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.date "date"
    t.text "description"
    t.string "invoice_number"
    t.text "notes"
    t.date "payment_date"
    t.string "payment_method"
    t.datetime "updated_at", null: false
    t.string "vendor"
  end

  create_table "financial_reports", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.jsonb "data"
    t.date "end_date"
    t.datetime "generated_at"
    t.uuid "generated_by_id"
    t.integer "period_type"
    t.integer "report_type"
    t.date "start_date"
    t.datetime "updated_at", null: false
  end

  create_table "instances", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.string "name"
    t.uuid "owner_id"
    t.jsonb "settings"
    t.string "subdomain"
    t.datetime "updated_at", null: false
  end

  create_table "insurance_certificates", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "certificate_file"
    t.uuid "company_id"
    t.integer "coverage_amount_cents"
    t.string "coverage_amount_currency"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.date "end_date"
    t.text "notes"
    t.string "policy_number"
    t.uuid "product_id"
    t.string "provider"
    t.date "start_date"
    t.datetime "updated_at", null: false
  end

  create_table "invitation_codes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "code"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.uuid "created_by_id"
    t.integer "current_uses"
    t.boolean "deleted"
    t.datetime "expires_at"
    t.uuid "instance_id"
    t.integer "max_uses"
    t.datetime "updated_at", null: false
  end

  create_table "invoices", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "balance_cents", default: 0, null: false
    t.string "balance_currency", default: "USD", null: false
    t.uuid "booking_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted", default: false, null: false
    t.date "due_date"
    t.string "invoice_number", null: false
    t.date "issue_date", null: false
    t.text "notes"
    t.datetime "overdue_notified_at"
    t.integer "paid_cents", default: 0, null: false
    t.string "paid_currency", default: "USD", null: false
    t.text "payment_instructions"
    t.integer "status", default: 0, null: false
    t.integer "subtotal_cents", default: 0, null: false
    t.string "subtotal_currency", default: "USD", null: false
    t.integer "tax_cents", default: 0, null: false
    t.string "tax_currency", default: "USD", null: false
    t.text "terms"
    t.integer "total_cents", default: 0, null: false
    t.string "total_currency", default: "USD", null: false
    t.datetime "updated_at", null: false
    t.index ["deleted"], name: "index_invoices_on_deleted"
    t.index ["invoice_number"], name: "index_invoices_on_invoice_number", unique: true
    t.index ["overdue_notified_at"], name: "idx_invoices_overdue_unsent", where: "((overdue_notified_at IS NULL) AND (deleted = false))"
    t.index ["status"], name: "index_invoices_on_status"
  end

  create_table "kit_items", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.uuid "kit_id"
    t.uuid "product_id"
    t.integer "quantity", default: 1, null: false
    t.datetime "updated_at", null: false
  end

  create_table "kits", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active", default: true
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.integer "daily_price_cents", default: 0, null: false
    t.string "daily_price_currency", default: "USD", null: false
    t.text "description"
    t.uuid "instance_id"
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_kits_on_active"
  end

  create_table "leads", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "assigned_to_id"
    t.string "company"
    t.uuid "company_id"
    t.datetime "converted_at"
    t.uuid "converted_to_client_id"
    t.datetime "created_at", null: false
    t.string "email"
    t.date "expected_close_date"
    t.integer "expected_value_cents"
    t.string "expected_value_currency"
    t.text "lost_reason"
    t.string "name"
    t.text "notes"
    t.string "phone"
    t.integer "probability"
    t.string "source"
    t.integer "status"
    t.datetime "updated_at", null: false
  end

  create_table "location_histories", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.uuid "location_id"
    t.datetime "moved_at", default: -> { "CURRENT_TIMESTAMP" }
    t.uuid "moved_by_id"
    t.text "notes"
    t.uuid "previous_location_id"
    t.uuid "trackable_id"
    t.string "trackable_type", null: false
    t.datetime "updated_at", null: false
  end

  create_table "location_transfers", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "booking_id"
    t.uuid "booking_line_item_id"
    t.string "carrier"
    t.uuid "company_id"
    t.datetime "completed_at"
    t.uuid "completed_by_id"
    t.datetime "created_at", null: false
    t.boolean "deleted", default: false
    t.datetime "expected_arrival_at"
    t.uuid "from_location_id"
    t.datetime "in_transit_at"
    t.datetime "initiated_at"
    t.uuid "initiated_by_id"
    t.text "notes"
    t.integer "status", default: 0, null: false
    t.uuid "to_location_id"
    t.string "tracking_number"
    t.integer "transfer_type", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["deleted"], name: "index_location_transfers_on_deleted"
    t.index ["status"], name: "index_location_transfers_on_status"
    t.index ["transfer_type"], name: "index_location_transfers_on_transfer_type"
  end

  create_table "locations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "address"
    t.boolean "archived", default: false, null: false
    t.string "barcode"
    t.uuid "client_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted", default: false, null: false
    t.uuid "instance_id"
    t.string "name", null: false
    t.text "notes"
    t.uuid "parent_id"
    t.datetime "updated_at", null: false
    t.index ["archived"], name: "index_locations_on_archived"
    t.index ["barcode"], name: "index_locations_on_barcode", unique: true
    t.index ["deleted"], name: "index_locations_on_deleted"
  end

  create_table "maintenance_jobs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "actions_taken"
    t.decimal "actual_duration_hours"
    t.uuid "assigned_to_id"
    t.boolean "auto_generate"
    t.uuid "company_id"
    t.datetime "completed_date"
    t.integer "cost_cents"
    t.string "cost_currency"
    t.datetime "created_at", null: false
    t.integer "day_of_month"
    t.integer "day_of_week"
    t.boolean "deleted"
    t.text "description"
    t.decimal "estimated_duration_hours"
    t.text "findings"
    t.uuid "instance_id"
    t.boolean "is_recurring"
    t.date "last_generated_date"
    t.integer "maintenance_type"
    t.date "next_occurrence_date"
    t.text "notes"
    t.datetime "notified_at"
    t.jsonb "parts_used"
    t.integer "priority"
    t.text "procedure_notes"
    t.uuid "product_id"
    t.integer "recurrence_interval"
    t.string "recurrence_pattern"
    t.jsonb "required_parts"
    t.datetime "scheduled_date"
    t.integer "status"
    t.string "title"
    t.jsonb "total_cost_breakdown"
    t.datetime "updated_at", null: false
  end

  create_table "maintenance_logs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "completed_at", null: false
    t.datetime "created_at", null: false
    t.uuid "maintenance_schedule_id"
    t.text "notes"
    t.uuid "performed_by_id"
    t.datetime "updated_at", null: false
    t.index ["completed_at"], name: "index_maintenance_logs_on_completed_at"
  end

  create_table "maintenance_schedules", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "assigned_to_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.boolean "enabled", default: true
    t.string "frequency", null: false
    t.string "interval_unit", null: false
    t.integer "interval_value", null: false
    t.datetime "last_completed_at"
    t.string "name", null: false
    t.datetime "next_due_date"
    t.uuid "product_id"
    t.string "status", default: "scheduled"
    t.datetime "updated_at", null: false
    t.index ["next_due_date", "enabled"], name: "index_maintenance_schedules_on_next_due_enabled", where: "(enabled = true)"
    t.index ["status"], name: "index_maintenance_schedules_on_status"
  end

  create_table "manufacturers", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.uuid "instance_id"
    t.string "name", null: false
    t.text "notes"
    t.datetime "updated_at", null: false
    t.string "website"
    t.index ["name"], name: "index_manufacturers_on_name"
  end

  create_table "notes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "content"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.uuid "notable_id"
    t.string "notable_type", null: false
    t.integer "note_type"
    t.boolean "pinned"
    t.string "title"
    t.datetime "updated_at", null: false
    t.uuid "user_id"
  end

  create_table "packing_lists", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "booking_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted", default: false, null: false
    t.date "issue_date", null: false
    t.text "notes"
    t.string "packed_by"
    t.string "packing_list_number", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.string "verified_by"
    t.index ["deleted"], name: "index_packing_lists_on_deleted"
    t.index ["packing_list_number"], name: "index_packing_lists_on_packing_list_number", unique: true
    t.index ["status"], name: "index_packing_lists_on_status"
  end

  create_table "payment_plans", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.uuid "booking_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.integer "down_payment_cents"
    t.string "down_payment_currency"
    t.integer "installment_amount_cents"
    t.string "installment_amount_currency"
    t.integer "installment_frequency"
    t.integer "installments_paid"
    t.string "name"
    t.date "next_payment_date"
    t.text "notes"
    t.integer "number_of_installments"
    t.string "payment_method"
    t.date "start_date"
    t.integer "status"
    t.integer "total_amount_cents"
    t.string "total_amount_currency"
    t.datetime "updated_at", null: false
  end

  create_table "payments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "amount_cents", null: false
    t.string "amount_currency", default: "USD", null: false
    t.uuid "booking_id"
    t.text "comment"
    t.datetime "created_at", null: false
    t.boolean "deleted", default: false, null: false
    t.uuid "instance_id"
    t.datetime "payment_date", default: -> { "CURRENT_TIMESTAMP" }
    t.string "payment_method"
    t.integer "payment_type", null: false
    t.integer "quantity", default: 1, null: false
    t.string "reference"
    t.string "supplier"
    t.datetime "updated_at", null: false
    t.index ["deleted"], name: "index_payments_on_deleted"
    t.index ["payment_date"], name: "index_payments_on_payment_date"
    t.index ["payment_type"], name: "index_payments_on_payment_type"
  end

  create_table "permission_groups", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.uuid "instance_id"
    t.string "name"
    t.jsonb "permissions"
    t.datetime "updated_at", null: false
  end

  create_table "positions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.text "description"
    t.uuid "instance_id"
    t.string "name"
    t.integer "rank"
    t.datetime "updated_at", null: false
  end

  create_table "pricing_rules", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.integer "day_of_week"
    t.boolean "deleted"
    t.decimal "discount_percentage"
    t.date "end_date"
    t.integer "max_days"
    t.integer "min_days"
    t.string "name"
    t.integer "price_override_cents"
    t.string "price_override_currency"
    t.integer "priority"
    t.uuid "product_id"
    t.uuid "product_type_id"
    t.integer "rule_type"
    t.date "start_date"
    t.datetime "updated_at", null: false
  end

  create_table "pricing_structures", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.datetime "deleted_at"
    t.text "description"
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["deleted_at"], name: "index_pricing_structures_on_deleted_at"
  end

  create_table "pricing_tiers", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "duration_unit", default: 0, null: false
    t.integer "max_duration"
    t.integer "min_duration", null: false
    t.integer "position", default: 0, null: false
    t.decimal "price_multiplier", precision: 10, scale: 4
    t.integer "price_per_unit_cents"
    t.string "price_per_unit_currency", default: "USD"
    t.uuid "pricing_structure_id", null: false
    t.datetime "updated_at", null: false
    t.index ["pricing_structure_id", "min_duration"], name: "index_pricing_tiers_on_pricing_structure_id_and_min_duration"
    t.index ["pricing_structure_id", "position"], name: "index_pricing_tiers_on_pricing_structure_id_and_position"
    t.index ["pricing_structure_id"], name: "index_pricing_tiers_on_pricing_structure_id"
  end

  create_table "product_accessories", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "accessory_id"
    t.integer "accessory_type", default: 0
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.integer "default_quantity", default: 1
    t.uuid "product_id"
    t.boolean "required", default: false
    t.datetime "updated_at", null: false
  end

  create_table "product_asset_flags", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "asset_flag_id"
    t.datetime "created_at", null: false
    t.uuid "product_id"
    t.datetime "updated_at", null: false
  end

  create_table "product_bundle_items", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "position", default: 0
    t.uuid "product_bundle_id"
    t.uuid "product_id"
    t.integer "quantity", default: 1
    t.boolean "required", default: true
    t.datetime "updated_at", null: false
    t.index ["position"], name: "index_product_bundle_items_on_position"
  end

  create_table "product_bundles", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active", default: true
    t.integer "bundle_type", default: 0
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted", default: false
    t.text "description"
    t.decimal "discount_percentage", precision: 5, scale: 2
    t.boolean "enforce_bundling", default: false
    t.uuid "instance_id"
    t.string "name"
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_product_bundles_on_active"
    t.index ["bundle_type"], name: "index_product_bundles_on_bundle_type"
  end

  create_table "product_collection_items", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "added_at"
    t.uuid "added_by_id"
    t.datetime "created_at", null: false
    t.boolean "featured"
    t.text "notes"
    t.integer "position"
    t.uuid "product_collection_id"
    t.uuid "product_id"
    t.datetime "updated_at", null: false
  end

  create_table "product_collections", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.integer "collection_type"
    t.string "color"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "display_template"
    t.date "end_date"
    t.boolean "featured"
    t.string "icon"
    t.boolean "is_dynamic"
    t.text "meta_description"
    t.string "meta_title"
    t.string "name"
    t.uuid "parent_collection_id"
    t.integer "position"
    t.integer "product_count"
    t.jsonb "rules"
    t.string "short_description"
    t.string "slug"
    t.date "start_date"
    t.datetime "updated_at", null: false
    t.integer "visibility"
    t.index ["slug"], name: "index_product_collections_on_slug", unique: true
  end

  create_table "product_instances", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "asset_tag"
    t.uuid "company_id"
    t.integer "condition", default: 0
    t.datetime "created_at", null: false
    t.uuid "current_location_id"
    t.boolean "deleted", default: false
    t.datetime "maintenance_override_at"
    t.uuid "maintenance_override_by_id"
    t.text "maintenance_override_reason"
    t.integer "maintenance_status"
    t.text "notes"
    t.uuid "product_id"
    t.date "purchase_date"
    t.integer "purchase_price_cents"
    t.string "purchase_price_currency"
    t.string "serial_number"
    t.integer "status", default: 0
    t.datetime "updated_at", null: false
    t.index ["asset_tag"], name: "index_product_instances_on_asset_tag", unique: true
    t.index ["serial_number"], name: "index_product_instances_on_serial_number", unique: true
  end

  create_table "product_metrics", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "idle_days"
    t.date "metric_date"
    t.uuid "product_id"
    t.integer "rental_days"
    t.integer "revenue_cents"
    t.string "revenue_currency"
    t.integer "times_rented"
    t.datetime "updated_at", null: false
    t.decimal "utilization_rate"
  end

  create_table "product_types", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "archived", default: false
    t.string "category"
    t.string "color"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.jsonb "custom_fields", default: {}
    t.integer "daily_price_cents", default: 0, null: false
    t.string "daily_price_currency", default: "USD", null: false
    t.text "description"
    t.decimal "discount_percentage", precision: 5, scale: 2
    t.uuid "instance_id"
    t.uuid "manufacturer_id"
    t.decimal "mass", precision: 10, scale: 2
    t.string "name", null: false
    t.string "product_link"
    t.datetime "updated_at", null: false
    t.integer "value_cents", default: 0, null: false
    t.integer "weekly_price_cents", default: 0, null: false
    t.string "weekly_price_currency", default: "USD", null: false
    t.index ["category"], name: "index_product_types_on_category"
    t.index ["custom_fields"], name: "index_product_types_on_custom_fields", using: :gin
    t.index ["name"], name: "index_product_types_on_name"
  end

  create_table "product_variants", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active", default: true
    t.string "barcode"
    t.uuid "company_id"
    t.integer "compare_at_price_cents"
    t.datetime "created_at", null: false
    t.jsonb "custom_attributes"
    t.boolean "deleted", default: false
    t.datetime "deleted_at"
    t.jsonb "dimensions"
    t.boolean "featured", default: false
    t.integer "low_stock_threshold", default: 5
    t.integer "position", default: 0
    t.integer "price_cents"
    t.string "price_currency", default: "USD"
    t.uuid "product_id"
    t.integer "reserved_quantity", default: 0
    t.string "sku", null: false
    t.integer "stock_quantity", default: 0, null: false
    t.datetime "updated_at", null: false
    t.string "variant_name"
    t.decimal "weight", precision: 10, scale: 2
    t.index ["barcode"], name: "index_product_variants_on_barcode", unique: true, where: "(barcode IS NOT NULL)"
    t.index ["deleted"], name: "index_product_variants_on_deleted", where: "(deleted = false)"
    t.index ["sku"], name: "index_product_variants_on_sku", unique: true
  end

  create_table "products", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "accumulated_maintenance_cost_cents"
    t.string "accumulated_maintenance_cost_currency"
    t.integer "accumulated_revenue_cents"
    t.string "accumulated_revenue_currency"
    t.boolean "active", default: true
    t.boolean "archived", default: false, null: false
    t.string "asset_tag"
    t.string "barcode"
    t.string "category"
    t.uuid "company_id"
    t.integer "condition", default: 0
    t.text "condition_notes"
    t.datetime "created_at", null: false
    t.integer "current_value_cents"
    t.string "current_value_currency"
    t.jsonb "custom_fields", default: {}
    t.integer "daily_price_cents", default: 0, null: false
    t.string "daily_price_currency", default: "USD", null: false
    t.boolean "damage_waiver_available"
    t.integer "damage_waiver_price_cents"
    t.string "damage_waiver_price_currency"
    t.boolean "deleted", default: false, null: false
    t.integer "depreciation_method"
    t.decimal "depreciation_rate"
    t.text "description"
    t.datetime "end_date"
    t.boolean "featured", default: false
    t.boolean "has_variants", default: false, null: false
    t.integer "hourly_price_cents"
    t.string "hourly_price_currency", default: "USD"
    t.boolean "in_maintenance", default: false
    t.boolean "in_transit", default: false
    t.uuid "instance_id"
    t.date "insurance_expiry"
    t.string "insurance_policy_number"
    t.boolean "insurance_required"
    t.integer "item_type", default: 0, null: false
    t.date "last_condition_check"
    t.date "last_depreciation_date"
    t.integer "late_fee_cents"
    t.string "late_fee_currency"
    t.integer "late_fee_type"
    t.datetime "maintenance_override_at"
    t.uuid "maintenance_override_by_id"
    t.text "maintenance_override_reason"
    t.integer "maintenance_status", default: 0
    t.decimal "mass", precision: 10, scale: 2
    t.integer "minimum_rental_days"
    t.string "model_number"
    t.integer "monthly_price_cents"
    t.string "monthly_price_currency", default: "USD"
    t.string "name", null: false
    t.boolean "out_of_service", default: false
    t.integer "popularity_score", default: 0
    t.uuid "pricing_structure_id"
    t.uuid "product_type_id"
    t.date "purchase_date"
    t.integer "purchase_price_cents"
    t.string "purchase_price_currency"
    t.integer "quantity", default: 1, null: false
    t.integer "reorder_point"
    t.integer "replacement_cost_cents"
    t.string "replacement_cost_currency"
    t.datetime "reserved_until"
    t.integer "residual_value_cents"
    t.integer "sale_price_cents"
    t.string "sale_price_currency", default: "USD"
    t.string "serial_numbers", default: [], array: true
    t.boolean "show_public", default: true, null: false
    t.jsonb "specifications", default: {}
    t.integer "stock_on_hand", default: 0
    t.uuid "storage_location_id"
    t.string "tags", default: [], array: true
    t.string "tax_exempt_reason"
    t.uuid "tax_rate_id"
    t.boolean "taxable", default: true, null: false
    t.boolean "tracks_inventory", default: false
    t.text "transit_notes"
    t.datetime "updated_at", null: false
    t.integer "value_cents", default: 0, null: false
    t.integer "weekend_price_cents"
    t.string "weekend_price_currency"
    t.integer "weekly_price_cents", default: 0, null: false
    t.string "weekly_price_currency", default: "USD", null: false
    t.integer "workflow_state", default: 0
    t.index ["active"], name: "index_products_on_active"
    t.index ["archived"], name: "index_products_on_archived"
    t.index ["asset_tag"], name: "index_products_on_asset_tag", unique: true, where: "(asset_tag IS NOT NULL)"
    t.index ["barcode"], name: "index_products_on_barcode", unique: true, where: "(barcode IS NOT NULL)"
    t.index ["category"], name: "index_products_on_category"
    t.index ["custom_fields"], name: "index_products_on_custom_fields", using: :gin
    t.index ["deleted"], name: "index_products_on_deleted"
    t.index ["featured"], name: "index_products_on_featured"
    t.index ["has_variants"], name: "index_products_on_has_variants"
    t.index ["item_type", "tracks_inventory"], name: "index_products_on_item_type_and_tracks_inventory"
    t.index ["item_type"], name: "index_products_on_item_type"
    t.index ["maintenance_status"], name: "index_products_on_maintenance_status"
    t.index ["model_number"], name: "index_products_on_model_number"
    t.index ["popularity_score"], name: "index_products_on_popularity_score"
    t.index ["pricing_structure_id"], name: "index_products_on_pricing_structure_id"
    t.index ["specifications"], name: "index_products_on_specifications", using: :gin
    t.index ["stock_on_hand"], name: "index_products_on_stock_on_hand"
    t.index ["tags"], name: "index_products_on_tags", using: :gin
  end

  create_table "project_types", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.boolean "auto_confirm"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.integer "default_duration_days"
    t.boolean "deleted"
    t.text "description"
    t.jsonb "feature_flags"
    t.uuid "instance_id"
    t.string "name"
    t.boolean "requires_approval"
    t.jsonb "settings"
    t.datetime "updated_at", null: false
  end

  create_table "quotes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "accepted_at"
    t.uuid "booking_id"
    t.uuid "company_id"
    t.datetime "converted_to_booking_at"
    t.datetime "created_at", null: false
    t.text "decline_reason"
    t.datetime "declined_at"
    t.boolean "deleted", default: false
    t.text "notes"
    t.string "quote_number", null: false
    t.integer "status", default: 0, null: false
    t.integer "subtotal_cents", default: 0, null: false
    t.string "subtotal_currency", default: "USD", null: false
    t.integer "tax_cents", default: 0, null: false
    t.string "tax_currency", default: "USD", null: false
    t.text "terms"
    t.integer "total_cents", default: 0, null: false
    t.string "total_currency", default: "USD", null: false
    t.datetime "updated_at", null: false
    t.date "valid_until"
    t.index ["quote_number"], name: "index_quotes_on_quote_number", unique: true
    t.index ["status"], name: "index_quotes_on_status"
  end

  create_table "receipts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "amount_cents", default: 0, null: false
    t.string "amount_currency", default: "USD", null: false
    t.uuid "booking_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted", default: false, null: false
    t.date "issue_date", null: false
    t.text "notes"
    t.uuid "payment_id"
    t.string "payment_method"
    t.string "receipt_number", null: false
    t.datetime "updated_at", null: false
    t.index ["deleted"], name: "index_receipts_on_deleted"
    t.index ["receipt_number"], name: "index_receipts_on_receipt_number", unique: true
  end

  create_table "recurring_bookings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active", default: true
    t.jsonb "booking_template", default: {}
    t.uuid "client_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.uuid "created_by_id"
    t.integer "day_of_month"
    t.integer "day_of_week"
    t.boolean "deleted", default: false
    t.datetime "end_date"
    t.integer "frequency", default: 0, null: false
    t.integer "interval", default: 1
    t.datetime "last_generated"
    t.integer "max_occurrences"
    t.string "name", null: false
    t.datetime "next_occurrence", null: false
    t.integer "occurrence_count", default: 0
    t.datetime "start_date", null: false
    t.string "subscription_type"
    t.datetime "updated_at", null: false
    t.index ["active", "next_occurrence"], name: "index_recurring_bookings_on_active_and_next_occurrence"
    t.index ["active"], name: "index_recurring_bookings_on_active"
    t.index ["deleted"], name: "index_recurring_bookings_on_deleted"
    t.index ["frequency"], name: "index_recurring_bookings_on_frequency"
    t.index ["next_occurrence"], name: "index_recurring_bookings_on_next_occurrence"
  end

  create_table "sales_tasks", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "client_id"
    t.uuid "company_id"
    t.datetime "completed_date"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.text "description"
    t.datetime "due_date"
    t.uuid "instance_id"
    t.integer "priority"
    t.integer "status"
    t.integer "task_type"
    t.string "title"
    t.datetime "updated_at", null: false
    t.uuid "user_id"
  end

  create_table "scheduled_reports", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.integer "format"
    t.integer "frequency"
    t.date "next_send_date"
    t.jsonb "recipients"
    t.integer "report_type"
    t.datetime "updated_at", null: false
  end

  create_table "service_agreements", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.integer "agreement_type"
    t.boolean "auto_renew"
    t.uuid "client_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.decimal "discount_percentage"
    t.date "end_date"
    t.integer "minimum_commitment_cents"
    t.string "minimum_commitment_currency"
    t.string "name"
    t.text "notes"
    t.integer "payment_schedule"
    t.integer "renewal_type"
    t.date "start_date"
    t.datetime "updated_at", null: false
  end

  create_table "staff_applications", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "applied_at"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.text "notes"
    t.datetime "reviewed_at"
    t.uuid "reviewer_id"
    t.uuid "staff_role_id"
    t.integer "status"
    t.datetime "updated_at", null: false
    t.uuid "user_id"
  end

  create_table "staff_assignments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "booking_id"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.datetime "end_date"
    t.text "notes"
    t.uuid "staff_role_id"
    t.datetime "start_date"
    t.integer "status"
    t.datetime "updated_at", null: false
    t.uuid "user_id"
  end

  create_table "staff_roles", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "booking_id"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.text "description"
    t.integer "filled_count"
    t.uuid "instance_id"
    t.string "name"
    t.integer "required_count"
    t.integer "status"
    t.datetime "updated_at", null: false
  end

  create_table "tax_rates", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.integer "application_method", default: 0, null: false
    t.boolean "applies_to_deposits"
    t.boolean "applies_to_shipping"
    t.integer "calculation_method"
    t.string "city"
    t.uuid "company_id"
    t.integer "component_type", default: 0
    t.boolean "compound"
    t.string "country"
    t.datetime "created_at", null: false
    t.text "description"
    t.date "end_date"
    t.boolean "is_customer_default", default: false, null: false
    t.boolean "is_default", default: false, null: false
    t.boolean "is_product_default", default: false, null: false
    t.integer "maximum_amount_cents"
    t.integer "minimum_amount_cents"
    t.string "name"
    t.uuid "parent_tax_rate_id"
    t.integer "position"
    t.decimal "rate"
    t.integer "rate_cents"
    t.date "start_date"
    t.string "state"
    t.string "tax_code"
    t.integer "tax_type"
    t.datetime "updated_at", null: false
    t.string "zip_code_pattern"
    t.index ["component_type"], name: "index_tax_rates_on_component_type"
    t.index ["tax_code"], name: "index_tax_rates_on_tax_code", unique: true
  end

  create_table "test_uuids", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name"
    t.datetime "updated_at", null: false
  end

  create_table "user_certifications", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "certificate_number"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.date "expiry_date"
    t.date "issued_date"
    t.string "name"
    t.datetime "updated_at", null: false
    t.uuid "user_id"
  end

  create_table "user_positions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "active"
    t.datetime "created_at", null: false
    t.boolean "deleted"
    t.datetime "end_date"
    t.uuid "instance_id"
    t.uuid "position_id"
    t.datetime "start_date"
    t.datetime "updated_at", null: false
    t.uuid "user_id"
  end

  create_table "user_preferences", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.jsonb "preferences"
    t.datetime "updated_at", null: false
    t.uuid "user_id"
    t.jsonb "widgets"
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "api_token"
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.datetime "email_verified_at"
    t.uuid "instance_id"
    t.string "name", null: false
    t.string "password_digest", null: false
    t.uuid "permission_group_id"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.integer "role", default: 0, null: false
    t.jsonb "social_links"
    t.boolean "suspended", default: false
    t.datetime "suspended_at"
    t.text "suspended_reason"
    t.datetime "updated_at", null: false
    t.string "verification_token"
    t.index ["api_token"], name: "index_users_on_api_token", unique: true, where: "(api_token IS NOT NULL)"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["verification_token"], name: "index_users_on_verification_token", unique: true
  end

  create_table "variant_options", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.jsonb "metadata"
    t.string "option_name", null: false
    t.string "option_value", null: false
    t.integer "position", default: 0
    t.uuid "product_variant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["option_name", "option_value"], name: "index_variant_options_on_option_name_and_option_value"
    t.index ["option_name"], name: "index_variant_options_on_option_name"
    t.index ["product_variant_id", "option_name"], name: "index_variant_options_on_variant_and_name", unique: true
    t.index ["product_variant_id", "position"], name: "index_variant_options_on_product_variant_id_and_position"
    t.index ["product_variant_id"], name: "index_variant_options_on_product_variant_id"
  end

  create_table "variant_stock_histories", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "change_type", null: false
    t.uuid "company_id"
    t.datetime "created_at", null: false
    t.uuid "location_id"
    t.jsonb "metadata"
    t.uuid "product_variant_id", null: false
    t.integer "quantity_after", default: 0, null: false
    t.integer "quantity_before", default: 0, null: false
    t.integer "quantity_change", null: false
    t.string "reason"
    t.uuid "reference_id"
    t.string "reference_type"
    t.datetime "updated_at", null: false
    t.uuid "user_id"
    t.index ["change_type"], name: "index_variant_stock_histories_on_change_type"
    t.index ["created_at"], name: "index_variant_stock_histories_on_created_at"
    t.index ["product_variant_id", "created_at"], name: "idx_on_product_variant_id_created_at_e09229aff3"
    t.index ["product_variant_id"], name: "index_variant_stock_histories_on_product_variant_id"
  end

  create_table "versions", force: :cascade do |t|
    t.datetime "created_at"
    t.string "event", null: false
    t.bigint "item_id", null: false
    t.string "item_type", null: false
    t.text "object"
    t.text "object_changes"
    t.string "whodunnit"
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
  end

  create_table "waitlist_entries", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "bookable_id"
    t.string "bookable_type", null: false
    t.datetime "created_at", null: false
    t.string "customer_email", null: false
    t.string "customer_name", null: false
    t.string "customer_phone"
    t.datetime "end_date", null: false
    t.uuid "instance_id"
    t.text "notes"
    t.datetime "notified_at"
    t.integer "quantity", default: 1, null: false
    t.datetime "start_date", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["customer_email"], name: "index_waitlist_entries_on_customer_email"
    t.index ["status"], name: "index_waitlist_entries_on_status"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "addresses", "companies", name: "fk_addresses_company"
  add_foreign_key "asset_assignments", "companies", name: "fk_asset_assignments_company"
  add_foreign_key "asset_assignments", "instances", name: "fk_asset_assignments_instance"
  add_foreign_key "asset_assignments", "products", name: "fk_asset_assignments_product"
  add_foreign_key "asset_flags", "companies", name: "fk_asset_flags_company"
  add_foreign_key "asset_flags", "instances", name: "fk_asset_flags_instance"
  add_foreign_key "asset_group_products", "asset_groups", name: "fk_asset_group_products_asset_group"
  add_foreign_key "asset_group_products", "products", name: "fk_asset_group_products_product"
  add_foreign_key "asset_group_watchers", "asset_groups", name: "fk_asset_group_watchers_asset_group"
  add_foreign_key "asset_group_watchers", "users", name: "fk_asset_group_watchers_user"
  add_foreign_key "asset_groups", "companies", name: "fk_asset_groups_company"
  add_foreign_key "asset_groups", "instances", name: "fk_asset_groups_instance"
  add_foreign_key "asset_logs", "companies", name: "fk_asset_logs_company"
  add_foreign_key "asset_logs", "products", name: "fk_asset_logs_product"
  add_foreign_key "asset_logs", "users", name: "fk_asset_logs_user"
  add_foreign_key "booking_comments", "bookings", name: "fk_booking_comments_booking"
  add_foreign_key "booking_comments", "users", name: "fk_booking_comments_user"
  add_foreign_key "booking_inspection_items", "booking_inspections"
  add_foreign_key "booking_inspection_items", "booking_line_items"
  add_foreign_key "booking_inspection_items", "product_instances"
  add_foreign_key "booking_inspections", "bookings"
  add_foreign_key "booking_inspections", "companies"
  add_foreign_key "booking_inspections", "users", column: "conducted_by_id"
  add_foreign_key "booking_line_item_instances", "booking_line_items", name: "fk_booking_line_item_instances_bli"
  add_foreign_key "booking_line_item_instances", "product_instances", name: "fk_booking_line_item_instances_pi"
  add_foreign_key "booking_line_items", "bookings", name: "fk_booking_line_items_booking"
  add_foreign_key "booking_line_items", "location_transfers", name: "fk_booking_line_items_location_transfer"
  add_foreign_key "booking_line_items", "locations", column: "delivery_location_id", name: "fk_booking_line_items_delivery_location"
  add_foreign_key "booking_line_items", "locations", column: "fulfillment_location_id", name: "fk_booking_line_items_fulfillment_location"
  add_foreign_key "booking_line_items", "locations", column: "pickup_location_id", name: "fk_booking_line_items_pickup_location"
  add_foreign_key "booking_line_items", "tax_rates", name: "fk_booking_line_items_tax_rate"
  add_foreign_key "booking_line_items", "users", column: "delivered_by_id", name: "fk_booking_line_items_delivered_by"
  add_foreign_key "booking_templates", "clients", name: "fk_booking_templates_client"
  add_foreign_key "booking_templates", "companies", name: "fk_booking_templates_company"
  add_foreign_key "booking_templates", "users", column: "created_by_id", name: "fk_booking_templates_created_by"
  add_foreign_key "bookings", "clients", name: "fk_bookings_client"
  add_foreign_key "bookings", "companies", name: "fk_bookings_company"
  add_foreign_key "bookings", "instances", name: "fk_bookings_instance"
  add_foreign_key "bookings", "leads", name: "fk_bookings_lead"
  add_foreign_key "bookings", "locations", column: "venue_location_id", name: "fk_bookings_venue_location"
  add_foreign_key "bookings", "project_types", name: "fk_bookings_project_type"
  add_foreign_key "bookings", "recurring_bookings", name: "fk_bookings_recurring_booking"
  add_foreign_key "bookings", "tax_rates", column: "default_tax_rate_id", name: "fk_bookings_default_tax_rate"
  add_foreign_key "bookings", "users", column: "cancelled_by_id", name: "fk_bookings_cancelled_by", on_delete: :nullify
  add_foreign_key "bookings", "users", column: "collection_assigned_to_id", name: "fk_bookings_collection_assigned_to"
  add_foreign_key "bookings", "users", column: "manager_id", name: "fk_bookings_manager"
  add_foreign_key "bookings", "users", column: "quote_approved_by_id", name: "fk_bookings_quote_approved_by", on_delete: :nullify
  add_foreign_key "bookings", "users", column: "tax_override_by_id", name: "fk_bookings_tax_override_by"
  add_foreign_key "business_entities", "clients", name: "fk_business_entities_client"
  add_foreign_key "business_entities", "companies", name: "fk_business_entities_company"
  add_foreign_key "business_entities", "instances", name: "fk_business_entities_instance"
  add_foreign_key "client_communications", "clients", name: "fk_client_communications_client"
  add_foreign_key "client_communications", "companies", name: "fk_client_communications_company"
  add_foreign_key "client_communications", "contacts", name: "fk_client_communications_contact"
  add_foreign_key "client_communications", "users", name: "fk_client_communications_user"
  add_foreign_key "client_metrics", "clients", name: "fk_client_metrics_client"
  add_foreign_key "client_segments", "companies", name: "fk_client_segments_company"
  add_foreign_key "client_surveys", "bookings", name: "fk_client_surveys_booking"
  add_foreign_key "client_surveys", "clients", name: "fk_client_surveys_client"
  add_foreign_key "client_surveys", "companies", name: "fk_client_surveys_company"
  add_foreign_key "client_taggings", "client_tags", name: "fk_client_taggings_client_tag"
  add_foreign_key "client_taggings", "clients", name: "fk_client_taggings_client"
  add_foreign_key "client_taggings", "users", column: "tagged_by_id", name: "fk_client_taggings_tagged_by"
  add_foreign_key "client_tags", "companies", name: "fk_client_tags_company"
  add_foreign_key "client_users", "clients", name: "fk_client_users_client"
  add_foreign_key "client_users", "contacts", name: "fk_client_users_contact"
  add_foreign_key "clients", "clients", column: "parent_client_id", name: "fk_clients_parent_client"
  add_foreign_key "clients", "companies", name: "fk_clients_company"
  add_foreign_key "clients", "instances", name: "fk_clients_instance"
  add_foreign_key "clients", "tax_rates", name: "fk_clients_tax_rate"
  add_foreign_key "clients", "users", column: "account_manager_id", name: "fk_clients_account_manager"
  add_foreign_key "collection_views", "product_collections", name: "fk_collection_views_product_collection"
  add_foreign_key "collection_views", "users", name: "fk_collection_views_user"
  add_foreign_key "comment_upvotes", "comments", name: "fk_comment_upvotes_comment"
  add_foreign_key "comment_upvotes", "users", name: "fk_comment_upvotes_user"
  add_foreign_key "comments", "comments", column: "parent_comment_id", name: "fk_comments_parent_comment"
  add_foreign_key "comments", "instances", name: "fk_comments_instance"
  add_foreign_key "comments", "users", name: "fk_comments_user"
  add_foreign_key "company_settings", "companies", name: "fk_company_settings_company"
  add_foreign_key "contacts", "clients", name: "fk_contacts_client"
  add_foreign_key "contacts", "companies", name: "fk_contacts_company"
  add_foreign_key "contract_signatures", "contracts", name: "fk_contract_signatures_contract"
  add_foreign_key "contract_signatures", "users", name: "fk_contract_signatures_user"
  add_foreign_key "contracts", "bookings", name: "fk_contracts_booking"
  add_foreign_key "contracts", "companies", name: "fk_contracts_company"
  add_foreign_key "damage_reports", "bookings", name: "fk_damage_reports_booking"
  add_foreign_key "damage_reports", "companies", name: "fk_damage_reports_company"
  add_foreign_key "damage_reports", "products", name: "fk_damage_reports_product"
  add_foreign_key "damage_reports", "users", column: "reported_by_id", name: "fk_damage_reports_reported_by"
  add_foreign_key "delivery_notes", "bookings", name: "fk_delivery_notes_booking"
  add_foreign_key "delivery_notes", "companies", name: "fk_delivery_notes_company"
  add_foreign_key "document_number_sequences", "companies", name: "fk_document_number_sequences_company"
  add_foreign_key "document_templates", "companies", name: "fk_document_templates_company"
  add_foreign_key "email_campaigns", "companies", name: "fk_email_campaigns_company"
  add_foreign_key "email_queues", "companies", name: "fk_email_queues_company"
  add_foreign_key "email_queues", "instances", name: "fk_email_queues_instance"
  add_foreign_key "email_sequences", "email_campaigns", name: "fk_email_sequences_email_campaign"
  add_foreign_key "email_templates", "companies", name: "fk_email_templates_company"
  add_foreign_key "expense_budgets", "companies", name: "fk_expense_budgets_company"
  add_foreign_key "expenses", "companies", name: "fk_expenses_company"
  add_foreign_key "financial_reports", "companies", name: "fk_financial_reports_company"
  add_foreign_key "financial_reports", "users", column: "generated_by_id", name: "fk_financial_reports_generated_by"
  add_foreign_key "instances", "users", column: "owner_id", name: "fk_instances_owner"
  add_foreign_key "insurance_certificates", "companies", name: "fk_insurance_certificates_company"
  add_foreign_key "insurance_certificates", "products", name: "fk_insurance_certificates_product"
  add_foreign_key "invitation_codes", "companies", name: "fk_invitation_codes_company"
  add_foreign_key "invitation_codes", "instances", name: "fk_invitation_codes_instance"
  add_foreign_key "invitation_codes", "users", column: "created_by_id", name: "fk_invitation_codes_created_by"
  add_foreign_key "invoices", "bookings", name: "fk_invoices_booking"
  add_foreign_key "invoices", "companies", name: "fk_invoices_company"
  add_foreign_key "kit_items", "kits", name: "fk_kit_items_kit"
  add_foreign_key "kit_items", "products", name: "fk_kit_items_product"
  add_foreign_key "kits", "companies", name: "fk_kits_company"
  add_foreign_key "kits", "instances", name: "fk_kits_instance"
  add_foreign_key "leads", "clients", column: "converted_to_client_id", name: "fk_leads_converted_to_client"
  add_foreign_key "leads", "companies", name: "fk_leads_company"
  add_foreign_key "leads", "users", column: "assigned_to_id", name: "fk_leads_assigned_to"
  add_foreign_key "location_histories", "locations", column: "previous_location_id", name: "fk_location_histories_previous_location"
  add_foreign_key "location_histories", "locations", name: "fk_location_histories_location"
  add_foreign_key "location_histories", "users", column: "moved_by_id", name: "fk_location_histories_moved_by"
  add_foreign_key "location_transfers", "booking_line_items", name: "fk_location_transfers_booking_line_item"
  add_foreign_key "location_transfers", "bookings", name: "fk_location_transfers_booking"
  add_foreign_key "location_transfers", "companies", name: "fk_location_transfers_company"
  add_foreign_key "location_transfers", "locations", column: "from_location_id", name: "fk_location_transfers_from_location"
  add_foreign_key "location_transfers", "locations", column: "to_location_id", name: "fk_location_transfers_to_location"
  add_foreign_key "location_transfers", "users", column: "completed_by_id", name: "fk_location_transfers_completed_by"
  add_foreign_key "location_transfers", "users", column: "initiated_by_id", name: "fk_location_transfers_initiated_by"
  add_foreign_key "locations", "clients", name: "fk_locations_client"
  add_foreign_key "locations", "companies", name: "fk_locations_company"
  add_foreign_key "locations", "instances", name: "fk_locations_instance"
  add_foreign_key "locations", "locations", column: "parent_id", name: "fk_locations_parent"
  add_foreign_key "maintenance_jobs", "companies", name: "fk_maintenance_jobs_company"
  add_foreign_key "maintenance_jobs", "instances", name: "fk_maintenance_jobs_instance"
  add_foreign_key "maintenance_jobs", "products", name: "fk_maintenance_jobs_product"
  add_foreign_key "maintenance_jobs", "users", column: "assigned_to_id", name: "fk_maintenance_jobs_assigned_to"
  add_foreign_key "maintenance_logs", "maintenance_schedules", name: "fk_maintenance_logs_maintenance_schedule"
  add_foreign_key "maintenance_logs", "users", column: "performed_by_id", name: "fk_maintenance_logs_performed_by"
  add_foreign_key "maintenance_schedules", "companies", name: "fk_maintenance_schedules_company"
  add_foreign_key "maintenance_schedules", "products", name: "fk_maintenance_schedules_product"
  add_foreign_key "maintenance_schedules", "users", column: "assigned_to_id", name: "fk_maintenance_schedules_assigned_to"
  add_foreign_key "manufacturers", "companies", name: "fk_manufacturers_company"
  add_foreign_key "manufacturers", "instances", name: "fk_manufacturers_instance"
  add_foreign_key "notes", "users", name: "fk_notes_user"
  add_foreign_key "packing_lists", "bookings", name: "fk_packing_lists_booking"
  add_foreign_key "packing_lists", "companies", name: "fk_packing_lists_company"
  add_foreign_key "payment_plans", "bookings", name: "fk_payment_plans_booking"
  add_foreign_key "payments", "bookings", name: "fk_payments_booking"
  add_foreign_key "payments", "instances", name: "fk_payments_instance"
  add_foreign_key "permission_groups", "companies", name: "fk_permission_groups_company"
  add_foreign_key "permission_groups", "instances", name: "fk_permission_groups_instance"
  add_foreign_key "positions", "companies", name: "fk_positions_company"
  add_foreign_key "positions", "instances", name: "fk_positions_instance"
  add_foreign_key "pricing_rules", "companies", name: "fk_pricing_rules_company"
  add_foreign_key "pricing_rules", "product_types", name: "fk_pricing_rules_product_type"
  add_foreign_key "pricing_rules", "products", name: "fk_pricing_rules_product"
  add_foreign_key "pricing_structures", "companies", name: "fk_pricing_structures_company"
  add_foreign_key "pricing_tiers", "pricing_structures", name: "fk_pricing_tiers_pricing_structure"
  add_foreign_key "product_accessories", "companies", name: "fk_product_accessories_company"
  add_foreign_key "product_accessories", "products", column: "accessory_id", name: "fk_product_accessories_accessory"
  add_foreign_key "product_accessories", "products", name: "fk_product_accessories_product"
  add_foreign_key "product_asset_flags", "asset_flags", name: "fk_product_asset_flags_asset_flag"
  add_foreign_key "product_asset_flags", "products", name: "fk_product_asset_flags_product"
  add_foreign_key "product_bundle_items", "product_bundles", name: "fk_product_bundle_items_bundle"
  add_foreign_key "product_bundle_items", "products", name: "fk_product_bundle_items_product"
  add_foreign_key "product_bundles", "companies", name: "fk_product_bundles_company"
  add_foreign_key "product_bundles", "instances", name: "fk_product_bundles_instance"
  add_foreign_key "product_collection_items", "product_collections", name: "fk_product_collection_items_collection"
  add_foreign_key "product_collection_items", "products", name: "fk_product_collection_items_product"
  add_foreign_key "product_collection_items", "users", column: "added_by_id", name: "fk_product_collection_items_added_by"
  add_foreign_key "product_collections", "companies", name: "fk_product_collections_company"
  add_foreign_key "product_collections", "product_collections", column: "parent_collection_id", name: "fk_product_collections_parent"
  add_foreign_key "product_instances", "companies", name: "fk_product_instances_company"
  add_foreign_key "product_instances", "locations", column: "current_location_id", name: "fk_product_instances_current_location"
  add_foreign_key "product_instances", "products", name: "fk_product_instances_product"
  add_foreign_key "product_instances", "users", column: "maintenance_override_by_id", name: "fk_product_instances_maintenance_override_by"
  add_foreign_key "product_metrics", "products", name: "fk_product_metrics_product"
  add_foreign_key "product_types", "companies", name: "fk_product_types_company"
  add_foreign_key "product_types", "instances", name: "fk_product_types_instance"
  add_foreign_key "product_types", "manufacturers", name: "fk_product_types_manufacturer"
  add_foreign_key "product_variants", "companies", name: "fk_product_variants_company"
  add_foreign_key "product_variants", "products", name: "fk_product_variants_product"
  add_foreign_key "products", "companies", name: "fk_products_company"
  add_foreign_key "products", "instances", name: "fk_products_instance"
  add_foreign_key "products", "locations", column: "storage_location_id", name: "fk_products_storage_location"
  add_foreign_key "products", "product_types", name: "fk_products_product_type"
  add_foreign_key "products", "tax_rates", name: "fk_products_tax_rate"
  add_foreign_key "products", "users", column: "maintenance_override_by_id", name: "fk_products_maintenance_override_by"
  add_foreign_key "project_types", "companies", name: "fk_project_types_company"
  add_foreign_key "project_types", "instances", name: "fk_project_types_instance"
  add_foreign_key "quotes", "bookings", name: "fk_quotes_booking"
  add_foreign_key "quotes", "companies", name: "fk_quotes_company"
  add_foreign_key "receipts", "bookings", name: "fk_receipts_booking"
  add_foreign_key "receipts", "companies", name: "fk_receipts_company"
  add_foreign_key "receipts", "payments", name: "fk_receipts_payment"
  add_foreign_key "recurring_bookings", "clients", name: "fk_recurring_bookings_client"
  add_foreign_key "recurring_bookings", "companies", name: "fk_recurring_bookings_company"
  add_foreign_key "recurring_bookings", "users", column: "created_by_id", name: "fk_recurring_bookings_created_by"
  add_foreign_key "sales_tasks", "clients", name: "fk_sales_tasks_client"
  add_foreign_key "sales_tasks", "companies", name: "fk_sales_tasks_company"
  add_foreign_key "sales_tasks", "instances", name: "fk_sales_tasks_instance"
  add_foreign_key "sales_tasks", "users", name: "fk_sales_tasks_user"
  add_foreign_key "scheduled_reports", "companies", name: "fk_scheduled_reports_company"
  add_foreign_key "service_agreements", "clients", name: "fk_service_agreements_client"
  add_foreign_key "service_agreements", "companies", name: "fk_service_agreements_company"
  add_foreign_key "staff_applications", "staff_roles", name: "fk_staff_applications_staff_role"
  add_foreign_key "staff_applications", "users", column: "reviewer_id", name: "fk_staff_applications_reviewer"
  add_foreign_key "staff_applications", "users", name: "fk_staff_applications_user"
  add_foreign_key "staff_assignments", "bookings", name: "fk_staff_assignments_booking"
  add_foreign_key "staff_assignments", "staff_roles", name: "fk_staff_assignments_staff_role"
  add_foreign_key "staff_assignments", "users", name: "fk_staff_assignments_user"
  add_foreign_key "staff_roles", "bookings", name: "fk_staff_roles_booking"
  add_foreign_key "staff_roles", "companies", name: "fk_staff_roles_company"
  add_foreign_key "staff_roles", "instances", name: "fk_staff_roles_instance"
  add_foreign_key "tax_rates", "companies", name: "fk_tax_rates_company"
  add_foreign_key "tax_rates", "tax_rates", column: "parent_tax_rate_id", name: "fk_tax_rates_parent_tax_rate"
  add_foreign_key "user_certifications", "companies", name: "fk_user_certifications_company"
  add_foreign_key "user_certifications", "users", name: "fk_user_certifications_user"
  add_foreign_key "user_positions", "instances", name: "fk_user_positions_instance"
  add_foreign_key "user_positions", "positions", name: "fk_user_positions_position"
  add_foreign_key "user_positions", "users", name: "fk_user_positions_user"
  add_foreign_key "user_preferences", "users", name: "fk_user_preferences_user"
  add_foreign_key "users", "companies", name: "fk_users_company"
  add_foreign_key "users", "instances", name: "fk_users_instance"
  add_foreign_key "users", "permission_groups", name: "fk_users_permission_group"
  add_foreign_key "variant_options", "companies", name: "fk_variant_options_company"
  add_foreign_key "variant_options", "product_variants", name: "fk_variant_options_product_variant"
  add_foreign_key "variant_stock_histories", "companies", name: "fk_variant_stock_histories_company"
  add_foreign_key "variant_stock_histories", "locations", name: "fk_variant_stock_histories_location"
  add_foreign_key "variant_stock_histories", "product_variants", name: "fk_variant_stock_histories_product_variant"
  add_foreign_key "variant_stock_histories", "users", name: "fk_variant_stock_histories_user"
  add_foreign_key "waitlist_entries", "instances", name: "fk_waitlist_entries_instance"
end
