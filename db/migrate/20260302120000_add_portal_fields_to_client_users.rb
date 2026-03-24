class AddPortalFieldsToClientUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :client_users, :invite_token, :string unless column_exists?(:client_users, :invite_token)
    add_column :client_users, :invited_at, :datetime unless column_exists?(:client_users, :invited_at)
    add_column :client_users, :portal_permissions, :jsonb, default: {} unless column_exists?(:client_users, :portal_permissions)
    add_index :client_users, :invite_token, unique: true unless index_exists?(:client_users, :invite_token)
  end
end
