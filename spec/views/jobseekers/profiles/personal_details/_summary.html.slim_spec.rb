require "rails_helper"

RSpec.describe "jobseekers/profiles/personal_details/_summary" do
  let(:jobseeker) { build_stubbed(:jobseeker) }
  let(:personal_details) { build_stubbed(:personal_details, has_previous_names: has_previous_names, previous_names: previous_names) }
  let(:profile) { build_stubbed(:jobseeker_profile, jobseeker: jobseeker, personal_details: personal_details) }
  let(:previous_names) { nil }
  let(:rendered_page) { Capybara.string(rendered) }
  let(:previous_names_value) do
    rendered_page.find(".govuk-summary-list__row", text: I18n.t("jobseekers.profiles.personal_details.summary.previous_names"))
                 .find(".govuk-summary-list__value")
  end

  before do
    without_partial_double_verification do
      allow(view).to receive(:current_jobseeker).and_return(jobseeker)
    end
    render partial: "jobseekers/profiles/personal_details/summary", locals: { profile: profile }
  end

  context "when the question has not been answered" do
    let(:has_previous_names) { nil }

    it "shows a blank value" do
      expect(previous_names_value.text.strip).to be_empty
    end
  end

  context "when the jobseeker has not used a different last name" do
    let(:has_previous_names) { false }

    it "shows No" do
      expect(previous_names_value).to have_text("No")
    end
  end

  context "when the jobseeker has used a different last name" do
    let(:has_previous_names) { true }
    let(:previous_names) { "Baggins, Took" }

    it "shows the previous names" do
      expect(previous_names_value).to have_text("Baggins, Took")
    end
  end
end
