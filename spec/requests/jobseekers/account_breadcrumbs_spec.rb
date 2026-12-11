require "rails_helper"

RSpec.describe "Your account breadcrumbs" do
  let(:jobseeker) { create(:jobseeker) }

  before { sign_in(jobseeker, scope: :jobseeker) }

  after { sign_out(jobseeker) }

  {
    jobseekers_job_applications_path: "jobseekers.accounts.show.applications.link",
    jobseekers_saved_jobs_path: "jobseekers.accounts.show.saved_jobs.link",
    jobseekers_subscriptions_path: "jobseekers.accounts.show.job_alerts.link",
    jobseekers_notifications_path: "notifications.index.heading",
    jobseekers_profile_path: "jobseekers.accounts.show.profile.link",
    help_jobseekers_account_path: "jobseekers.accounts.show.help.link",
  }.each do |path_helper, current_page_key|
    it "shows Your account and the current page from #{path_helper}" do
      get public_send(path_helper)

      breadcrumbs = Capybara.string(response.body).find("nav.govuk-breadcrumbs")
      expect(breadcrumbs).to have_css("a.govuk-breadcrumbs__link[href='#{jobseekers_account_path}']",
                                      text: I18n.t("breadcrumbs.your_account"))
      expect(breadcrumbs).to have_css("li.govuk-breadcrumbs__list-item[aria-current='page']",
                                      text: I18n.t(current_page_key))
    end
  end
end
