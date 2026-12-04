require "rails_helper"

RSpec.describe "Publishers can choose campuses for a job" do
  let(:college) { create(:college, name: "Northgate College") }
  let(:publisher) { create(:publisher, organisations: [college]) }

  before { login_publisher(publisher: publisher, organisation: college) }

  after { logout }

  scenario "a college saves a campus on its profile and chooses it as the job location" do
    visit publishers_organisation_path(college)
    click_on I18n.t("publishers.organisations.campuses.add")

    fill_in I18n.t("publishers.organisations.campuses.form.name"), with: "Riverside campus"
    fill_in I18n.t("publishers.organisations.campuses.form.address_line1"), with: "10 Campus Road"
    fill_in I18n.t("publishers.organisations.campuses.form.town"), with: "Brighton"
    fill_in I18n.t("publishers.organisations.campuses.form.postcode"), with: "BN1 1AA"
    click_on I18n.t("buttons.save_changes")

    expect(page).to have_text(I18n.t("publishers.organisations.campuses.create.success", name: "Riverside campus"))
    expect(page).to have_text("10 Campus Road, Brighton, BN1 1AA")

    visit organisation_jobs_with_type_path
    click_on I18n.t("buttons.create_job")
    click_on I18n.t("buttons.create_job")

    expect(page).to have_css("h1", text: I18n.t("publishers.vacancies.build.college_job_location.heading"))
    uncheck I18n.t("publishers.vacancies.build.college_job_location.main_site", name: "Northgate College")
    check "Riverside campus"
    click_on I18n.t("buttons.continue")

    expect(publisher_job_title_page).to be_displayed
    vacancy = Vacancy.order(:created_at).last
    expect(vacancy.campuses.map(&:name)).to eq(["Riverside campus"])
    expect(vacancy.main_site_organisation_ids).to be_empty
  end
end
