require "rails_helper"

RSpec.describe Publishers::Vacancies::VacancyStepProcess do
  subject { described_class.new(current_step, vacancy: vacancy, organisation: current_organisation) }

  let(:current_organisation) { build(:local_authority) }
  let(:current_step) { :job_role }
  let(:vacancy) { build_stubbed(:draft_vacancy, job_roles: ["teacher"], organisations: [vacancy_organisation]) }
  let(:vacancy_organisation) { build(:school) }

  describe "#step_groups" do
    let(:all_possible_step_groups) { %i[job_details about_the_role important_dates application_process review] }
    let(:vacancy) { create(:draft_vacancy, job_roles: ["teacher"], organisations: [vacancy_organisation]) }

    it "has the expected step groups" do
      expect(subject.step_groups.keys).to eq(all_possible_step_groups)
    end
  end

  describe "#steps" do
    context "job_details steps" do
      it "has the required steps" do
        expect(subject.steps).to include(:job_role, :job_title, :contract_information, :pay_package)
      end

      context "when the organisation is a school" do
        let(:current_organisation) { build(:school) }

        it "has the expected steps" do
          expect(subject.steps).to_not include(:job_location)
        end
      end

      context "when the organisation is a school group" do
        let(:current_organisation) { build_stubbed(:school_group) }

        it "has the expected steps" do
          expect(subject.steps).to include(:job_location)
        end
      end

      context "when the vacancy allows phases to be set" do
        it "has the expected steps" do
          expect(subject.steps).to include(:education_phases)
        end
      end

      context "when the vacancy does not allow phases to be set" do
        before { allow(vacancy).to receive(:allow_phase_to_be_set?).and_return(false) }

        it "has the expected steps" do
          expect(subject.steps).not_to include(:education_phases)
        end
      end

      context "when the vacancy allows key stages" do
        before { allow(vacancy).to receive(:allow_key_stages?).and_return(true) }

        it "has the expected steps" do
          expect(subject.steps).to include(:key_stages)
        end
      end

      context "when the vacancy does not allow key stages" do
        before { allow(vacancy).to receive(:allow_key_stages?).and_return(false) }

        it "has the expected steps" do
          expect(subject.steps).not_to include(:key_stages)
        end
      end

      context "when the vacancy allows subjects" do
        before { allow(vacancy).to receive(:allow_subjects?).and_return(true) }

        it "has the expected steps" do
          expect(subject.steps).to include(:subjects)
        end
      end

      context "when the vacancy does not allow subjects" do
        it "has the expected steps" do
          expect(subject.steps).not_to include(:subjects)
        end
      end
    end

    context "school_visits step" do
      context "when the organisation is a school" do
        it { expect(subject.steps).to include(:school_visits) }
      end

      context "when the organisation is an FE college" do
        let(:vacancy_organisation) { build(:college) }

        it { expect(subject.steps).not_to include(:school_visits) }
      end
    end

    context "important_dates_steps" do
      it "has the required steps" do
        expect(subject.steps).to include(:important_dates, :start_date)
      end
    end

    context "application_process_steps" do
      it "has the required steps" do
        expect(subject.steps).to include(:school_visits, :include_additional_documents, :contact_details)
      end

      context "when the organisation is a school" do
        it "has the expected steps" do
          expect(subject.steps).to include(:applying_for_the_job)
        end
      end

      context "when the organisation is a trust" do
        let(:vacancy_organisation) { build_stubbed(:trust) }

        it "has the expected steps" do
          expect(subject.steps).to include(:applying_for_the_job)
        end
      end

      context "when the organisation is a college" do
        let(:vacancy_organisation) { build(:college) }
        let(:vacancy) { build_stubbed(:draft_vacancy, job_roles: ["teacher"], enable_job_applications: nil, organisations: [vacancy_organisation]) }

        it "includes how_to_receive_applications" do
          expect(subject.steps).to include(:how_to_receive_applications)
        end

        context "when receive_applications is website" do
          before { allow(vacancy).to receive(:receive_applications).and_return("website") }

          it "includes application_link" do
            expect(subject.steps).to include(:application_link)
          end

          it "places application_link before additional documents" do
            expect(subject.steps.index(:application_link)).to be < subject.steps.index(:include_additional_documents)
          end
        end

        context "when receive_applications is uploaded_form" do
          before { allow(vacancy).to receive(:receive_applications).and_return("uploaded_form") }

          it "includes application_form" do
            expect(subject.steps).to include(:application_form)
          end

          it "places application_form before additional documents" do
            expect(subject.steps.index(:application_form)).to be < subject.steps.index(:include_additional_documents)
          end
        end
      end

      context "when the organisation is a local authority" do
        before { allow(vacancy).to receive(:enable_job_applications).and_return(false) }

        let(:current_organisation) { build_stubbed(:local_authority) }

        it "has the expected steps" do
          expect(subject.steps).to include(:how_to_receive_applications)
        end
      end

      context "when the vacancy is published" do
        let(:vacancy) { build_stubbed(:vacancy, job_roles: ["teacher"]) }

        context "when the vacancy allows job applications" do
          before { allow(vacancy).to receive(:enable_job_applications).and_return(true) }

          it "has the expected steps" do
            expect(subject.steps).not_to include(:applying_for_the_job, :how_to_receive_applications)
          end
        end

        context "when the vacancy does not allow job applications" do
          before { allow(vacancy).to receive(:enable_job_applications).and_return(false) }

          it "has the expected steps" do
            expect(subject.steps).not_to include(:applying_for_the_job)
            expect(subject.steps).to include(:how_to_receive_applications)
          end
        end
      end

      context "when the vacancy allows job applications" do
        before { allow(vacancy).to receive(:enable_job_applications).and_return(true) }

        it "has the expected steps" do
          expect(subject.steps).not_to include(:how_to_receive_applications)
          expect(subject.steps).not_to include(:application_link, :application_form)
        end

        it "places additional documents after the application form type-specific steps" do
          expect(subject.steps).to include(:applying_for_the_job, :anonymise_applications, :include_additional_documents, :contact_details)
          expect(subject.steps.index(:include_additional_documents)).to be > subject.steps.index(:anonymise_applications)
        end
      end

      context "when the vacancy does not allow job applications" do
        before { allow(vacancy).to receive(:enable_job_applications).and_return(false) }

        it "has the expected steps" do
          expect(subject.steps).to include(:how_to_receive_applications)
        end

        context "when applications are received on a website" do
          before { allow(vacancy).to receive(:receive_applications).and_return("website") }

          it "has the expected steps" do
            expect(subject.steps).to include(:application_link)
          end

          it "places additional documents after the application link step" do
            expect(subject.steps).to include(:applying_for_the_job, :how_to_receive_applications, :application_link, :include_additional_documents, :contact_details)
            expect(subject.steps.index(:include_additional_documents)).to be > subject.steps.index(:application_link)
          end
        end
      end
    end

    context "about_the_role_steps" do
      it "has the required steps" do
        expect(subject.steps).to include(:about_the_role, :school_visits, :visa_sponsorship)
      end

      context "when include_additional_documents is true" do
        before { allow(vacancy).to receive(:include_additional_documents).and_return(true) }

        it "has the expected steps" do
          expect(subject.steps).to include(:documents)
        end
      end

      context "when include_additional_documents is false" do
        before { allow(vacancy).to receive(:include_additional_documents).and_return(false) }

        it "has the expected steps" do
          expect(subject.steps).not_to include(:documents)
        end
      end
    end
  end

  describe "#progress_percentage" do
    let(:question_steps) { subject.steps - %i[review] }

    context "when on the first step" do
      let(:current_step) { :job_location }

      it "shows a little progress" do
        expect(question_steps.first).to eq(:job_location)
        expect(subject.progress_percentage).to eq((100.0 / (question_steps.size + 1)).round)
      end
    end

    context "when on the last step before review" do
      let(:current_step) { :confirm_contact_details }

      it "is almost but not quite full" do
        expect(subject.progress_percentage).to eq((question_steps.size * 100.0 / (question_steps.size + 1)).round)
        expect(subject.progress_percentage).to be < 100
      end
    end

    context "when on a step this listing does not need" do
      let(:current_step) { :review }

      it "returns nil" do
        expect(subject.progress_percentage).to be_nil
      end
    end
  end
end
