class CreateVacancyCampuses < ActiveRecord::Migration[8.1]
  def change
    create_table :vacancy_campuses, id: :uuid do |t|
      t.uuid :vacancy_id, null: false
      t.references :campus, type: :uuid, null: false, foreign_key: true, index: true
      t.timestamps
    end
    add_index :vacancy_campuses, %i[vacancy_id campus_id], unique: true
  end
end
