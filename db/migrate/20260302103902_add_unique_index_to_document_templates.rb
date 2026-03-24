class AddUniqueIndexToDocumentTemplates < ActiveRecord::Migration[8.1]
  def change
    add_index :document_templates, [:company_id, :template_type],
              unique: true,
              name: 'index_document_templates_on_company_and_type'
  end
end
