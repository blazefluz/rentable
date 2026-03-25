# frozen_string_literal: true

# Migration: Fix product inventory constraints for market readiness
#
# Changes:
#   1. Barcode uniqueness — global unique index → per-tenant unique index
#      Two different companies can legitimately use the same barcode (e.g. "CAM-001").
#      The old global index would reject valid creates across tenants.
#
#   2. Asset tag uniqueness — same fix as barcode.
#
#   3. Add missing company_id index on products.
#      Every tenant-scoped query filters by company_id; without an index this is
#      a full table scan as the product catalogue grows.
#
class FixProductInventoryConstraints < ActiveRecord::Migration[8.1]
  def up
    # -------------------------------------------------------------------------
    # 1 & 2: Replace global barcode / asset_tag unique indexes with per-tenant
    # -------------------------------------------------------------------------
    remove_index :products, name: "index_products_on_barcode",    if_exists: true
    remove_index :products, name: "index_products_on_asset_tag",  if_exists: true

    add_index :products, %i[company_id barcode],
              unique: true,
              where:  "barcode IS NOT NULL AND deleted = false",
              name:   "index_products_on_company_id_barcode"

    add_index :products, %i[company_id asset_tag],
              unique: true,
              where:  "asset_tag IS NOT NULL AND deleted = false",
              name:   "index_products_on_company_id_asset_tag"

    # -------------------------------------------------------------------------
    # 3: Add missing company_id index
    # -------------------------------------------------------------------------
    add_index :products, :company_id,
              name:         "index_products_on_company_id",
              if_not_exists: true
  end

  def down
    remove_index :products, name: "index_products_on_company_id_barcode",  if_exists: true
    remove_index :products, name: "index_products_on_company_id_asset_tag", if_exists: true
    remove_index :products, name: "index_products_on_company_id",           if_exists: true

    # Restore original global unique indexes
    add_index :products, :barcode,   unique: true, where: "(barcode IS NOT NULL)",
              name: "index_products_on_barcode"
    add_index :products, :asset_tag, unique: true, where: "(asset_tag IS NOT NULL)",
              name: "index_products_on_asset_tag"
  end
end
