require "rails_helper"

RSpec.describe "Your account breadcrumbs" do
  let(:jobseeker) { create(:jobseeker) }

  before { sign_in(jobseeker, scope: :jobseeker) }

  after { sign_out(jobseeker) }

  {
    jobseekers_job_applications_path: :applications,
    jobseekers_saved_jobs_path: :saved_jobs,
    jobseekers_subscriptions_path: :job_alerts,
    jobseekers_notifications_path: :notifications,
    jobseekers_profile_path: :profile,
    help_jobseekers_account_path: :help,
  }.each do |path_helper, section|
    it "shows Your account and the current page from #{path_helper}" do
      get public_send(path_helper)

      breadcrumbs = Capybara.string(response.body).find("nav.govuk-breadcrumbs")
      expect(breadcrumbs).to have_css("a.govuk-breadcrumbs__link[href='#{jobseekers_account_path}']",
                                      text: I18n.t("breadcrumbs.your_account"))
      expect(breadcrumbs).to have_css("li.govuk-breadcrumbs__list-item[aria-current='page']",
                                      text: I18n.t("jobseekers.accounts.show.#{section}.link"))
    end
  end
end
