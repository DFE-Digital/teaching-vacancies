class VacancyCampus < ApplicationRecord
  belongs_to :vacancy
  belongs_to :campus

  validates :campus_id, uniqueness: { scope: :vacancy_id }
end
