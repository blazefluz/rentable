class RemoveDefaultFromDocumentTemplates < ActiveRecord::Migration[8.1]
  def change
    remove_column :document_templates, :default, :boolean
  end
end
