class AddGiasDataColumnsToSchool < ActiveRecord::Migration[8.1]
  def change
    add_column :organisations, :number_of_pupils, :integer
    add_column :organisations, :school_capacity, :integer
    add_column :organisations, :trust_school_flag_code, :integer
    add_column :organisations, :trusts_code, :integer
  end
end
