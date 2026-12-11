require "rails_helper"

RSpec.describe "Publisher Your account breadcrumbs" do
  let(:publisher) { create(:publisher, accepted_terms_at: 1.day.ago) }
  let(:organisation) { create(:school) }

  # rubocop:disable-next RSpec/AnyInstance
  before do
    allow_any_instance_of(Publishers::BaseController).to receive(:current_organisation).and_return(organisation)
    allow_any_instance_of(Publishers::NotificationsController).to receive(:current_organisation).and_return(organisation)
    create(:publisher_preference, publisher: publisher, organisation: organisation)
    sign_in(publisher, scope: :publisher)
  end

  after { sign_out(publisher) }

  def breadcrumbs
    Capybara.string(response.body).find("nav.govuk-breadcrumbs")
  end

  {
    organisation_jobs_with_type_path: "publishers.your_accounts.show.manage_jobs.link",
    publishers_candidate_messages_path: "publishers.your_accounts.show.messages.link",
    publishers_current_year_statistics_path: "publishers.your_accounts.show.statistics.link",
    equal_opportunities_publishers_current_year_statistics_path: "publishers.your_accounts.show.statistics.link",
    publishers_notifications_path: "notifications.index.heading",
  }.each do |path_helper, current_page_key|
    it "shows Your account and the current page from #{path_helper}" do
      get public_send(path_helper)

      expect(breadcrumbs).to have_css("a.govuk-breadcrumbs__link[href='#{publishers_account_path}']",
                                      text: I18n.t("breadcrumbs.your_account"))
      expect(breadcrumbs).to have_css("li.govuk-breadcrumbs__list-item[aria-current='page']",
                                      text: I18n.t(current_page_key))
    end
  end

  it "links back to Manage jobs from saved job templates" do
    get organisation_vacancy_templates_path

    expect(breadcrumbs).to have_css("a.govuk-breadcrumbs__link[href='#{organisation_jobs_with_type_path}']",
                                    text: I18n.t("publishers.your_accounts.show.manage_jobs.link"))
    expect(breadcrumbs).to have_css("li.govuk-breadcrumbs__list-item[aria-current='page']",
                                    text: I18n.t("jobs.dashboard.saved_job_templates.tab_heading"))
  end

  it "shows Your account and the current page from the organisation profile" do
    get publishers_organisation_path(organisation)

    expect(breadcrumbs).to have_css("a.govuk-breadcrumbs__link[href='#{publishers_account_path}']",
                                    text: I18n.t("breadcrumbs.your_account"))
    expect(breadcrumbs).to have_css("li.govuk-breadcrumbs__list-item[aria-current='page']",
                                    text: I18n.t("publishers.your_accounts.show.profile.link"))
  end

  context "when viewing a school profile from a trust" do
    let(:school) { create(:school) }
    let(:organisation) { create(:trust, schools: [school]) }

    it "links back to the trust profile" do
      get publishers_organisation_path(school)

      expect(breadcrumbs).to have_css("a.govuk-breadcrumbs__link[href='#{publishers_account_path}']",
                                      text: I18n.t("breadcrumbs.your_account"))
      expect(breadcrumbs).to have_css("a.govuk-breadcrumbs__link[href='#{publishers_organisation_path(organisation)}']",
                                      text: I18n.t("publishers.your_accounts.show.profile.link"))
      expect(breadcrumbs).to have_css("li.govuk-breadcrumbs__list-item[aria-current='page']",
                                      text: I18n.t("nav.school_profile"))
    end
  end
end
