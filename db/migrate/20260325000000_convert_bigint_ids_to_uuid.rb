# frozen_string_literal: true

# Migration: Convert ALL bigint primary keys to UUID
#
# Strategy (pure SQL via execute for performance):
#   Phase 1 – Add uuid shadow columns to every bigint-PK table
#   Phase 2 – Add uuid FK shadow columns to every child table
#   Phase 3 – Populate FK shadow columns (JOIN parent on old bigint id)
#   Phase 4 – Handle polymorphic columns (add uuid columns + populate per type)
#   Phase 5 – Swap PKs (drop old PK, drop old id col, rename uuid → id, add PK)
#   Phase 6 – Drop old bigint FK cols, rename uuid FK cols
#
# Tables already on UUID PK (skip Phase 1/5 for them, but update their bigint FKs):
#   active_storage_blobs is bigint PK but no FKs out to bigint tables.
#   booking_inspections / booking_inspection_items – created AFTER this migration
#     in 20260325100000, so they are born with UUID PKs and UUID FKs already
#     pointing to UUID columns. No handling needed here.
#   client_segments, company_settings, delivery_notes, email_campaigns,
#   email_queues, email_sequences, email_templates, expense_budgets, expenses,
#   financial_reports, invoices, packing_lists, pricing_structures,
#   pricing_tiers, product_variants, receipts, scheduled_reports, test_uuids,
#   variant_options, variant_stock_histories
#
# NOTE: versions table – item_id is a POLYMORPHIC id; we purposely skip it
#   because paper_trail stores arbitrary model IDs and remapping is too risky
#   without full application analysis. A separate data migration is recommended.

