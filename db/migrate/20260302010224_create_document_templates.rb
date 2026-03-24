class CreateDocumentTemplates < ActiveRecord::Migration[8.1]
  def change
    create_table :document_templates do |t|
      t.references :company, null: false, foreign_key: true
      t.integer :template_type, null: false
      t.string :name, null: false
      t.text :description
      t.text :content, null: false
      t.text :custom_css
      t.jsonb :variables, default: {}
      t.boolean :active, default: true
      t.boolean :default, default: false
      t.boolean :deleted, default: false

      t.timestamps
    end

    add_index :document_templates, :template_type
    add_index :document_templates, [:company_id, :template_type, :default]
    add_index :document_templates, :active
  end
end
