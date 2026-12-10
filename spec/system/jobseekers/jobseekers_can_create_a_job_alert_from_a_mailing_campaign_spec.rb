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

    xscenario "the landing form has default values when not set from the URL parameters" do
      expect(page).to have_css("h1", text: "Welcome to Teaching Vacancies!", exact_text: true)
      expect(page).to have_css("p", text: "Get teaching jobs sent straight to your inbox.")
      expect(page).to have_field("City, county, or postcode (in England)", with: "SW24LP")
                  .and have_field("Email address", with: email_address)
                  .and have_field("Search radius", with: "15")
                  .and have_checked_field("Teacher")
                  .and have_checked_field("Suitable for early career teachers")
                  .and have_checked_field("Full time")
    end

    xcontext "with multiple parameters" do
      let(:params) do
        {
          email_name: "Ali",
          email_contact: email_address,
          email_postcode: "SW24LP",
          email_subject: "mathematics",
          email_phase: "primary",
          email_radius: "10",
          email_jobrole: "assistant_headteacher",
          email_working_pattern: "part_time",
        }
      end

      scenario "the subscription form values are set from the URL parameters" do
        expect(page).to have_css("h1", text: "Hey Ali, welcome to Teaching Vacancies!", exact_text: true)
        expect(page).to have_css("p", text: "Get mathematics teacher jobs sent straight to your inbox.")
        expect(page).to have_field("City, county, or postcode (in England)", with: "SW24LP")
                    .and have_field("Email address", with: email_address)
                    .and have_field("Search radius", with: "10")
                    .and have_checked_field("Assistant headteacher")
                    .and have_checked_field("Mathematics")
                    .and have_checked_field("Suitable for early career teachers")
                    .and have_checked_field("Primary school")
                    .and have_checked_field("Part time")

        expect(page).not_to have_checked_field("Teacher")
        expect(page).not_to have_checked_field("Full time")

        click_button I18n.t("buttons.subscribe_campaign")
        expect(page).to have_content("There is a problem")
                    .and have_content("Select when you want to receive job alert emails")

        choose I18n.t("helpers.label.jobseekers_subscription_form.frequency_options.daily")
        click_button I18n.t("buttons.subscribe_campaign")
        expect(page).to have_current_path(subscriptions_path, ignore_query: true)
        expect(page).to have_content(I18n.t("subscriptions.confirm.header.create"))
      end
    end
  end
end
