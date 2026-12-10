require "rails_helper"

RSpec.describe "Jobseekers can create a job alert from a mailing campaign", recaptcha: true do
  let(:email_address) { Faker::Internet.email(domain: TEST_EMAIL_DOMAIN) }

  describe "FE Job Alerts" do
    before do
      visit fe_job_alerts_path(params:)
    end

    let(:params) { { email: email_address } }
    let(:new_subscription) { Subscription.last }

    it "passes a11y", :a11y do
      expect(page).to be_axe_clean
    end

    it "allows as subscription to be created" do
      choose I18n.t("helpers.label.jobseekers_subscription_form.frequency_options.daily")
      fill_in "jobseekers_subscription_form[location]", with: "SW24LP"
      click_button I18n.t("buttons.subscribe")
      expect(page).to have_current_path(subscriptions_path, ignore_query: true)
      expect(page).to have_content(I18n.t("subscriptions.confirm.header.create"))
      expect(new_subscription.search_criteria).to eq({ "ect_statuses" => %w[qts_not_needed],
                                                       "phases" => %w[sixth_form_or_college],
                                                       "location" => "SW24LP",
                                                       "radius" => "15" })
    end
  end
end
