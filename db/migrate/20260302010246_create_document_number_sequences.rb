class CreateDocumentNumberSequences < ActiveRecord::Migration[8.1]
  def change
    create_table :document_number_sequences do |t|
      t.references :company, null: false, foreign_key: true
      t.integer :sequence_type, null: false
      t.string :prefix, default: ''
      t.integer :current_number, default: 1, null: false
      t.boolean :year_reset, default: false
      t.string :format_pattern, default: '{prefix}{number}'

      t.timestamps
    end

    add_index :document_number_sequences, [:company_id, :sequence_type], unique: true, name: 'index_doc_num_seq_on_company_and_type'
  end
end
