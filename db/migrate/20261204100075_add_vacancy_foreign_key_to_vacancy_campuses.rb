class AddVacancyForeignKeyToVacancyCampuses < ActiveRecord::Migration[8.1]
  def change
    add_foreign_key :vacancy_campuses, :vacancies, validate: false
  end
end
