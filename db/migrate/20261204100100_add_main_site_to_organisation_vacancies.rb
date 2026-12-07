class AddMainSiteToOrganisationVacancies < ActiveRecord::Migration[8.1]
  def change
    add_column :organisation_vacancies, :main_site, :boolean, default: true, null: false
  end
end
