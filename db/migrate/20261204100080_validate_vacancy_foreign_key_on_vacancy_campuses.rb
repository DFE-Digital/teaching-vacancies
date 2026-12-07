class ValidateVacancyForeignKeyOnVacancyCampuses < ActiveRecord::Migration[8.1]
  def change
    validate_foreign_key :vacancy_campuses, :vacancies
  end
end