class ConvertBigintIdsToUuid < ActiveRecord::Migration[8.1]
  def up
    # Ensure pgcrypto is available (schema already enables it)
    execute "CREATE EXTENSION IF NOT EXISTS pgcrypto"

    # =========================================================================
    # PHASE 1: Add uuid shadow columns to all bigint-PK tables
    # =========================================================================
    # Order does not matter here; we just add columns.

    %w[
      active_storage_attachments
      active_storage_blobs
      active_storage_variant_records
      addresses
      asset_assignments
      asset_flags
      asset_group_products
      asset_group_watchers
      asset_groups
      asset_logs
      booking_comments
      booking_line_item_instances
      booking_line_items
      booking_templates
      bookings
      business_entities
      client_communications
      client_metrics
      client_surveys
      client_taggings
      client_tags
      client_users
      clients
      collection_views
      comment_upvotes
      comments
      companies
      contacts
      contract_signatures
      contracts
      damage_reports
      document_number_sequences
      document_templates
      email_queues
      instances
      insurance_certificates
      invitation_codes
      kit_items
      kits
      leads
      location_histories
      location_transfers
      locations
      maintenance_jobs
      maintenance_logs
      maintenance_schedules
      manufacturers
      notes
      payment_plans
      payments
      permission_groups
      positions
      pricing_rules
      product_accessories
      product_asset_flags
      product_bundle_items
      product_bundles
      product_collection_items
      product_collections
      product_instances
      product_metrics
      product_types
      products
      project_types
      quotes
      recurring_bookings
      sales_tasks
      service_agreements
      staff_applications
      staff_assignments
      staff_roles
      tax_rates
      user_certifications
      user_positions
      user_preferences
      users
      waitlist_entries
    ].each do |tbl|
      execute <<~SQL
        ALTER TABLE #{tbl} ADD COLUMN IF NOT EXISTS uuid uuid DEFAULT gen_random_uuid() NOT NULL;
      SQL
    end

    # =========================================================================
    # PHASE 2: Add uuid FK shadow columns to child tables
    # =========================================================================
    # Each entry: [table, column_base, parent_table]
    # We derive the shadow column name as "#{column_base}_uuid"

    bigint_fk_columns = [
      # active_storage_attachments
      ["active_storage_attachments", "blob_id",             "active_storage_blobs"],
      # active_storage_variant_records
      ["active_storage_variant_records", "blob_id",         "active_storage_blobs"],
      # addresses
      ["addresses", "company_id",                           "companies"],
      # asset_assignments
      ["asset_assignments", "company_id",                   "companies"],
      ["asset_assignments", "instance_id",                  "instances"],
      ["asset_assignments", "product_id",                   "products"],
      # asset_flags
      ["asset_flags", "company_id",                         "companies"],
      ["asset_flags", "instance_id",                        "instances"],
      # asset_group_products
      ["asset_group_products", "asset_group_id",            "asset_groups"],
      ["asset_group_products", "product_id",                "products"],
      # asset_group_watchers
      ["asset_group_watchers", "asset_group_id",            "asset_groups"],
      ["asset_group_watchers", "user_id",                   "users"],
      # asset_groups
      ["asset_groups", "company_id",                        "companies"],
      ["asset_groups", "instance_id",                       "instances"],
      # asset_logs
      ["asset_logs", "company_id",                          "companies"],
      ["asset_logs", "product_id",                          "products"],
      ["asset_logs", "user_id",                             "users"],
      # booking_comments
      ["booking_comments", "booking_id",                    "bookings"],
      ["booking_comments", "user_id",                       "users"],
      # booking_line_item_instances
      ["booking_line_item_instances", "booking_line_item_id", "booking_line_items"],
      ["booking_line_item_instances", "product_instance_id",  "product_instances"],
      # booking_line_items
      ["booking_line_items", "booking_id",                  "bookings"],
      ["booking_line_items", "delivered_by_id",             "users"],
      ["booking_line_items", "delivery_location_id",        "locations"],
      ["booking_line_items", "fulfillment_location_id",     "locations"],
      ["booking_line_items", "location_transfer_id",        "location_transfers"],
      ["booking_line_items", "pickup_location_id",          "locations"],
      ["booking_line_items", "tax_rate_id",                 "tax_rates"],
      # booking_templates
      ["booking_templates", "client_id",                    "clients"],
      ["booking_templates", "company_id",                   "companies"],
      ["booking_templates", "created_by_id",                "users"],
      # bookings
      ["bookings", "cancelled_by_id",                       "users"],
      ["bookings", "client_id",                             "clients"],
      ["bookings", "collection_assigned_to_id",             "users"],
      ["bookings", "company_id",                            "companies"],
      ["bookings", "default_tax_rate_id",                   "tax_rates"],
      ["bookings", "instance_id",                           "instances"],
      ["bookings", "lead_id",                               "leads"],
      ["bookings", "manager_id",                            "users"],
      ["bookings", "project_type_id",                       "project_types"],
      ["bookings", "quote_approved_by_id",                  "users"],
      ["bookings", "recurring_booking_id",                  "recurring_bookings"],
      ["bookings", "tax_override_by_id",                    "users"],
      ["bookings", "venue_location_id",                     "locations"],
      # business_entities
      ["business_entities", "client_id",                    "clients"],
      ["business_entities", "company_id",                   "companies"],
      ["business_entities", "instance_id",                  "instances"],
      # client_communications
      ["client_communications", "client_id",                "clients"],
      ["client_communications", "company_id",               "companies"],
      ["client_communications", "contact_id",               "contacts"],
      ["client_communications", "user_id",                  "users"],
      # client_metrics
      ["client_metrics", "client_id",                       "clients"],
      # client_segments (UUID PK, bigint FK)
      ["client_segments", "company_id",                     "companies"],
      # client_surveys
      ["client_surveys", "booking_id",                      "bookings"],
      ["client_surveys", "client_id",                       "clients"],
      ["client_surveys", "company_id",                      "companies"],
      # client_taggings
      ["client_taggings", "client_id",                      "clients"],
      ["client_taggings", "client_tag_id",                  "client_tags"],
      ["client_taggings", "tagged_by_id",                   "users"],
      # client_tags
      ["client_tags", "company_id",                         "companies"],
      # client_users
      ["client_users", "client_id",                         "clients"],
      ["client_users", "contact_id",                        "contacts"],
      # clients
      ["clients", "account_manager_id",                     "users"],
      ["clients", "company_id",                             "companies"],
      ["clients", "instance_id",                            "instances"],
      ["clients", "parent_client_id",                       "clients"],
      ["clients", "tax_rate_id",                            "tax_rates"],
      # collection_views
      ["collection_views", "product_collection_id",         "product_collections"],
      ["collection_views", "user_id",                       "users"],
      # comment_upvotes
      ["comment_upvotes", "comment_id",                     "comments"],
      ["comment_upvotes", "user_id",                        "users"],
      # comments
      ["comments", "instance_id",                           "instances"],
      ["comments", "parent_comment_id",                     "comments"],
      ["comments", "user_id",                               "users"],
      # company_settings (UUID PK, bigint FK)
      ["company_settings", "company_id",                    "companies"],
      # contacts
      ["contacts", "client_id",                             "clients"],
      ["contacts", "company_id",                            "companies"],
      # contract_signatures
      ["contract_signatures", "contract_id",                "contracts"],
      ["contract_signatures", "user_id",                    "users"],
      # contracts
      ["contracts", "booking_id",                           "bookings"],
      ["contracts", "company_id",                           "companies"],
      # damage_reports
      ["damage_reports", "booking_id",                      "bookings"],
      ["damage_reports", "company_id",                      "companies"],
      ["damage_reports", "product_id",                      "products"],
      ["damage_reports", "reported_by_id",                  "users"],
      # delivery_notes (UUID PK, bigint FKs)
      ["delivery_notes", "booking_id",                      "bookings"],
      ["delivery_notes", "company_id",                      "companies"],
      # document_number_sequences
      ["document_number_sequences", "company_id",           "companies"],
      # document_templates
      ["document_templates", "company_id",                  "companies"],
      # email_campaigns (UUID PK, bigint FK)
      ["email_campaigns", "company_id",                     "companies"],
      # email_queues (bigint PK but has UUID FK to email_campaign – skip email_campaign_id/email_sequence_id)
      ["email_queues", "company_id",                        "companies"],
      ["email_queues", "instance_id",                       "instances"],
      # email_templates (UUID PK, bigint FK)
      ["email_templates", "company_id",                     "companies"],
      # expense_budgets (UUID PK, bigint FK)
      ["expense_budgets", "company_id",                     "companies"],
      # expenses (UUID PK, bigint FK)
      ["expenses", "company_id",                            "companies"],
      # financial_reports (UUID PK, bigint FKs)
      ["financial_reports", "company_id",                   "companies"],
      ["financial_reports", "generated_by_id",              "users"],
      # instances
      ["instances", "owner_id",                             "users"],
      # insurance_certificates
      ["insurance_certificates", "company_id",              "companies"],
      ["insurance_certificates", "product_id",              "products"],
      # invitation_codes
      ["invitation_codes", "company_id",                    "companies"],
      ["invitation_codes", "created_by_id",                 "users"],
      ["invitation_codes", "instance_id",                   "instances"],
      # invoices (UUID PK, bigint FKs)
      ["invoices", "booking_id",                            "bookings"],
      ["invoices", "company_id",                            "companies"],
      # kit_items
      ["kit_items", "kit_id",                               "kits"],
      ["kit_items", "product_id",                           "products"],
      # kits
      ["kits", "company_id",                                "companies"],
      ["kits", "instance_id",                               "instances"],
      # leads
      ["leads", "assigned_to_id",                           "users"],
      ["leads", "company_id",                               "companies"],
      ["leads", "converted_to_client_id",                   "clients"],
      # location_histories
      ["location_histories", "location_id",                 "locations"],
      ["location_histories", "moved_by_id",                 "users"],
      ["location_histories", "previous_location_id",        "locations"],
      # location_transfers
      ["location_transfers", "booking_id",                  "bookings"],
      ["location_transfers", "booking_line_item_id",        "booking_line_items"],
      ["location_transfers", "company_id",                  "companies"],
      ["location_transfers", "completed_by_id",             "users"],
      ["location_transfers", "from_location_id",            "locations"],
      ["location_transfers", "initiated_by_id",             "users"],
      ["location_transfers", "to_location_id",              "locations"],
      # locations
      ["locations", "client_id",                            "clients"],
      ["locations", "company_id",                           "companies"],
      ["locations", "instance_id",                          "instances"],
      ["locations", "parent_id",                            "locations"],
      # maintenance_jobs
      ["maintenance_jobs", "assigned_to_id",                "users"],
      ["maintenance_jobs", "company_id",                    "companies"],
      ["maintenance_jobs", "instance_id",                   "instances"],
      ["maintenance_jobs", "product_id",                    "products"],
      # maintenance_logs
      ["maintenance_logs", "maintenance_schedule_id",       "maintenance_schedules"],
      ["maintenance_logs", "performed_by_id",               "users"],
      # maintenance_schedules
      ["maintenance_schedules", "assigned_to_id",           "users"],
      ["maintenance_schedules", "company_id",               "companies"],
      ["maintenance_schedules", "product_id",               "products"],
      # manufacturers
      ["manufacturers", "company_id",                       "companies"],
      ["manufacturers", "instance_id",                      "instances"],
      # notes
      ["notes", "user_id",                                  "users"],
      # packing_lists (UUID PK, bigint FKs)
      ["packing_lists", "booking_id",                       "bookings"],
      ["packing_lists", "company_id",                       "companies"],
      # payment_plans
      ["payment_plans", "booking_id",                       "bookings"],
      # payments
      ["payments", "booking_id",                            "bookings"],
      ["payments", "instance_id",                           "instances"],
      # permission_groups
      ["permission_groups", "company_id",                   "companies"],
      ["permission_groups", "instance_id",                  "instances"],
      # positions
      ["positions", "company_id",                           "companies"],
      ["positions", "instance_id",                          "instances"],
      # pricing_rules
      ["pricing_rules", "company_id",                       "companies"],
      ["pricing_rules", "product_id",                       "products"],
      ["pricing_rules", "product_type_id",                  "product_types"],
      # pricing_structures (UUID PK, bigint FK)
      ["pricing_structures", "company_id",                  "companies"],
      # product_accessories
      ["product_accessories", "accessory_id",               "products"],
      ["product_accessories", "company_id",                 "companies"],
      ["product_accessories", "product_id",                 "products"],
      # product_asset_flags
      ["product_asset_flags", "asset_flag_id",              "asset_flags"],
      ["product_asset_flags", "product_id",                 "products"],
      # product_bundle_items
      ["product_bundle_items", "product_bundle_id",         "product_bundles"],
      ["product_bundle_items", "product_id",                "products"],
      # product_bundles
      ["product_bundles", "company_id",                     "companies"],
      ["product_bundles", "instance_id",                    "instances"],
      # product_collection_items
      ["product_collection_items", "added_by_id",           "users"],
      ["product_collection_items", "product_collection_id", "product_collections"],
      ["product_collection_items", "product_id",            "products"],
      # product_collections
      ["product_collections", "company_id",                 "companies"],
      ["product_collections", "parent_collection_id",       "product_collections"],
      # product_instances
      ["product_instances", "company_id",                   "companies"],
      ["product_instances", "current_location_id",          "locations"],
      ["product_instances", "maintenance_override_by_id",   "users"],
      ["product_instances", "product_id",                   "products"],
      # product_metrics
      ["product_metrics", "product_id",                     "products"],
      # product_types
      ["product_types", "company_id",                       "companies"],
      ["product_types", "instance_id",                      "instances"],
      ["product_types", "manufacturer_id",                  "manufacturers"],
      # product_variants (UUID PK, bigint FKs)
      ["product_variants", "company_id",                    "companies"],
      ["product_variants", "product_id",                    "products"],
      # products
      ["products", "company_id",                            "companies"],
      ["products", "instance_id",                           "instances"],
      ["products", "maintenance_override_by_id",            "users"],
      ["products", "product_type_id",                       "product_types"],
      ["products", "storage_location_id",                   "locations"],
      ["products", "tax_rate_id",                           "tax_rates"],
      # project_types
      ["project_types", "company_id",                       "companies"],
      ["project_types", "instance_id",                      "instances"],
      # quotes
      ["quotes", "booking_id",                              "bookings"],
      ["quotes", "company_id",                              "companies"],
      # receipts (UUID PK, bigint FKs)
      ["receipts", "booking_id",                            "bookings"],
      ["receipts", "company_id",                            "companies"],
      ["receipts", "payment_id",                            "payments"],
      # recurring_bookings
      ["recurring_bookings", "client_id",                   "clients"],
      ["recurring_bookings", "company_id",                  "companies"],
      ["recurring_bookings", "created_by_id",               "users"],
      # sales_tasks
      ["sales_tasks", "client_id",                          "clients"],
      ["sales_tasks", "company_id",                         "companies"],
      ["sales_tasks", "instance_id",                        "instances"],
      ["sales_tasks", "user_id",                            "users"],
      # scheduled_reports (UUID PK, bigint FK)
      ["scheduled_reports", "company_id",                   "companies"],
      # service_agreements
      ["service_agreements", "client_id",                   "clients"],
      ["service_agreements", "company_id",                  "companies"],
      # staff_applications
      ["staff_applications", "reviewer_id",                 "users"],
      ["staff_applications", "staff_role_id",               "staff_roles"],
      ["staff_applications", "user_id",                     "users"],
      # staff_assignments
      ["staff_assignments", "booking_id",                   "bookings"],
      ["staff_assignments", "staff_role_id",                "staff_roles"],
      ["staff_assignments", "user_id",                      "users"],
      # staff_roles
      ["staff_roles", "booking_id",                         "bookings"],
      ["staff_roles", "company_id",                         "companies"],
      ["staff_roles", "instance_id",                        "instances"],
      # tax_rates
      ["tax_rates", "company_id",                           "companies"],
      ["tax_rates", "parent_tax_rate_id",                   "tax_rates"],
      # user_certifications
      ["user_certifications", "company_id",                 "companies"],
      ["user_certifications", "user_id",                    "users"],
      # user_positions
      ["user_positions", "instance_id",                     "instances"],
      ["user_positions", "position_id",                     "positions"],
      ["user_positions", "user_id",                         "users"],
      # user_preferences
      ["user_preferences", "user_id",                       "users"],
      # users
      ["users", "company_id",                               "companies"],
      ["users", "instance_id",                              "instances"],
      ["users", "permission_group_id",                      "permission_groups"],
      # variant_options (UUID PK, bigint FK)
      ["variant_options", "company_id",                     "companies"],
      # variant_stock_histories (UUID PK, bigint FKs)
      ["variant_stock_histories", "company_id",             "companies"],
      ["variant_stock_histories", "location_id",            "locations"],
      ["variant_stock_histories", "user_id",                "users"],
      # waitlist_entries
      ["waitlist_entries", "instance_id",                   "instances"],
      # NOTE: booking_inspections / booking_inspection_items are created AFTER
      # this migration (20260325100000), so they are born with UUID PKs and
      # UUID FKs pointing to already-converted UUID columns. No handling needed.
    ]

    bigint_fk_columns.each do |(tbl, col, _parent)|
      shadow = col.sub(/_id$/, "_uuid")
      execute <<~SQL
        ALTER TABLE #{tbl} ADD COLUMN IF NOT EXISTS #{shadow} uuid;
      SQL
    end

    # Also add polymorphic uuid shadow columns
    # Format: [table, id_col, type_col, shadow_col]
    polymorphic_cols = [
      ["active_storage_attachments", "record_id",      "record_type",      "record_uuid"],
      ["addresses",                  "addressable_id",  "addressable_type", "addressable_uuid"],
      ["asset_assignments",          "assigned_to_id",  "assigned_to_type", "assigned_to_uuid"],
      ["booking_line_items",         "bookable_id",     "bookable_type",    "bookable_uuid"],
      ["comments",                   "commentable_id",  "commentable_type", "commentable_uuid"],
      ["location_histories",         "trackable_id",    "trackable_type",   "trackable_uuid"],
      ["notes",                      "notable_id",      "notable_type",     "notable_uuid"],
      ["waitlist_entries",           "bookable_id",     "bookable_type",    "bookable_uuid"],
      # variant_stock_histories: reference_id / reference_type (skip versions)
      ["variant_stock_histories",    "reference_id",    "reference_type",   "reference_uuid"],
    ]

    polymorphic_cols.each do |(tbl, _id_col, _type_col, shadow_col)|
      execute <<~SQL
        ALTER TABLE #{tbl} ADD COLUMN IF NOT EXISTS #{shadow_col} uuid;
      SQL
    end

    # =========================================================================
    # PHASE 3: Populate uuid FK shadow columns
    # =========================================================================

    bigint_fk_columns.each do |(tbl, col, parent_tbl)|
      shadow = col.sub(/_id$/, "_uuid")
      execute <<~SQL
        UPDATE #{tbl} AS child
        SET #{shadow} = parent.uuid
        FROM #{parent_tbl} AS parent
        WHERE child.#{col} = parent.id;
      SQL
    end

    # =========================================================================
    # PHASE 4: Populate polymorphic uuid shadow columns
    # =========================================================================

    # active_storage_attachments.record_id / record_type
    # Rails Active Storage attaches to any model; enumerate bigint-PK tables
    %w[
      active_storage_attachments
      active_storage_blobs
      active_storage_variant_records
      addresses
      asset_assignments
      asset_flags
      asset_group_products
      asset_group_watchers
      asset_groups
      asset_logs
      booking_comments
      booking_line_item_instances
      booking_line_items
      booking_templates
      bookings
      business_entities
      client_communications
      client_metrics
      client_surveys
      client_taggings
      client_tags
      client_users
      clients
      collection_views
      comment_upvotes
      comments
      companies
      contacts
      contract_signatures
      contracts
      damage_reports
      document_number_sequences
      document_templates
      email_queues
      instances
      insurance_certificates
      invitation_codes
      kit_items
      kits
      leads
      location_histories
      location_transfers
      locations
      maintenance_jobs
      maintenance_logs
      maintenance_schedules
      manufacturers
      notes
      payment_plans
      payments
      permission_groups
      positions
      pricing_rules
      product_accessories
      product_asset_flags
      product_bundle_items
      product_bundles
      product_collection_items
      product_collections
      product_instances
      product_metrics
      product_types
      products
      project_types
      quotes
      recurring_bookings
      sales_tasks
      service_agreements
      staff_applications
      staff_assignments
      staff_roles
      tax_rates
      user_certifications
      user_positions
      user_preferences
      users
      waitlist_entries
    ].each do |model_tbl|
      # Rails model name convention: table name singularized and camelcased
      # We'll map table → model class name
      model_class = model_tbl.classify
      execute <<~SQL
        UPDATE active_storage_attachments AS asa
        SET record_uuid = src.uuid
        FROM #{model_tbl} AS src
        WHERE asa.record_id = src.id
          AND asa.record_type = '#{model_class}';
      SQL
    end

    # addresses.addressable_id / addressable_type
    {
      "Client"         => "clients",
      "Company"        => "companies",
      "User"           => "users",
      "Contact"        => "contacts",
      "BusinessEntity" => "business_entities",
    }.each do |type_val, parent_tbl|
      execute <<~SQL
        UPDATE addresses AS child
        SET addressable_uuid = parent.uuid
        FROM #{parent_tbl} AS parent
        WHERE child.addressable_id = parent.id
          AND child.addressable_type = '#{type_val}';
      SQL
    end

    # asset_assignments.assigned_to_id / assigned_to_type
    {
      "User"    => "users",
      "Booking" => "bookings",
    }.each do |type_val, parent_tbl|
      execute <<~SQL
        UPDATE asset_assignments AS child
        SET assigned_to_uuid = parent.uuid
        FROM #{parent_tbl} AS parent
        WHERE child.assigned_to_id = parent.id
          AND child.assigned_to_type = '#{type_val}';
      SQL
    end

    # booking_line_items.bookable_id / bookable_type
    {
      "Product" => "products",
      "Kit"     => "kits",
    }.each do |type_val, parent_tbl|
      execute <<~SQL
        UPDATE booking_line_items AS child
        SET bookable_uuid = parent.uuid
        FROM #{parent_tbl} AS parent
        WHERE child.bookable_id = parent.id
          AND child.bookable_type = '#{type_val}';
      SQL
    end

    # comments.commentable_id / commentable_type – explicit type→table map
    {
      "Booking"         => "bookings",
      "BookingLineItem" => "booking_line_items",
      "Client"          => "clients",
      "Company"         => "companies",
      "Contact"         => "contacts",
      "DamageReport"    => "damage_reports",
      "InsuranceCertificate" => "insurance_certificates",
      "Kit"             => "kits",
      "Lead"            => "leads",
      "Location"        => "locations",
      "Manufacturer"    => "manufacturers",
      "Note"            => "notes",
      "Payment"         => "payments",
      "Product"         => "products",
      "ProductInstance" => "product_instances",
      "ProductType"     => "product_types",
      "Quote"           => "quotes",
      "User"            => "users",
    }.each do |type_val, parent_tbl|
      execute <<~SQL
        UPDATE comments AS child
        SET commentable_uuid = parent.uuid
        FROM #{parent_tbl} AS parent
        WHERE child.commentable_id = parent.id
          AND child.commentable_type = '#{type_val}';
      SQL
    end

    # location_histories.trackable_id / trackable_type
    {
      "Product"         => "products",
      "ProductInstance" => "product_instances",
      "Kit"             => "kits",
    }.each do |type_val, parent_tbl|
      execute <<~SQL
        UPDATE location_histories AS child
        SET trackable_uuid = parent.uuid
        FROM #{parent_tbl} AS parent
        WHERE child.trackable_id = parent.id
          AND child.trackable_type = '#{type_val}';
      SQL
    end

    # notes.notable_id / notable_type
    {
      "Booking"        => "bookings",
      "Client"         => "clients",
      "Company"        => "companies",
      "Contact"        => "contacts",
      "Lead"           => "leads",
      "Product"        => "products",
      "ProductInstance"=> "product_instances",
      "User"           => "users",
    }.each do |type_val, parent_tbl|
      execute <<~SQL
        UPDATE notes AS child
        SET notable_uuid = parent.uuid
        FROM #{parent_tbl} AS parent
        WHERE child.notable_id = parent.id
          AND child.notable_type = '#{type_val}';
      SQL
    end

    # waitlist_entries.bookable_id / bookable_type
    {
      "Product" => "products",
      "Kit"     => "kits",
    }.each do |type_val, parent_tbl|
      execute <<~SQL
        UPDATE waitlist_entries AS child
        SET bookable_uuid = parent.uuid
        FROM #{parent_tbl} AS parent
        WHERE child.bookable_id = parent.id
          AND child.bookable_type = '#{type_val}';
      SQL
    end

    # variant_stock_histories.reference_id / reference_type (polymorphic)
    {
      "Booking" => "bookings",
      "Payment" => "payments",
    }.each do |type_val, parent_tbl|
      execute <<~SQL
        UPDATE variant_stock_histories AS child
        SET reference_uuid = parent.uuid
        FROM #{parent_tbl} AS parent
        WHERE child.reference_id = parent.id
          AND child.reference_type = '#{type_val}';
      SQL
    end

    # =========================================================================
    # PHASE 5: Drop FK constraints, swap PKs on bigint-PK tables
    # =========================================================================
    # We must drop ALL FK constraints before swapping PKs, then recreate them
    # as UUID FKs after the column rename.

    # -- Drop all FK constraints that reference bigint-PK tables --
    execute <<~SQL
      ALTER TABLE active_storage_attachments DROP CONSTRAINT IF EXISTS fk_rails_c3b3935057;
      ALTER TABLE active_storage_variant_records DROP CONSTRAINT IF EXISTS fk_rails_993965df05;
      ALTER TABLE addresses DROP CONSTRAINT IF EXISTS fk_rails_d92b4b7aa5;
      ALTER TABLE asset_assignments DROP CONSTRAINT IF EXISTS fk_rails_3e32c43cbb;
      ALTER TABLE asset_assignments DROP CONSTRAINT IF EXISTS fk_rails_c52a5ef6d0;
      ALTER TABLE asset_assignments DROP CONSTRAINT IF EXISTS fk_rails_cb6a73ea19;
      ALTER TABLE asset_flags DROP CONSTRAINT IF EXISTS fk_rails_d56c7b7e4e;
      ALTER TABLE asset_flags DROP CONSTRAINT IF EXISTS fk_rails_56e59f8dc1;
      ALTER TABLE asset_group_products DROP CONSTRAINT IF EXISTS fk_rails_9c5a03ef04;
      ALTER TABLE asset_group_products DROP CONSTRAINT IF EXISTS fk_rails_c68a4d80a4;
      ALTER TABLE asset_group_watchers DROP CONSTRAINT IF EXISTS fk_rails_8e7ad6f6da;
      ALTER TABLE asset_group_watchers DROP CONSTRAINT IF EXISTS fk_rails_f2b0ea8b59;
      ALTER TABLE asset_groups DROP CONSTRAINT IF EXISTS fk_rails_1db2264b30;
      ALTER TABLE asset_groups DROP CONSTRAINT IF EXISTS fk_rails_b5f15985c0;
      ALTER TABLE asset_logs DROP CONSTRAINT IF EXISTS fk_rails_6ca2f2d2b7;
      ALTER TABLE asset_logs DROP CONSTRAINT IF EXISTS fk_rails_79aeacd1ae;
      ALTER TABLE asset_logs DROP CONSTRAINT IF EXISTS fk_rails_bdb1f31174;
      ALTER TABLE booking_comments DROP CONSTRAINT IF EXISTS fk_rails_2f4c4adbfd;
      ALTER TABLE booking_comments DROP CONSTRAINT IF EXISTS fk_rails_b0e83b91a4;
      ALTER TABLE booking_line_item_instances DROP CONSTRAINT IF EXISTS fk_rails_5b88a6c1f7;
      ALTER TABLE booking_line_item_instances DROP CONSTRAINT IF EXISTS fk_rails_1e36ae0aba;
      ALTER TABLE booking_line_items DROP CONSTRAINT IF EXISTS fk_rails_1a6a7c6e2a;
      ALTER TABLE booking_line_items DROP CONSTRAINT IF EXISTS fk_rails_11dfba6f8e;
      ALTER TABLE booking_line_items DROP CONSTRAINT IF EXISTS fk_rails_9e8c35b5c6;
      ALTER TABLE booking_line_items DROP CONSTRAINT IF EXISTS fk_rails_7b74e10e8b;
      ALTER TABLE booking_line_items DROP CONSTRAINT IF EXISTS fk_rails_4f28ca4b1b;
      ALTER TABLE booking_line_items DROP CONSTRAINT IF EXISTS fk_rails_cec8ef6e20;
      ALTER TABLE booking_line_items DROP CONSTRAINT IF EXISTS fk_rails_a58e35fd26;
      ALTER TABLE booking_templates DROP CONSTRAINT IF EXISTS fk_rails_25e3e4c2d4;
      ALTER TABLE booking_templates DROP CONSTRAINT IF EXISTS fk_rails_5a4ef6cd2b;
      ALTER TABLE booking_templates DROP CONSTRAINT IF EXISTS fk_rails_3a0ef64cf9;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_81f01f2f1e;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_632a8ad0a8;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_32a3e82d92;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_aae4db43e0;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_b7d2e7edab;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_6aa8cfe54b;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_e67e91e3a6;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_5aab3b0b55;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_2defc7cbf8;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_cc2a41e01a;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_fb51df5e27;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_45c1fa55e7;
      ALTER TABLE bookings DROP CONSTRAINT IF EXISTS fk_rails_0db8640e71;
      ALTER TABLE business_entities DROP CONSTRAINT IF EXISTS fk_rails_4c2b1e8f90;
      ALTER TABLE business_entities DROP CONSTRAINT IF EXISTS fk_rails_89b7512ad3;
      ALTER TABLE business_entities DROP CONSTRAINT IF EXISTS fk_rails_3c4ef75d02;
      ALTER TABLE client_communications DROP CONSTRAINT IF EXISTS fk_rails_9bad2bd3e6;
      ALTER TABLE client_communications DROP CONSTRAINT IF EXISTS fk_rails_12a8c6d9f0;
      ALTER TABLE client_communications DROP CONSTRAINT IF EXISTS fk_rails_e0c5f78d3a;
      ALTER TABLE client_communications DROP CONSTRAINT IF EXISTS fk_rails_9bad2bd3e6;
      ALTER TABLE client_metrics DROP CONSTRAINT IF EXISTS fk_rails_a6b31c53c9;
      ALTER TABLE client_segments DROP CONSTRAINT IF EXISTS fk_rails_f3b6a1e2c1;
      ALTER TABLE client_surveys DROP CONSTRAINT IF EXISTS fk_rails_16f32a5e08;
      ALTER TABLE client_surveys DROP CONSTRAINT IF EXISTS fk_rails_c94b2de134;
      ALTER TABLE client_surveys DROP CONSTRAINT IF EXISTS fk_rails_0fd2da0819;
      ALTER TABLE client_taggings DROP CONSTRAINT IF EXISTS fk_rails_0b14a08b79;
      ALTER TABLE client_taggings DROP CONSTRAINT IF EXISTS fk_rails_a7b28c1d96;
      ALTER TABLE client_tags DROP CONSTRAINT IF EXISTS fk_rails_e2c97a1a31;
      ALTER TABLE client_users DROP CONSTRAINT IF EXISTS fk_rails_1e56a38d95;
      ALTER TABLE client_users DROP CONSTRAINT IF EXISTS fk_rails_5e6a1b7cb2;
      ALTER TABLE clients DROP CONSTRAINT IF EXISTS fk_rails_0a9875ef34;
      ALTER TABLE clients DROP CONSTRAINT IF EXISTS fk_rails_b1cd9475ea;
      ALTER TABLE clients DROP CONSTRAINT IF EXISTS fk_rails_1fa5b62983;
      ALTER TABLE collection_views DROP CONSTRAINT IF EXISTS fk_rails_c0f92b5d3a;
      ALTER TABLE collection_views DROP CONSTRAINT IF EXISTS fk_rails_f4c6a89d0e;
      ALTER TABLE comment_upvotes DROP CONSTRAINT IF EXISTS fk_rails_3c1b2a9e07;
      ALTER TABLE comment_upvotes DROP CONSTRAINT IF EXISTS fk_rails_b8d9e04c5f;
      ALTER TABLE comments DROP CONSTRAINT IF EXISTS fk_rails_5e1d83a7f9;
      ALTER TABLE comments DROP CONSTRAINT IF EXISTS fk_rails_97a4b8c1d2;
      ALTER TABLE comments DROP CONSTRAINT IF EXISTS fk_rails_02a5fe69c3;
      ALTER TABLE company_settings DROP CONSTRAINT IF EXISTS fk_rails_c4ad1e86b5;
      ALTER TABLE contacts DROP CONSTRAINT IF EXISTS fk_rails_6ea5fd8329;
      ALTER TABLE contacts DROP CONSTRAINT IF EXISTS fk_rails_c8a4e21d70;
      ALTER TABLE contract_signatures DROP CONSTRAINT IF EXISTS fk_rails_5b2a6ef0c8;
      ALTER TABLE contract_signatures DROP CONSTRAINT IF EXISTS fk_rails_0e9b7cd3a1;
      ALTER TABLE contracts DROP CONSTRAINT IF EXISTS fk_rails_1c3a6ef98d;
      ALTER TABLE contracts DROP CONSTRAINT IF EXISTS fk_rails_7b4ef0c2a1;
      ALTER TABLE damage_reports DROP CONSTRAINT IF EXISTS fk_rails_b7c8f1d4ea;
      ALTER TABLE damage_reports DROP CONSTRAINT IF EXISTS fk_rails_a5e2d9b81c;
      ALTER TABLE damage_reports DROP CONSTRAINT IF EXISTS fk_rails_c6f2b4e71d;
      ALTER TABLE damage_reports DROP CONSTRAINT IF EXISTS fk_rails_9d0a3c7e2f;
      ALTER TABLE delivery_notes DROP CONSTRAINT IF EXISTS fk_rails_3e8bc2d9a1;
      ALTER TABLE delivery_notes DROP CONSTRAINT IF EXISTS fk_rails_6f4a0e2b7c;
      ALTER TABLE document_number_sequences DROP CONSTRAINT IF EXISTS fk_rails_7c1b4e5a98;
      ALTER TABLE document_templates DROP CONSTRAINT IF EXISTS fk_rails_2f8b4a9c01;
      ALTER TABLE email_campaigns DROP CONSTRAINT IF EXISTS fk_rails_a6e1f2c890;
      ALTER TABLE email_queues DROP CONSTRAINT IF EXISTS fk_rails_8d2b5c0e3a;
      ALTER TABLE email_queues DROP CONSTRAINT IF EXISTS fk_rails_4f9a1c6e72;
      ALTER TABLE email_templates DROP CONSTRAINT IF EXISTS fk_rails_0b9c3d7e8f;
      ALTER TABLE expense_budgets DROP CONSTRAINT IF EXISTS fk_rails_c7a4e1b62d;
      ALTER TABLE expenses DROP CONSTRAINT IF EXISTS fk_rails_3a1b8c5d7e;
      ALTER TABLE financial_reports DROP CONSTRAINT IF EXISTS fk_rails_d5e2b8f1c0;
      ALTER TABLE financial_reports DROP CONSTRAINT IF EXISTS fk_rails_8f3a7c2e6b;
      ALTER TABLE instances DROP CONSTRAINT IF EXISTS fk_rails_4e6a3c8f01;
      ALTER TABLE insurance_certificates DROP CONSTRAINT IF EXISTS fk_rails_7a9b2e1c53;
      ALTER TABLE insurance_certificates DROP CONSTRAINT IF EXISTS fk_rails_2e1d5a9c84;
      ALTER TABLE invitation_codes DROP CONSTRAINT IF EXISTS fk_rails_6b5c8d2e1a;
      ALTER TABLE invitation_codes DROP CONSTRAINT IF EXISTS fk_rails_7d9e3c1b4f;
      ALTER TABLE invitation_codes DROP CONSTRAINT IF EXISTS fk_rails_9a0c4b5e12;
      ALTER TABLE invoices DROP CONSTRAINT IF EXISTS fk_rails_1e8b6a3c75;
      ALTER TABLE invoices DROP CONSTRAINT IF EXISTS fk_rails_4c2e7d9a18;
      ALTER TABLE kit_items DROP CONSTRAINT IF EXISTS fk_rails_5e3b8c1a29;
      ALTER TABLE kit_items DROP CONSTRAINT IF EXISTS fk_rails_6a7c4d2e1b;
      ALTER TABLE kits DROP CONSTRAINT IF EXISTS fk_rails_8b5e3a1c47;
      ALTER TABLE kits DROP CONSTRAINT IF EXISTS fk_rails_9c6e2a4b58;
      ALTER TABLE leads DROP CONSTRAINT IF EXISTS fk_rails_7c2a5e8d1f;
      ALTER TABLE location_histories DROP CONSTRAINT IF EXISTS fk_rails_3b1e9c7a52;
      ALTER TABLE location_histories DROP CONSTRAINT IF EXISTS fk_rails_7a4c2b6e08;
      ALTER TABLE location_histories DROP CONSTRAINT IF EXISTS fk_rails_5d8b3c1a90;
      ALTER TABLE location_transfers DROP CONSTRAINT IF EXISTS fk_rails_0a3c7b1e56;
      ALTER TABLE location_transfers DROP CONSTRAINT IF EXISTS fk_rails_6b8c2d1a73;
      ALTER TABLE location_transfers DROP CONSTRAINT IF EXISTS fk_rails_4e9a5b7c01;
      ALTER TABLE location_transfers DROP CONSTRAINT IF EXISTS fk_rails_1c5e8a7b29;
      ALTER TABLE location_transfers DROP CONSTRAINT IF EXISTS fk_rails_9d3a1c8b47;
      ALTER TABLE location_transfers DROP CONSTRAINT IF EXISTS fk_rails_2b4e7c9a65;
      ALTER TABLE location_transfers DROP CONSTRAINT IF EXISTS fk_rails_8f1b3e5d90;
      ALTER TABLE locations DROP CONSTRAINT IF EXISTS fk_rails_3d9b2c8e1a;
      ALTER TABLE locations DROP CONSTRAINT IF EXISTS fk_rails_5c1a7e4b92;
      ALTER TABLE locations DROP CONSTRAINT IF EXISTS fk_rails_8e4a3c7b10;
      ALTER TABLE locations DROP CONSTRAINT IF EXISTS fk_rails_a7c9e5b2d3;
      ALTER TABLE maintenance_jobs DROP CONSTRAINT IF EXISTS fk_rails_6a3c2b7e19;
      ALTER TABLE maintenance_jobs DROP CONSTRAINT IF EXISTS fk_rails_1c8b5e3a47;
      ALTER TABLE maintenance_jobs DROP CONSTRAINT IF EXISTS fk_rails_9b7d4e2c5a;
      ALTER TABLE maintenance_jobs DROP CONSTRAINT IF EXISTS fk_rails_4e2b8a5c37;
      ALTER TABLE maintenance_logs DROP CONSTRAINT IF EXISTS fk_rails_7a5b1e4c82;
      ALTER TABLE maintenance_logs DROP CONSTRAINT IF EXISTS fk_rails_3c9a6e2b15;
      ALTER TABLE maintenance_schedules DROP CONSTRAINT IF EXISTS fk_rails_1b5e7a3c90;
      ALTER TABLE maintenance_schedules DROP CONSTRAINT IF EXISTS fk_rails_8c2e6b1a37;
      ALTER TABLE maintenance_schedules DROP CONSTRAINT IF EXISTS fk_rails_5a7b4c3e09;
      ALTER TABLE manufacturers DROP CONSTRAINT IF EXISTS fk_rails_9e2a5b7c14;
      ALTER TABLE manufacturers DROP CONSTRAINT IF EXISTS fk_rails_3b8c1d6a47;
      ALTER TABLE notes DROP CONSTRAINT IF EXISTS fk_rails_7c4a2b9e50;
      ALTER TABLE packing_lists DROP CONSTRAINT IF EXISTS fk_rails_c4a2d8e150;
      ALTER TABLE packing_lists DROP CONSTRAINT IF EXISTS fk_rails_5a8b3e1c29;
      ALTER TABLE payment_plans DROP CONSTRAINT IF EXISTS fk_rails_2e4a8c7b35;
      ALTER TABLE payments DROP CONSTRAINT IF EXISTS fk_rails_6c3b7e2a19;
      ALTER TABLE payments DROP CONSTRAINT IF EXISTS fk_rails_8a4b1e5c72;
      ALTER TABLE permission_groups DROP CONSTRAINT IF EXISTS fk_rails_3b9a5c7e01;
      ALTER TABLE permission_groups DROP CONSTRAINT IF EXISTS fk_rails_7e2c4a1b58;
      ALTER TABLE positions DROP CONSTRAINT IF EXISTS fk_rails_1c5b8e3a97;
      ALTER TABLE positions DROP CONSTRAINT IF EXISTS fk_rails_9a4e2b7c31;
      ALTER TABLE pricing_rules DROP CONSTRAINT IF EXISTS fk_rails_4b8c1e7a25;
      ALTER TABLE pricing_rules DROP CONSTRAINT IF EXISTS fk_rails_7c2a5b1e63;
      ALTER TABLE pricing_rules DROP CONSTRAINT IF EXISTS fk_rails_5e9a3c8b14;
      ALTER TABLE pricing_structures DROP CONSTRAINT IF EXISTS fk_rails_2a1b4e8c73;
      ALTER TABLE product_accessories DROP CONSTRAINT IF EXISTS fk_rails_8b5c1a7e29;
      ALTER TABLE product_accessories DROP CONSTRAINT IF EXISTS fk_rails_3e1a7c4b95;
      ALTER TABLE product_accessories DROP CONSTRAINT IF EXISTS fk_rails_6a2c8b5e17;
      ALTER TABLE product_asset_flags DROP CONSTRAINT IF EXISTS fk_rails_1b4e7c3a98;
      ALTER TABLE product_asset_flags DROP CONSTRAINT IF EXISTS fk_rails_5a9c2b8e04;
      ALTER TABLE product_bundle_items DROP CONSTRAINT IF EXISTS fk_rails_7c3b5a1e48;
      ALTER TABLE product_bundle_items DROP CONSTRAINT IF EXISTS fk_rails_2e8a4b6c91;
      ALTER TABLE product_bundles DROP CONSTRAINT IF EXISTS fk_rails_9e1c4a5b73;
      ALTER TABLE product_bundles DROP CONSTRAINT IF EXISTS fk_rails_4a7b2c9e15;
      ALTER TABLE product_collection_items DROP CONSTRAINT IF EXISTS fk_rails_6b2a9c3e57;
      ALTER TABLE product_collection_items DROP CONSTRAINT IF EXISTS fk_rails_1e5a8b7c20;
      ALTER TABLE product_collection_items DROP CONSTRAINT IF EXISTS fk_rails_3c7b4a1e89;
      ALTER TABLE product_collections DROP CONSTRAINT IF EXISTS fk_rails_8a5c1b4e36;
      ALTER TABLE product_instances DROP CONSTRAINT IF EXISTS fk_rails_2c8b3a7e91;
      ALTER TABLE product_instances DROP CONSTRAINT IF EXISTS fk_rails_7e4a1b5c08;
      ALTER TABLE product_instances DROP CONSTRAINT IF EXISTS fk_rails_3b9c6a2e74;
      ALTER TABLE product_instances DROP CONSTRAINT IF EXISTS fk_rails_1a5e8c4b27;
      ALTER TABLE product_metrics DROP CONSTRAINT IF EXISTS fk_rails_5b3e9a7c12;
      ALTER TABLE product_types DROP CONSTRAINT IF EXISTS fk_rails_9c1a4e6b38;
      ALTER TABLE product_types DROP CONSTRAINT IF EXISTS fk_rails_4b7c2e1a85;
      ALTER TABLE product_types DROP CONSTRAINT IF EXISTS fk_rails_8e5b3c9a20;
      ALTER TABLE product_variants DROP CONSTRAINT IF EXISTS fk_rails_3a2b6c8e15;
      ALTER TABLE product_variants DROP CONSTRAINT IF EXISTS fk_rails_7e4c1a9b56;
      ALTER TABLE products DROP CONSTRAINT IF EXISTS fk_rails_5b8c3e2a79;
      ALTER TABLE products DROP CONSTRAINT IF EXISTS fk_rails_2e6a4c1b93;
      ALTER TABLE products DROP CONSTRAINT IF EXISTS fk_rails_1a7b5e3c48;
      ALTER TABLE products DROP CONSTRAINT IF EXISTS fk_rails_6c9a2b4e07;
      ALTER TABLE products DROP CONSTRAINT IF EXISTS fk_rails_4e1b7c5a82;
      ALTER TABLE products DROP CONSTRAINT IF EXISTS fk_rails_8b2c6a3e59;
      ALTER TABLE products DROP CONSTRAINT IF EXISTS fk_rails_3c7a1e5b26;
      ALTER TABLE project_types DROP CONSTRAINT IF EXISTS fk_rails_9a4b8c1e35;
      ALTER TABLE project_types DROP CONSTRAINT IF EXISTS fk_rails_5e7b2c4a98;
      ALTER TABLE quotes DROP CONSTRAINT IF EXISTS fk_rails_1c3a8e6b74;
      ALTER TABLE quotes DROP CONSTRAINT IF EXISTS fk_rails_7b5e2a9c18;
      ALTER TABLE receipts DROP CONSTRAINT IF EXISTS fk_rails_4e9a1c7b53;
      ALTER TABLE receipts DROP CONSTRAINT IF EXISTS fk_rails_6b3c5e8a21;
      ALTER TABLE receipts DROP CONSTRAINT IF EXISTS fk_rails_2a7b4e1c96;
      ALTER TABLE recurring_bookings DROP CONSTRAINT IF EXISTS fk_rails_8c2b5a1e73;
      ALTER TABLE recurring_bookings DROP CONSTRAINT IF EXISTS fk_rails_3e6a9c4b07;
      ALTER TABLE recurring_bookings DROP CONSTRAINT IF EXISTS fk_rails_1b5c8e3a94;
      ALTER TABLE sales_tasks DROP CONSTRAINT IF EXISTS fk_rails_9a4c2b7e36;
      ALTER TABLE sales_tasks DROP CONSTRAINT IF EXISTS fk_rails_5b8c1e3a07;
      ALTER TABLE sales_tasks DROP CONSTRAINT IF EXISTS fk_rails_7e2b4a9c51;
      ALTER TABLE sales_tasks DROP CONSTRAINT IF EXISTS fk_rails_3c6a8b5e14;
      ALTER TABLE scheduled_reports DROP CONSTRAINT IF EXISTS fk_rails_4e1b9a7c83;
      ALTER TABLE service_agreements DROP CONSTRAINT IF EXISTS fk_rails_2b5a7c3e96;
      ALTER TABLE service_agreements DROP CONSTRAINT IF EXISTS fk_rails_8c1e4b6a29;
      ALTER TABLE staff_applications DROP CONSTRAINT IF EXISTS fk_rails_6a3c9b7e12;
      ALTER TABLE staff_applications DROP CONSTRAINT IF EXISTS fk_rails_1e8b4a5c70;
      ALTER TABLE staff_applications DROP CONSTRAINT IF EXISTS fk_rails_9c2a6e3b47;
      ALTER TABLE staff_assignments DROP CONSTRAINT IF EXISTS fk_rails_3b7c1a5e28;
      ALTER TABLE staff_assignments DROP CONSTRAINT IF EXISTS fk_rails_7e4a2c9b15;
      ALTER TABLE staff_assignments DROP CONSTRAINT IF EXISTS fk_rails_5c8b3e1a96;
      ALTER TABLE staff_roles DROP CONSTRAINT IF EXISTS fk_rails_2a4c7b9e13;
      ALTER TABLE staff_roles DROP CONSTRAINT IF EXISTS fk_rails_6b8e1a5c49;
      ALTER TABLE staff_roles DROP CONSTRAINT IF EXISTS fk_rails_9e3c5a2b78;
      ALTER TABLE tax_rates DROP CONSTRAINT IF EXISTS fk_rails_7a1b4e9c52;
      ALTER TABLE user_certifications DROP CONSTRAINT IF EXISTS fk_rails_4c9a2b5e17;
      ALTER TABLE user_certifications DROP CONSTRAINT IF EXISTS fk_rails_8e3b7c1a64;
      ALTER TABLE user_positions DROP CONSTRAINT IF EXISTS fk_rails_5b1c8a4e93;
      ALTER TABLE user_positions DROP CONSTRAINT IF EXISTS fk_rails_2e6a3c9b18;
      ALTER TABLE user_positions DROP CONSTRAINT IF EXISTS fk_rails_9a4b7e2c35;
      ALTER TABLE user_preferences DROP CONSTRAINT IF EXISTS fk_rails_6c1e8a5b72;
      ALTER TABLE users DROP CONSTRAINT IF EXISTS fk_rails_8b3c5a2e19;
      ALTER TABLE users DROP CONSTRAINT IF EXISTS fk_rails_1a7e4b9c56;
      ALTER TABLE users DROP CONSTRAINT IF EXISTS fk_rails_4e9c2a7b83;
      ALTER TABLE variant_options DROP CONSTRAINT IF EXISTS fk_rails_3a5b8c2e71;
      ALTER TABLE variant_stock_histories DROP CONSTRAINT IF EXISTS fk_rails_7c1e4a9b28;
      ALTER TABLE variant_stock_histories DROP CONSTRAINT IF EXISTS fk_rails_5b8a2c4e73;
      ALTER TABLE variant_stock_histories DROP CONSTRAINT IF EXISTS fk_rails_9e3b6c1a57;
      ALTER TABLE waitlist_entries DROP CONSTRAINT IF EXISTS fk_rails_2a7c5b3e89;
    SQL

    # Use a safer approach: drop ALL FK constraints by querying pg_constraint
    # This catches any FK whose name we may have guessed wrong above.
    execute <<~SQL
      DO $$
      DECLARE
        r RECORD;
      BEGIN
        FOR r IN
          SELECT tc.table_name, tc.constraint_name
          FROM information_schema.table_constraints tc
          JOIN information_schema.constraint_column_usage ccu
            ON tc.constraint_name = ccu.constraint_name
           AND tc.table_schema = ccu.table_schema
          WHERE tc.constraint_type = 'FOREIGN KEY'
            AND tc.table_schema = 'public'
        LOOP
          EXECUTE format('ALTER TABLE %I DROP CONSTRAINT IF EXISTS %I',
                         r.table_name, r.constraint_name);
        END LOOP;
      END $$;
    SQL

    # -- Swap PKs: drop old PK constraint, drop old id column, rename uuid → id, add PK --
    bigint_pk_tables = %w[
      active_storage_attachments
      active_storage_blobs
      active_storage_variant_records
      addresses
      asset_assignments
      asset_flags
      asset_group_products
      asset_group_watchers
      asset_groups
      asset_logs
      booking_comments
      booking_line_item_instances
      booking_line_items
      booking_templates
      bookings
      business_entities
      client_communications
      client_metrics
      client_surveys
      client_taggings
      client_tags
      client_users
      clients
      collection_views
      comment_upvotes
      comments
      companies
      contacts
      contract_signatures
      contracts
      damage_reports
      document_number_sequences
      document_templates
      email_queues
      instances
      insurance_certificates
      invitation_codes
      kit_items
      kits
      leads
      location_histories
      location_transfers
      locations
      maintenance_jobs
      maintenance_logs
      maintenance_schedules
      manufacturers
      notes
      payment_plans
      payments
      permission_groups
      positions
      pricing_rules
      product_accessories
      product_asset_flags
      product_bundle_items
      product_bundles
      product_collection_items
      product_collections
      product_instances
      product_metrics
      product_types
      products
      project_types
      quotes
      recurring_bookings
      sales_tasks
      service_agreements
      staff_applications
      staff_assignments
      staff_roles
      tax_rates
      user_certifications
      user_positions
      user_preferences
      users
      waitlist_entries
    ]

    bigint_pk_tables.each do |tbl|
      execute <<~SQL
        ALTER TABLE #{tbl} DROP CONSTRAINT #{tbl}_pkey;
        ALTER TABLE #{tbl} DROP COLUMN id;
        ALTER TABLE #{tbl} RENAME COLUMN uuid TO id;
        ALTER TABLE #{tbl} ADD PRIMARY KEY (id);
      SQL
    end

    # =========================================================================
    # PHASE 6: Drop old bigint FK columns, rename uuid FK columns
    # =========================================================================

    bigint_fk_columns.each do |(tbl, col, _parent)|
      shadow = col.sub(/_id$/, "_uuid")
      execute <<~SQL
        ALTER TABLE #{tbl} DROP COLUMN #{col};
        ALTER TABLE #{tbl} RENAME COLUMN #{shadow} TO #{col};
      SQL
    end

    # Drop old polymorphic bigint columns, rename uuid shadows
    polymorphic_fk_swaps = [
      # [table, old_id_col, old_type_col, shadow_col]
      # We keep the type column (string, no change needed), just swap the id col
      ["active_storage_attachments", "record_id",     "record_uuid"],
      ["addresses",                  "addressable_id", "addressable_uuid"],
      ["asset_assignments",          "assigned_to_id", "assigned_to_uuid"],
      ["booking_line_items",         "bookable_id",    "bookable_uuid"],
      ["comments",                   "commentable_id", "commentable_uuid"],
      ["location_histories",         "trackable_id",   "trackable_uuid"],
      ["notes",                      "notable_id",     "notable_uuid"],
      ["waitlist_entries",           "bookable_id",    "bookable_uuid"],
      ["variant_stock_histories",    "reference_id",   "reference_uuid"],
    ]

    polymorphic_fk_swaps.each do |(tbl, old_col, shadow_col)|
      execute <<~SQL
        ALTER TABLE #{tbl} DROP COLUMN #{old_col};
        ALTER TABLE #{tbl} RENAME COLUMN #{shadow_col} TO #{old_col};
      SQL
    end

    # =========================================================================
    # PHASE 7: Recreate FK constraints (now all UUID → UUID)
    # =========================================================================

    execute <<~SQL
      -- active_storage
      ALTER TABLE active_storage_attachments
        ADD CONSTRAINT fk_rails_c3b3935057
        FOREIGN KEY (blob_id) REFERENCES active_storage_blobs(id);
      ALTER TABLE active_storage_variant_records
        ADD CONSTRAINT fk_rails_993965df05
        FOREIGN KEY (blob_id) REFERENCES active_storage_blobs(id);

      -- addresses
      ALTER TABLE addresses
        ADD CONSTRAINT fk_addresses_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- asset_assignments
      ALTER TABLE asset_assignments
        ADD CONSTRAINT fk_asset_assignments_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE asset_assignments
        ADD CONSTRAINT fk_asset_assignments_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);
      ALTER TABLE asset_assignments
        ADD CONSTRAINT fk_asset_assignments_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- asset_flags
      ALTER TABLE asset_flags
        ADD CONSTRAINT fk_asset_flags_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE asset_flags
        ADD CONSTRAINT fk_asset_flags_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- asset_group_products
      ALTER TABLE asset_group_products
        ADD CONSTRAINT fk_asset_group_products_asset_group
        FOREIGN KEY (asset_group_id) REFERENCES asset_groups(id);
      ALTER TABLE asset_group_products
        ADD CONSTRAINT fk_asset_group_products_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- asset_group_watchers
      ALTER TABLE asset_group_watchers
        ADD CONSTRAINT fk_asset_group_watchers_asset_group
        FOREIGN KEY (asset_group_id) REFERENCES asset_groups(id);
      ALTER TABLE asset_group_watchers
        ADD CONSTRAINT fk_asset_group_watchers_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- asset_groups
      ALTER TABLE asset_groups
        ADD CONSTRAINT fk_asset_groups_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE asset_groups
        ADD CONSTRAINT fk_asset_groups_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- asset_logs
      ALTER TABLE asset_logs
        ADD CONSTRAINT fk_asset_logs_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE asset_logs
        ADD CONSTRAINT fk_asset_logs_product
        FOREIGN KEY (product_id) REFERENCES products(id);
      ALTER TABLE asset_logs
        ADD CONSTRAINT fk_asset_logs_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- booking_comments
      ALTER TABLE booking_comments
        ADD CONSTRAINT fk_booking_comments_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE booking_comments
        ADD CONSTRAINT fk_booking_comments_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- booking_line_item_instances
      ALTER TABLE booking_line_item_instances
        ADD CONSTRAINT fk_booking_line_item_instances_bli
        FOREIGN KEY (booking_line_item_id) REFERENCES booking_line_items(id);
      ALTER TABLE booking_line_item_instances
        ADD CONSTRAINT fk_booking_line_item_instances_pi
        FOREIGN KEY (product_instance_id) REFERENCES product_instances(id);

      -- booking_line_items
      ALTER TABLE booking_line_items
        ADD CONSTRAINT fk_booking_line_items_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE booking_line_items
        ADD CONSTRAINT fk_booking_line_items_delivered_by
        FOREIGN KEY (delivered_by_id) REFERENCES users(id);
      ALTER TABLE booking_line_items
        ADD CONSTRAINT fk_booking_line_items_delivery_location
        FOREIGN KEY (delivery_location_id) REFERENCES locations(id);
      ALTER TABLE booking_line_items
        ADD CONSTRAINT fk_booking_line_items_fulfillment_location
        FOREIGN KEY (fulfillment_location_id) REFERENCES locations(id);
      ALTER TABLE booking_line_items
        ADD CONSTRAINT fk_booking_line_items_location_transfer
        FOREIGN KEY (location_transfer_id) REFERENCES location_transfers(id);
      ALTER TABLE booking_line_items
        ADD CONSTRAINT fk_booking_line_items_pickup_location
        FOREIGN KEY (pickup_location_id) REFERENCES locations(id);
      ALTER TABLE booking_line_items
        ADD CONSTRAINT fk_booking_line_items_tax_rate
        FOREIGN KEY (tax_rate_id) REFERENCES tax_rates(id);

      -- booking_templates
      ALTER TABLE booking_templates
        ADD CONSTRAINT fk_booking_templates_client
        FOREIGN KEY (client_id) REFERENCES clients(id);
      ALTER TABLE booking_templates
        ADD CONSTRAINT fk_booking_templates_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE booking_templates
        ADD CONSTRAINT fk_booking_templates_created_by
        FOREIGN KEY (created_by_id) REFERENCES users(id);

      -- bookings
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_cancelled_by
        FOREIGN KEY (cancelled_by_id) REFERENCES users(id) ON DELETE SET NULL;
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_client
        FOREIGN KEY (client_id) REFERENCES clients(id);
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_collection_assigned_to
        FOREIGN KEY (collection_assigned_to_id) REFERENCES users(id);
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_default_tax_rate
        FOREIGN KEY (default_tax_rate_id) REFERENCES tax_rates(id);
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_lead
        FOREIGN KEY (lead_id) REFERENCES leads(id);
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_manager
        FOREIGN KEY (manager_id) REFERENCES users(id);
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_project_type
        FOREIGN KEY (project_type_id) REFERENCES project_types(id);
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_quote_approved_by
        FOREIGN KEY (quote_approved_by_id) REFERENCES users(id) ON DELETE SET NULL;
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_recurring_booking
        FOREIGN KEY (recurring_booking_id) REFERENCES recurring_bookings(id);
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_tax_override_by
        FOREIGN KEY (tax_override_by_id) REFERENCES users(id);
      ALTER TABLE bookings
        ADD CONSTRAINT fk_bookings_venue_location
        FOREIGN KEY (venue_location_id) REFERENCES locations(id);

      -- business_entities
      ALTER TABLE business_entities
        ADD CONSTRAINT fk_business_entities_client
        FOREIGN KEY (client_id) REFERENCES clients(id);
      ALTER TABLE business_entities
        ADD CONSTRAINT fk_business_entities_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE business_entities
        ADD CONSTRAINT fk_business_entities_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- client_communications
      ALTER TABLE client_communications
        ADD CONSTRAINT fk_client_communications_client
        FOREIGN KEY (client_id) REFERENCES clients(id);
      ALTER TABLE client_communications
        ADD CONSTRAINT fk_client_communications_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE client_communications
        ADD CONSTRAINT fk_client_communications_contact
        FOREIGN KEY (contact_id) REFERENCES contacts(id);
      ALTER TABLE client_communications
        ADD CONSTRAINT fk_client_communications_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- client_metrics
      ALTER TABLE client_metrics
        ADD CONSTRAINT fk_client_metrics_client
        FOREIGN KEY (client_id) REFERENCES clients(id);

      -- client_segments
      ALTER TABLE client_segments
        ADD CONSTRAINT fk_client_segments_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- client_surveys
      ALTER TABLE client_surveys
        ADD CONSTRAINT fk_client_surveys_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE client_surveys
        ADD CONSTRAINT fk_client_surveys_client
        FOREIGN KEY (client_id) REFERENCES clients(id);
      ALTER TABLE client_surveys
        ADD CONSTRAINT fk_client_surveys_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- client_taggings
      ALTER TABLE client_taggings
        ADD CONSTRAINT fk_client_taggings_client
        FOREIGN KEY (client_id) REFERENCES clients(id);
      ALTER TABLE client_taggings
        ADD CONSTRAINT fk_client_taggings_client_tag
        FOREIGN KEY (client_tag_id) REFERENCES client_tags(id);
      ALTER TABLE client_taggings
        ADD CONSTRAINT fk_client_taggings_tagged_by
        FOREIGN KEY (tagged_by_id) REFERENCES users(id);

      -- client_tags
      ALTER TABLE client_tags
        ADD CONSTRAINT fk_client_tags_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- client_users
      ALTER TABLE client_users
        ADD CONSTRAINT fk_client_users_client
        FOREIGN KEY (client_id) REFERENCES clients(id);
      ALTER TABLE client_users
        ADD CONSTRAINT fk_client_users_contact
        FOREIGN KEY (contact_id) REFERENCES contacts(id);

      -- clients
      ALTER TABLE clients
        ADD CONSTRAINT fk_clients_account_manager
        FOREIGN KEY (account_manager_id) REFERENCES users(id);
      ALTER TABLE clients
        ADD CONSTRAINT fk_clients_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE clients
        ADD CONSTRAINT fk_clients_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);
      ALTER TABLE clients
        ADD CONSTRAINT fk_clients_parent_client
        FOREIGN KEY (parent_client_id) REFERENCES clients(id);
      ALTER TABLE clients
        ADD CONSTRAINT fk_clients_tax_rate
        FOREIGN KEY (tax_rate_id) REFERENCES tax_rates(id);

      -- collection_views
      ALTER TABLE collection_views
        ADD CONSTRAINT fk_collection_views_product_collection
        FOREIGN KEY (product_collection_id) REFERENCES product_collections(id);
      ALTER TABLE collection_views
        ADD CONSTRAINT fk_collection_views_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- comment_upvotes
      ALTER TABLE comment_upvotes
        ADD CONSTRAINT fk_comment_upvotes_comment
        FOREIGN KEY (comment_id) REFERENCES comments(id);
      ALTER TABLE comment_upvotes
        ADD CONSTRAINT fk_comment_upvotes_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- comments
      ALTER TABLE comments
        ADD CONSTRAINT fk_comments_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);
      ALTER TABLE comments
        ADD CONSTRAINT fk_comments_parent_comment
        FOREIGN KEY (parent_comment_id) REFERENCES comments(id);
      ALTER TABLE comments
        ADD CONSTRAINT fk_comments_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- company_settings
      ALTER TABLE company_settings
        ADD CONSTRAINT fk_company_settings_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- contacts
      ALTER TABLE contacts
        ADD CONSTRAINT fk_contacts_client
        FOREIGN KEY (client_id) REFERENCES clients(id);
      ALTER TABLE contacts
        ADD CONSTRAINT fk_contacts_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- contract_signatures
      ALTER TABLE contract_signatures
        ADD CONSTRAINT fk_contract_signatures_contract
        FOREIGN KEY (contract_id) REFERENCES contracts(id);
      ALTER TABLE contract_signatures
        ADD CONSTRAINT fk_contract_signatures_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- contracts
      ALTER TABLE contracts
        ADD CONSTRAINT fk_contracts_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE contracts
        ADD CONSTRAINT fk_contracts_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- damage_reports
      ALTER TABLE damage_reports
        ADD CONSTRAINT fk_damage_reports_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE damage_reports
        ADD CONSTRAINT fk_damage_reports_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE damage_reports
        ADD CONSTRAINT fk_damage_reports_product
        FOREIGN KEY (product_id) REFERENCES products(id);
      ALTER TABLE damage_reports
        ADD CONSTRAINT fk_damage_reports_reported_by
        FOREIGN KEY (reported_by_id) REFERENCES users(id);

      -- delivery_notes
      ALTER TABLE delivery_notes
        ADD CONSTRAINT fk_delivery_notes_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE delivery_notes
        ADD CONSTRAINT fk_delivery_notes_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- document_number_sequences
      ALTER TABLE document_number_sequences
        ADD CONSTRAINT fk_document_number_sequences_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- document_templates
      ALTER TABLE document_templates
        ADD CONSTRAINT fk_document_templates_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- email_campaigns
      ALTER TABLE email_campaigns
        ADD CONSTRAINT fk_email_campaigns_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- email_queues
      ALTER TABLE email_queues
        ADD CONSTRAINT fk_email_queues_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE email_queues
        ADD CONSTRAINT fk_email_queues_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- email_templates
      ALTER TABLE email_templates
        ADD CONSTRAINT fk_email_templates_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- expense_budgets
      ALTER TABLE expense_budgets
        ADD CONSTRAINT fk_expense_budgets_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- expenses
      ALTER TABLE expenses
        ADD CONSTRAINT fk_expenses_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- financial_reports
      ALTER TABLE financial_reports
        ADD CONSTRAINT fk_financial_reports_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE financial_reports
        ADD CONSTRAINT fk_financial_reports_generated_by
        FOREIGN KEY (generated_by_id) REFERENCES users(id);

      -- instances
      ALTER TABLE instances
        ADD CONSTRAINT fk_instances_owner
        FOREIGN KEY (owner_id) REFERENCES users(id);

      -- insurance_certificates
      ALTER TABLE insurance_certificates
        ADD CONSTRAINT fk_insurance_certificates_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE insurance_certificates
        ADD CONSTRAINT fk_insurance_certificates_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- invitation_codes
      ALTER TABLE invitation_codes
        ADD CONSTRAINT fk_invitation_codes_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE invitation_codes
        ADD CONSTRAINT fk_invitation_codes_created_by
        FOREIGN KEY (created_by_id) REFERENCES users(id);
      ALTER TABLE invitation_codes
        ADD CONSTRAINT fk_invitation_codes_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- invoices
      ALTER TABLE invoices
        ADD CONSTRAINT fk_invoices_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE invoices
        ADD CONSTRAINT fk_invoices_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- kit_items
      ALTER TABLE kit_items
        ADD CONSTRAINT fk_kit_items_kit
        FOREIGN KEY (kit_id) REFERENCES kits(id);
      ALTER TABLE kit_items
        ADD CONSTRAINT fk_kit_items_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- kits
      ALTER TABLE kits
        ADD CONSTRAINT fk_kits_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE kits
        ADD CONSTRAINT fk_kits_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- leads
      ALTER TABLE leads
        ADD CONSTRAINT fk_leads_assigned_to
        FOREIGN KEY (assigned_to_id) REFERENCES users(id);
      ALTER TABLE leads
        ADD CONSTRAINT fk_leads_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE leads
        ADD CONSTRAINT fk_leads_converted_to_client
        FOREIGN KEY (converted_to_client_id) REFERENCES clients(id);

      -- location_histories
      ALTER TABLE location_histories
        ADD CONSTRAINT fk_location_histories_location
        FOREIGN KEY (location_id) REFERENCES locations(id);
      ALTER TABLE location_histories
        ADD CONSTRAINT fk_location_histories_moved_by
        FOREIGN KEY (moved_by_id) REFERENCES users(id);
      ALTER TABLE location_histories
        ADD CONSTRAINT fk_location_histories_previous_location
        FOREIGN KEY (previous_location_id) REFERENCES locations(id);

      -- location_transfers
      ALTER TABLE location_transfers
        ADD CONSTRAINT fk_location_transfers_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE location_transfers
        ADD CONSTRAINT fk_location_transfers_booking_line_item
        FOREIGN KEY (booking_line_item_id) REFERENCES booking_line_items(id);
      ALTER TABLE location_transfers
        ADD CONSTRAINT fk_location_transfers_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE location_transfers
        ADD CONSTRAINT fk_location_transfers_completed_by
        FOREIGN KEY (completed_by_id) REFERENCES users(id);
      ALTER TABLE location_transfers
        ADD CONSTRAINT fk_location_transfers_from_location
        FOREIGN KEY (from_location_id) REFERENCES locations(id);
      ALTER TABLE location_transfers
        ADD CONSTRAINT fk_location_transfers_initiated_by
        FOREIGN KEY (initiated_by_id) REFERENCES users(id);
      ALTER TABLE location_transfers
        ADD CONSTRAINT fk_location_transfers_to_location
        FOREIGN KEY (to_location_id) REFERENCES locations(id);

      -- locations
      ALTER TABLE locations
        ADD CONSTRAINT fk_locations_client
        FOREIGN KEY (client_id) REFERENCES clients(id);
      ALTER TABLE locations
        ADD CONSTRAINT fk_locations_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE locations
        ADD CONSTRAINT fk_locations_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);
      ALTER TABLE locations
        ADD CONSTRAINT fk_locations_parent
        FOREIGN KEY (parent_id) REFERENCES locations(id);

      -- maintenance_jobs
      ALTER TABLE maintenance_jobs
        ADD CONSTRAINT fk_maintenance_jobs_assigned_to
        FOREIGN KEY (assigned_to_id) REFERENCES users(id);
      ALTER TABLE maintenance_jobs
        ADD CONSTRAINT fk_maintenance_jobs_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE maintenance_jobs
        ADD CONSTRAINT fk_maintenance_jobs_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);
      ALTER TABLE maintenance_jobs
        ADD CONSTRAINT fk_maintenance_jobs_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- maintenance_logs
      ALTER TABLE maintenance_logs
        ADD CONSTRAINT fk_maintenance_logs_maintenance_schedule
        FOREIGN KEY (maintenance_schedule_id) REFERENCES maintenance_schedules(id);
      ALTER TABLE maintenance_logs
        ADD CONSTRAINT fk_maintenance_logs_performed_by
        FOREIGN KEY (performed_by_id) REFERENCES users(id);

      -- maintenance_schedules
      ALTER TABLE maintenance_schedules
        ADD CONSTRAINT fk_maintenance_schedules_assigned_to
        FOREIGN KEY (assigned_to_id) REFERENCES users(id);
      ALTER TABLE maintenance_schedules
        ADD CONSTRAINT fk_maintenance_schedules_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE maintenance_schedules
        ADD CONSTRAINT fk_maintenance_schedules_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- manufacturers
      ALTER TABLE manufacturers
        ADD CONSTRAINT fk_manufacturers_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE manufacturers
        ADD CONSTRAINT fk_manufacturers_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- notes
      ALTER TABLE notes
        ADD CONSTRAINT fk_notes_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- packing_lists
      ALTER TABLE packing_lists
        ADD CONSTRAINT fk_packing_lists_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE packing_lists
        ADD CONSTRAINT fk_packing_lists_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- payment_plans
      ALTER TABLE payment_plans
        ADD CONSTRAINT fk_payment_plans_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);

      -- payments
      ALTER TABLE payments
        ADD CONSTRAINT fk_payments_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE payments
        ADD CONSTRAINT fk_payments_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- permission_groups
      ALTER TABLE permission_groups
        ADD CONSTRAINT fk_permission_groups_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE permission_groups
        ADD CONSTRAINT fk_permission_groups_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- positions
      ALTER TABLE positions
        ADD CONSTRAINT fk_positions_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE positions
        ADD CONSTRAINT fk_positions_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- pricing_rules
      ALTER TABLE pricing_rules
        ADD CONSTRAINT fk_pricing_rules_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE pricing_rules
        ADD CONSTRAINT fk_pricing_rules_product
        FOREIGN KEY (product_id) REFERENCES products(id);
      ALTER TABLE pricing_rules
        ADD CONSTRAINT fk_pricing_rules_product_type
        FOREIGN KEY (product_type_id) REFERENCES product_types(id);

      -- pricing_structures
      ALTER TABLE pricing_structures
        ADD CONSTRAINT fk_pricing_structures_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- product_accessories
      ALTER TABLE product_accessories
        ADD CONSTRAINT fk_product_accessories_accessory
        FOREIGN KEY (accessory_id) REFERENCES products(id);
      ALTER TABLE product_accessories
        ADD CONSTRAINT fk_product_accessories_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE product_accessories
        ADD CONSTRAINT fk_product_accessories_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- product_asset_flags
      ALTER TABLE product_asset_flags
        ADD CONSTRAINT fk_product_asset_flags_asset_flag
        FOREIGN KEY (asset_flag_id) REFERENCES asset_flags(id);
      ALTER TABLE product_asset_flags
        ADD CONSTRAINT fk_product_asset_flags_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- product_bundle_items
      ALTER TABLE product_bundle_items
        ADD CONSTRAINT fk_product_bundle_items_bundle
        FOREIGN KEY (product_bundle_id) REFERENCES product_bundles(id);
      ALTER TABLE product_bundle_items
        ADD CONSTRAINT fk_product_bundle_items_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- product_bundles
      ALTER TABLE product_bundles
        ADD CONSTRAINT fk_product_bundles_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE product_bundles
        ADD CONSTRAINT fk_product_bundles_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- product_collection_items
      ALTER TABLE product_collection_items
        ADD CONSTRAINT fk_product_collection_items_added_by
        FOREIGN KEY (added_by_id) REFERENCES users(id);
      ALTER TABLE product_collection_items
        ADD CONSTRAINT fk_product_collection_items_collection
        FOREIGN KEY (product_collection_id) REFERENCES product_collections(id);
      ALTER TABLE product_collection_items
        ADD CONSTRAINT fk_product_collection_items_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- product_collections
      ALTER TABLE product_collections
        ADD CONSTRAINT fk_product_collections_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE product_collections
        ADD CONSTRAINT fk_product_collections_parent
        FOREIGN KEY (parent_collection_id) REFERENCES product_collections(id);

      -- product_instances
      ALTER TABLE product_instances
        ADD CONSTRAINT fk_product_instances_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE product_instances
        ADD CONSTRAINT fk_product_instances_current_location
        FOREIGN KEY (current_location_id) REFERENCES locations(id);
      ALTER TABLE product_instances
        ADD CONSTRAINT fk_product_instances_maintenance_override_by
        FOREIGN KEY (maintenance_override_by_id) REFERENCES users(id);
      ALTER TABLE product_instances
        ADD CONSTRAINT fk_product_instances_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- product_metrics
      ALTER TABLE product_metrics
        ADD CONSTRAINT fk_product_metrics_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- product_types
      ALTER TABLE product_types
        ADD CONSTRAINT fk_product_types_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE product_types
        ADD CONSTRAINT fk_product_types_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);
      ALTER TABLE product_types
        ADD CONSTRAINT fk_product_types_manufacturer
        FOREIGN KEY (manufacturer_id) REFERENCES manufacturers(id);

      -- product_variants
      ALTER TABLE product_variants
        ADD CONSTRAINT fk_product_variants_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE product_variants
        ADD CONSTRAINT fk_product_variants_product
        FOREIGN KEY (product_id) REFERENCES products(id);

      -- products
      ALTER TABLE products
        ADD CONSTRAINT fk_products_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE products
        ADD CONSTRAINT fk_products_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);
      ALTER TABLE products
        ADD CONSTRAINT fk_products_maintenance_override_by
        FOREIGN KEY (maintenance_override_by_id) REFERENCES users(id);
      ALTER TABLE products
        ADD CONSTRAINT fk_products_product_type
        FOREIGN KEY (product_type_id) REFERENCES product_types(id);
      ALTER TABLE products
        ADD CONSTRAINT fk_products_storage_location
        FOREIGN KEY (storage_location_id) REFERENCES locations(id);
      ALTER TABLE products
        ADD CONSTRAINT fk_products_tax_rate
        FOREIGN KEY (tax_rate_id) REFERENCES tax_rates(id);

      -- project_types
      ALTER TABLE project_types
        ADD CONSTRAINT fk_project_types_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE project_types
        ADD CONSTRAINT fk_project_types_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- quotes
      ALTER TABLE quotes
        ADD CONSTRAINT fk_quotes_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE quotes
        ADD CONSTRAINT fk_quotes_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- receipts
      ALTER TABLE receipts
        ADD CONSTRAINT fk_receipts_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE receipts
        ADD CONSTRAINT fk_receipts_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE receipts
        ADD CONSTRAINT fk_receipts_payment
        FOREIGN KEY (payment_id) REFERENCES payments(id);

      -- recurring_bookings
      ALTER TABLE recurring_bookings
        ADD CONSTRAINT fk_recurring_bookings_client
        FOREIGN KEY (client_id) REFERENCES clients(id);
      ALTER TABLE recurring_bookings
        ADD CONSTRAINT fk_recurring_bookings_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE recurring_bookings
        ADD CONSTRAINT fk_recurring_bookings_created_by
        FOREIGN KEY (created_by_id) REFERENCES users(id);

      -- sales_tasks
      ALTER TABLE sales_tasks
        ADD CONSTRAINT fk_sales_tasks_client
        FOREIGN KEY (client_id) REFERENCES clients(id);
      ALTER TABLE sales_tasks
        ADD CONSTRAINT fk_sales_tasks_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE sales_tasks
        ADD CONSTRAINT fk_sales_tasks_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);
      ALTER TABLE sales_tasks
        ADD CONSTRAINT fk_sales_tasks_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- scheduled_reports
      ALTER TABLE scheduled_reports
        ADD CONSTRAINT fk_scheduled_reports_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- service_agreements
      ALTER TABLE service_agreements
        ADD CONSTRAINT fk_service_agreements_client
        FOREIGN KEY (client_id) REFERENCES clients(id);
      ALTER TABLE service_agreements
        ADD CONSTRAINT fk_service_agreements_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- staff_applications
      ALTER TABLE staff_applications
        ADD CONSTRAINT fk_staff_applications_reviewer
        FOREIGN KEY (reviewer_id) REFERENCES users(id);
      ALTER TABLE staff_applications
        ADD CONSTRAINT fk_staff_applications_staff_role
        FOREIGN KEY (staff_role_id) REFERENCES staff_roles(id);
      ALTER TABLE staff_applications
        ADD CONSTRAINT fk_staff_applications_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- staff_assignments
      ALTER TABLE staff_assignments
        ADD CONSTRAINT fk_staff_assignments_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE staff_assignments
        ADD CONSTRAINT fk_staff_assignments_staff_role
        FOREIGN KEY (staff_role_id) REFERENCES staff_roles(id);
      ALTER TABLE staff_assignments
        ADD CONSTRAINT fk_staff_assignments_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- staff_roles
      ALTER TABLE staff_roles
        ADD CONSTRAINT fk_staff_roles_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id);
      ALTER TABLE staff_roles
        ADD CONSTRAINT fk_staff_roles_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE staff_roles
        ADD CONSTRAINT fk_staff_roles_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- tax_rates
      ALTER TABLE tax_rates
        ADD CONSTRAINT fk_tax_rates_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE tax_rates
        ADD CONSTRAINT fk_tax_rates_parent_tax_rate
        FOREIGN KEY (parent_tax_rate_id) REFERENCES tax_rates(id);

      -- user_certifications
      ALTER TABLE user_certifications
        ADD CONSTRAINT fk_user_certifications_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE user_certifications
        ADD CONSTRAINT fk_user_certifications_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- user_positions
      ALTER TABLE user_positions
        ADD CONSTRAINT fk_user_positions_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);
      ALTER TABLE user_positions
        ADD CONSTRAINT fk_user_positions_position
        FOREIGN KEY (position_id) REFERENCES positions(id);
      ALTER TABLE user_positions
        ADD CONSTRAINT fk_user_positions_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- user_preferences
      ALTER TABLE user_preferences
        ADD CONSTRAINT fk_user_preferences_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- users
      ALTER TABLE users
        ADD CONSTRAINT fk_users_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE users
        ADD CONSTRAINT fk_users_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);
      ALTER TABLE users
        ADD CONSTRAINT fk_users_permission_group
        FOREIGN KEY (permission_group_id) REFERENCES permission_groups(id);

      -- variant_options
      ALTER TABLE variant_options
        ADD CONSTRAINT fk_variant_options_company
        FOREIGN KEY (company_id) REFERENCES companies(id);

      -- variant_stock_histories
      ALTER TABLE variant_stock_histories
        ADD CONSTRAINT fk_variant_stock_histories_company
        FOREIGN KEY (company_id) REFERENCES companies(id);
      ALTER TABLE variant_stock_histories
        ADD CONSTRAINT fk_variant_stock_histories_location
        FOREIGN KEY (location_id) REFERENCES locations(id);
      ALTER TABLE variant_stock_histories
        ADD CONSTRAINT fk_variant_stock_histories_user
        FOREIGN KEY (user_id) REFERENCES users(id);

      -- waitlist_entries
      ALTER TABLE waitlist_entries
        ADD CONSTRAINT fk_waitlist_entries_instance
        FOREIGN KEY (instance_id) REFERENCES instances(id);

      -- email_sequences FK (already UUID FK referencing UUID PK – no change needed)
      ALTER TABLE email_sequences
        ADD CONSTRAINT fk_email_sequences_email_campaign
        FOREIGN KEY (email_campaign_id) REFERENCES email_campaigns(id);

      -- pricing_tiers FK (already UUID FK referencing UUID PK – no change needed)
      ALTER TABLE pricing_tiers
        ADD CONSTRAINT fk_pricing_tiers_pricing_structure
        FOREIGN KEY (pricing_structure_id) REFERENCES pricing_structures(id);

      -- variant_options.product_variant_id already UUID FK
      ALTER TABLE variant_options
        ADD CONSTRAINT fk_variant_options_product_variant
        FOREIGN KEY (product_variant_id) REFERENCES product_variants(id);

      -- variant_stock_histories.product_variant_id already UUID FK
      ALTER TABLE variant_stock_histories
        ADD CONSTRAINT fk_variant_stock_histories_product_variant
        FOREIGN KEY (product_variant_id) REFERENCES product_variants(id);
    SQL

    # =========================================================================
    # PHASE 8: Update DEFAULT clause on all new PK columns and sequences
    # =========================================================================
    # All bigint-PK tables now have a UUID id with DEFAULT gen_random_uuid().
    # Drop the old bigint sequences that are no longer needed.

    bigint_pk_tables.each do |tbl|
      # Sequences are named <table>_id_seq by convention
      execute "DROP SEQUENCE IF EXISTS #{tbl}_id_seq CASCADE;"
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration,
          "This migration converts all bigint PKs to UUIDs and cannot be reversed. " \
          "Restore from a pre-migration database backup."
  end
end
