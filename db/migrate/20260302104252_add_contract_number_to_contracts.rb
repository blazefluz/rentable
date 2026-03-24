class AddContractNumberToContracts < ActiveRecord::Migration[8.1]
  def change
    add_column :contracts, :contract_number, :string
    add_index :contracts, :contract_number, unique: true
  end
end
