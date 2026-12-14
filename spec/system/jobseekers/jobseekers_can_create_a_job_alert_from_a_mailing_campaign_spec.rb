require "rails_helper"

RSpec.describe "Jobseekers can create a job alert from a mailing campaign", recaptcha: true do
  let(:email_address) { Faker::Internet.email(domain: TEST_EMAIL_DOMAIN) }

  describe "FE Job Alerts" do
    before do
      visit fe_job_alerts_path(params:)
      choose I18n.t("helpers.label.jobseekers_subscription_form.frequency_options.daily")
      fill_in "jobseekers_subscription_form[location]", with: "SW24LP"
      click_button I18n.t("buttons.subscribe")
    end

    context "with just an email address" do
      let(:params) { { email: email_address } }
      let(:new_subscription) { Subscription.last }

      it "passes a11y", :a11y, :stub_google_maps do
        expect(page).to be_axe_clean
      end

      it "allows as subscription to be created" do
        expect(page).to have_current_path(subscriptions_path, ignore_query: true)
        expect(page).to have_content(I18n.t("subscriptions.confirm.header.create"))
        expect(new_subscription.search_criteria).to eq({ "ect_statuses" => %w[qts_not_needed],
                                                         "phases" => %w[sixth_form_or_college],
                                                         "location" => "SW24LP",
                                                         "radius" => "15" })
      end
    end

    context "with utm_params" do
      let(:params) { { email: email_address, utm_source: "source", utm_medium: "medium", utm_campaign: "campaign" } }

      it "sends the UTM params in the subscription event", :dfe_analytics do
        # rubocop:disable-next RSpec/ExpectActual
        expect(:job_alert_subscription_created)
           .to have_been_enqueued_as_tvs_analytics_events_with_data({ utm_source: "source",
                                                                      utm_medium: "medium",
                                                                      utm_campaign: "campaign" })
      end
    end
  end
end
