require "rails_helper"

RSpec.describe VacancyFormPageHeadingComponent, type: :component do
  let(:organisation) { create(:school, name: "Teaching Vacancies Academy") }
  let(:back_path) { "/" }
  let(:current_step) { :job_location }
  let(:fieldset) { false }
  let(:progress_percentage) { 25 }

  let(:vacancy_step_process) do
    instance_double(Publishers::Vacancies::VacancyStepProcess, current_step: current_step,
                                                               vacancy: vacancy,
                                                               organisation: organisation,
                                                               progress_percentage: progress_percentage)
  end

  subject { described_class.new(vacancy, vacancy_step_process, back_path: back_path, fieldset: fieldset) }

  before do
    allow(subject).to receive(:current_organisation).and_return(organisation)

    render_inline(subject)
  end

  context "when vacancy is not published" do
    let(:vacancy) { build_stubbed(:draft_vacancy, organisations: [organisation], job_title: "Test job title", completed_steps: %w[job_location job_role review]) }

    it "shows the create caption without a section number" do
      expect(page).to have_css(".govuk-caption-l", exact_text: I18n.t("jobs.create_job_caption"))
    end

    it "shows a progress bar hidden from assistive technology" do
      expect(page).to have_css(".vacancy-progress-bar[aria-hidden='true'] .vacancy-progress-bar__fill[style='width: 25%']")
    end

    context "when rendered as a fieldset legend" do
      let(:fieldset) { true }

      it "shows the progress bar" do
        expect(page).to have_css(".vacancy-progress-bar__fill[style='width: 25%']")
      end
    end

    context "when the current step is not part of the listing" do
      let(:progress_percentage) { nil }

      it "does not show a progress bar" do
        expect(page).to have_no_css(".vacancy-progress-bar")
      end
    end
  end

  context "when vacancy is published" do
    let(:vacancy) { create(:vacancy, organisations: [organisation], job_title: "Test job title", completed_steps: %w[job_location job_role review]) }

    it "shows the edit caption without a section number" do
      expect(page).to have_css(".govuk-caption-l", exact_text: I18n.t("jobs.edit_job_caption"))
    end

    it "does not show a progress bar" do
      expect(page).to have_no_css(".vacancy-progress-bar")
    end

    context "when rendered as a fieldset legend" do
      let(:fieldset) { true }

      it "does not show a progress bar" do
        expect(page).to have_no_css(".vacancy-progress-bar")
      end
    end

    it "shows the step heading" do
      expect(page).to have_content(I18n.t("publishers.vacancies.steps.#{vacancy_step_process.current_step}"))
    end
  end
end
