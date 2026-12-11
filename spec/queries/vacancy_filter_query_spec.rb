require "rails_helper"

RSpec.describe VacancyFilterQuery do
  subject { Vacancy.kept.search_by_filter(filters) }

  before do
    create(:vacancy, :trashed, :secondary, working_patterns: %w[part_time full_time], subjects: %w[English Spanish], ect_status: "ect_suitable")
  end

  let(:ect_suitable_job) { Vacancy.find_by!(job_title: "ECT Suitable") }
  let(:vacancy3) { Vacancy.find_by!(job_title: "Vacancy 3") }
  let(:vacancy4) { Vacancy.find_by!(job_title: "Vacancy 4FR") }
  let(:vacancy5) { Vacancy.find_by!(job_title: "Vacancy 5") }
  let(:vacancy6) { Vacancy.find_by!(job_title: "Vacancy 6FR") }
  let(:vacancy7) { Vacancy.find_by!(job_title: "Vacancy 7FR") }
  let(:vacancy8) { Vacancy.find_by!(job_title: "Vacancy 8FR") }
  let(:vacancy9) { Vacancy.find_by!(job_title: "Vacancy 9FR") }
  let(:teaching_assistant_vacancy) { Vacancy.find_by!(job_title: "Vacancy 10FR") }
  let(:hlta_vacancy) { Vacancy.find_by!(job_title: "Vacancy 11FR") }
  let(:education_support_vacancy) { Vacancy.find_by!(job_title: "Vacancy 12FR") }
  let(:sendco_vacancy) { Vacancy.find_by!(job_title: "Vacancy 13FR") }
  let(:administration_hr_data_and_finance_vacancy) { Vacancy.find_by!(job_title: "Vacancy 15FR") }
  let(:it_support_vacancy) { Vacancy.find_by!(job_title: "Vacancy 16FR") }
  let(:pastoral_health_and_welfare_vacancy) { Vacancy.find_by!(job_title: "Vacancy 17FR") }
  let(:other_leadership_vacancy) { Vacancy.find_by!(job_title: "Vacancy 18FR") }
  let(:other_support_vacancy) { Vacancy.find_by!(job_title: "Vacancy 19FR") }
  let(:catering_cleaning_and_site_management_vacancy) { Vacancy.find_by!(job_title: "Vacancy 191FR") }
  let(:special_vacancy1) { Vacancy.find_by!(job_title: "Vacancy 7S") }
  let(:special_vacancy2) { Vacancy.find_by!(job_title: "Vacancy 8S") }
  let(:special_vacancy3) { Vacancy.find_by!(job_title: "Vacancy 9S") }
  let(:special_vacancy4) { Vacancy.find_by!(job_title: "Vacancy 10S") }
  let(:special_vacancy5) { Vacancy.find_by!(job_title: "Vacancy 11S") }
  let(:special_vacancy6) { Vacancy.find_by!(job_title: "Vacancy 12S") }
  let(:faith_vacancy) { Vacancy.find_by!(job_title: "Vacancy 13F") }
  let(:non_faith_vacancy1) {  Vacancy.find_by!(job_title: "Vacancy 14") }
  let(:non_faith_vacancy2) {  Vacancy.find_by!(job_title: "Vacancy 15-NFV2") }
  let(:non_faith_vacancy3) {  Vacancy.find_by!(job_title: "Vacancy 14-NFV3") }
  let(:college_non_qts_vacancy) { Vacancy.find_by!(job_title: "College non QTS") }

  # rubocop:disable RSpec/BeforeAfterAll
  before(:all) do
    Vacancy.transaction do
      academy = create(:academy, name: "Academy2")
      # Subjects are ignored when phases are primary-only
      create(:vacancy, :secondary, job_title: "ECT Suitable", subjects: %w[English Spanish], working_patterns: %w[part_time full_time], ect_status: "ect_suitable", organisations: [academy], enable_job_applications: true, visa_sponsorship_available: true)

      local_authority_school = create(:school, name: "local authority", school_type: "Local authority maintained schools")
      create(:vacancy, job_title: "Vacancy 3", phases: %w[primary], job_roles: ["sendco"], organisations: [local_authority_school], enable_job_applications: true)

      non_faith_school1 = create(:school, name: "nonfaith1", religious_character: "None")
      non_faith_school2 = create(:school, name: "nonfaith2", religious_character: "Does not apply")
      non_faith_school3 = create(:school, name: "nonfaith3", religious_character: "None")

      create(:vacancy, :apply_via_website, job_title: "Vacancy 14", phases: %w[primary], organisations: [non_faith_school1])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 15-NFV2", phases: %w[primary], organisations: [non_faith_school2])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 14-NFV3", phases: %w[primary], organisations: [non_faith_school3], visa_sponsorship_available: true)

      special_school1 = create(:school, name: "Community special school", school_type: "Special schools", detailed_school_type: "Community special school")
      special_school2 = create(:school, name: "Foundation special school", school_type: "Special schools", detailed_school_type: "Foundation special school")
      special_school3 = create(:school, name: "Non-maintained special school", school_type: "Special schools", detailed_school_type: "Non-maintained special school")
      special_school4 = create(:school, name: "Academy special converter", school_type: "Special schools", detailed_school_type: "Academy special converter")
      special_school5 = create(:school, name: "Academy special sponsor led", school_type: "Special schools", detailed_school_type: "Academy special sponsor led")
      special_school6 = create(:school, name: "Non-maintained special school", school_type: "Special schools", detailed_school_type: "Free schools special")

      create(:vacancy, :apply_via_website, job_title: "Vacancy 7S", phases: %w[primary], organisations: [special_school1])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 8S", phases: %w[primary], organisations: [special_school2])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 9S", phases: %w[primary], organisations: [special_school3])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 10S", phases: %w[primary], organisations: [special_school4])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 11S", phases: %w[primary], organisations: [special_school5])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 12S", phases: %w[primary], organisations: [special_school6])

      academies = create(:academy, name: "Academy1")
      create(:vacancy, :apply_via_website, job_title: "Vacancy 5", phases: %w[primary], job_roles: ["head_of_year_or_phase"], organisations: [academies])

      faith_school = create(:school, name: "Religious", religious_character: "Christian")
      faith_school2 = create(:school, name: "Religious2", religious_character: "Christian")
      create(:vacancy, :apply_via_website, job_title: "Vacancy 13F", phases: %w[primary], publisher_organisation: faith_school, organisations: [faith_school, faith_school2])

      free_school = create(:school, :free_school, name: "Freeschool1")
      free_schools = create(:school, :free_school, name: "Freeschool2")

      create(:vacancy, :apply_via_website, job_title: "Vacancy 4FR", phases: %w[primary])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 6FR", phases: %w[primary], job_roles: ["head_of_department_or_curriculum"], publisher_organisation: free_school, organisations: [free_school, free_schools])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 7FR", phases: %w[primary], job_roles: ["headteacher"], publisher_organisation: free_school, organisations: [free_school, free_schools])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 8FR", phases: %w[primary], job_roles: ["assistant_headteacher"], publisher_organisation: free_school, organisations: [free_school, free_schools])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 9FR", phases: %w[primary], job_roles: ["deputy_headteacher"], publisher_organisation: free_school, organisations: [free_school, free_schools])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 10FR", phases: %w[primary], job_roles: ["teaching_assistant"], publisher_organisation: free_school, organisations: [free_school, free_schools])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 11FR", phases: %w[primary], job_roles: ["higher_level_teaching_assistant"], publisher_organisation: free_school, organisations: [free_school, free_schools])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 12FR", phases: %w[primary], job_roles: ["education_support"], publisher_organisation: free_school, organisations: [free_school, free_schools])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 13FR", phases: %w[primary], job_roles: ["sendco"], publisher_organisation: free_school, organisations: [free_school, free_schools])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 15FR", phases: %w[primary], job_roles: ["administration_hr_data_and_finance"], publisher_organisation: free_school, organisations: [free_school, free_schools])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 16FR", phases: %w[primary], job_roles: ["it_support"], publisher_organisation: free_school, organisations: [free_school, free_schools])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 17FR", phases: %w[primary], job_roles: ["pastoral_health_and_welfare"], publisher_organisation: free_school, organisations: [free_school, free_schools])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 18FR", phases: %w[primary], job_roles: ["other_leadership"], publisher_organisation: free_school, organisations: [free_school, free_schools])
      create(:vacancy, :apply_via_website, job_title: "Vacancy 19FR", phases: %w[primary], job_roles: ["other_support"], publisher_organisation: free_school, organisations: [free_school, free_schools], expires_at: 2.days.from_now)
      create(:vacancy, :apply_via_website, job_title: "Vacancy 191FR", phases: %w[primary], job_roles: ["catering_cleaning_and_site_management"], publisher_organisation: free_school, organisations: [free_school, free_schools], expires_at: 1.day.from_now)

      college = create(:college)
      create(:school)
      create(:vacancy, :apply_via_website, organisations: [college], job_title: "College non QTS", fe_role_qts_required: false)
      create(:vacancy, :apply_via_website, organisations: [college], job_title: "College QTS", fe_role_qts_required: true)
    end
  end

  after(:all) do
    Vacancy.destroy_all
    Organisation.destroy_all
    Publisher.destroy_all
  end
  # rubocop:enable RSpec/BeforeAfterAll

  describe "#call" do
    context "with english spanish" do
      let(:filters) do
        {
          subjects: %w[English Spanish],
          working_patterns: %w[full_time],
          phases: %w[secondary],
          teaching_job_roles: %w[teacher],
          ect_statuses: %w[ect_suitable],
          from_date: 5.days.ago,
          to_date: Date.today,
        }
      end

      it "queries based on the given filters" do
        expect(subject.map(&:job_title)).to contain_exactly(ect_suitable_job.job_title)
      end
    end

    context "when filtering by a further education subject" do
      let(:filters) { { subjects: ["Animal care"] } }
      let!(:animal_care_vacancy) { create(:vacancy, :secondary, job_title: "Animal care teacher", subjects: ["Animal care"]) }
      let!(:functional_skills_vacancy) { create(:vacancy, :secondary, job_title: "Functional skills teacher", subjects: ["Functional skills"]) }

      it "returns vacancies with that further education subject" do
        expect(subject).to contain_exactly(animal_care_vacancy)
        expect(subject).not_to include(functional_skills_vacancy)
      end
    end

    context "when visa_sponsorship_available is selected" do
      let(:filters) { { visa_sponsorship_availability: ["true"] } }

      it "will return vacancies that offer visa sponsorships" do
        expect(subject.map(&:job_title)).to match_array([ect_suitable_job, non_faith_vacancy3].map(&:job_title))
      end
    end

    describe "ect_statuses filter" do
      context "when qts_not_needed" do
        let(:filters) { { ect_statuses: ["qts_not_needed"] } }

        it "will return college vacancies that don't require QTS" do
          expect(subject.map(&:job_title)).to contain_exactly(college_non_qts_vacancy.job_title)
        end
      end

      context "when ect_suitable" do
        let(:filters) { { ect_statuses: ["ect_suitable"] } }

        it "will return ect suitable roles" do
          expect(subject.map(&:job_title)).to contain_exactly(ect_suitable_job.job_title)
        end
      end

      context "when both filters are included" do
        let(:filters) { { ect_statuses: ["ect_suitable", "qts_not_needed"] } }

        it "will returns both vacancies" do
          expect(subject.map(&:job_title)).to match_array([college_non_qts_vacancy, ect_suitable_job].map(&:job_title))
        end
      end

      context "when only ect_suitable is selected" do
        let(:filters) { { ect_statuses: ["ect_suitable"] } }

        # Regression test: the returned scope must not carry a `.distinct`, otherwise combining it
        # with an ORDER BY expression not present in the select list (e.g. ST_Distance ordering
        # used for similar jobs / distance search) raises PG::InvalidColumnReference.
        it "does not mark the scope as distinct" do
          expect(subject.distinct_value).to be_falsey
        end
      end
    end

    context "when organisation_types filter is selected" do
      context "when organisation_types == ['academy']" do
        let(:filters) { { organisation_types: ["academy"] } }

        it "will return vacancies associated with academies and free schools" do
          expect(subject)
            .to contain_exactly(ect_suitable_job, vacancy5, vacancy6, vacancy7, vacancy8, vacancy9, teaching_assistant_vacancy,
                                hlta_vacancy, education_support_vacancy, sendco_vacancy,
                                administration_hr_data_and_finance_vacancy, it_support_vacancy, pastoral_health_and_welfare_vacancy,
                                other_leadership_vacancy, other_support_vacancy, catering_cleaning_and_site_management_vacancy)
        end
      end

      context "when organisation_types == ['local_authority']" do
        let(:filters) { { organisation_types: ["local_authority"] } }

        it "will return vacancies associated with local authority maintained schools" do
          expect(subject).to contain_exactly(vacancy3)
        end
      end

      context "when organisation_types == ['fe_colleges']" do
        let(:filters) { { organisation_types: ["fe_colleges"] } }

        it "will return vacancies associated with colleges" do
          expect(subject.map(&:job_title)).to contain_exactly("College QTS", "College non QTS")
        end
      end

      context "when organisation_types uses the legacy display text values" do
        let(:filters) { { organisation_types: ["Local authority maintained schools", "FE Colleges"] } }

        it "maps them to the current keys" do
          expect(subject.map(&:job_title)).to contain_exactly(vacancy3.job_title, "College QTS", "College non QTS")
        end
      end

      context "when organisation_types is empty" do
        let(:filters) { {} }

        it "will return vacancies associated with all schools" do
          expect(subject.map(&:job_title)).to match_array([
            ect_suitable_job,
            vacancy3,
            vacancy4,
            vacancy5,
            vacancy6,
            vacancy7,
            vacancy8,
            vacancy9,
            special_vacancy1,
            special_vacancy2,
            special_vacancy3,
            special_vacancy4,
            special_vacancy5,
            special_vacancy6,
            faith_vacancy,
            non_faith_vacancy1,
            non_faith_vacancy2,
            non_faith_vacancy3,
            teaching_assistant_vacancy,
            hlta_vacancy,
            education_support_vacancy,
            sendco_vacancy,
            administration_hr_data_and_finance_vacancy,
            it_support_vacancy,
            pastoral_health_and_welfare_vacancy,
            other_leadership_vacancy,
            other_support_vacancy,
            catering_cleaning_and_site_management_vacancy,
          ].map(&:job_title) + ["College QTS", "College non QTS"])
        end
      end

      context "when organisation_types includes both 'academy' and 'local_authority'" do
        let(:filters) { { organisation_types: ["academy", "local_authority"] } }

        it "will return vacancies associated with local authority maintained schools, academies and free schools" do
          expect(subject)
            .to contain_exactly(
              ect_suitable_job, vacancy3, vacancy5, vacancy6, vacancy7, vacancy8, vacancy9, teaching_assistant_vacancy,
              hlta_vacancy, education_support_vacancy, sendco_vacancy,
              administration_hr_data_and_finance_vacancy, it_support_vacancy, pastoral_health_and_welfare_vacancy,
              other_leadership_vacancy, other_support_vacancy, catering_cleaning_and_site_management_vacancy
            )
        end
      end
    end

    context "when a quick apply filter is selected" do
      let(:filters) { { quick_apply: ["quick_apply"] } }

      it "will return vacancies with TV quick apply status only" do
        expect(subject.map(&:job_title)).to match_array([ect_suitable_job, vacancy3].map(&:job_title))
      end
    end

    context "when school_types filter is selected" do
      context "when school_types == ['faith_school']" do
        let(:filters) { { school_types: ["faith_school"] } }

        it "will return vacancies associated with faith schools" do
          expect(subject.map(&:job_title)).to eq([faith_vacancy.job_title])
        end
      end

      context "when school_types = ['special_school']" do
        let(:filters) { { school_types: ["special_school"] } }

        it "will return vacancies associated with special schools" do
          expect(subject.map(&:job_title)).to match_array([special_vacancy1, special_vacancy2, special_vacancy3, special_vacancy4, special_vacancy5, special_vacancy6].map(&:job_title))
        end
      end

      context "when school_types includes 'special_school' and 'faith_school" do
        let(:filters) { { school_types: %w[special_school faith_school] } }

        it "will return vacancies associated with both faith schools and special schools" do
          expect(subject).to contain_exactly(special_vacancy1, special_vacancy2, special_vacancy3, special_vacancy4, special_vacancy5, special_vacancy6, faith_vacancy)
        end
      end
    end

    describe "working patterns search" do
      before do
        create(:vacancy, job_title: "Part Time Job", is_job_share: false, working_patterns: %w[part_time])
        create(:vacancy, job_title: "Full Time Job", is_job_share: true, working_patterns: %w[full_time])
      end

      context "with job share filter" do
        let(:filters) { { working_patterns: %w[job_share] } }

        it "returns one job" do
          expect(subject.count).to eq(1)
        end
      end

      context "with part time filter" do
        let(:filters) { { working_patterns: %w[part_time] } }

        it "returns pt jobs" do
          expect(subject.map(&:job_title)).to contain_exactly("ECT Suitable",
                                                              "Vacancy 11FR", "Vacancy 11S", "Vacancy 12FR", "Vacancy 12S", "Vacancy 13F", "Vacancy 13FR",  "Vacancy 191FR", "Vacancy 19FR", "Vacancy 3", "Vacancy 4FR", "Vacancy 5", "Vacancy 6FR",
                                                              "Vacancy 14", "Vacancy 14-NFV3", "Vacancy 15-NFV2", "Vacancy 15FR", "Vacancy 16FR", "Vacancy 17FR", "Vacancy 18FR",
                                                              "Part Time Job", "College QTS", "College non QTS", "Vacancy 10FR", "Vacancy 10S", "Vacancy 7FR", "Vacancy 7S", "Vacancy 8FR", "Vacancy 8S", "Vacancy 9FR", "Vacancy 9S")
        end
      end

      context "with part time full time filter" do
        let(:filters) { { working_patterns: %w[part_time full_time] } }

        it "returns many jobs" do
          expect(subject.count).to eq(32)
        end
      end

      context "with full time filter" do
        let(:filters) { { working_patterns: %w[full_time] } }

        it "returns fewer jobs" do
          expect(subject.count).to eq(2)
        end
      end

      context "with a term time vacancy" do
        let!(:term_time_vacancy) { create(:vacancy, working_patterns: %w[term_time]) }

        context "with full time filter" do
          let(:filters) { { working_patterns: %w[full_time] } }

          it "returns the term time vacancy" do
            expect(subject.ids).to include(term_time_vacancy.id)
          end
        end

        context "with part time filter" do
          let(:filters) { { working_patterns: %w[part_time] } }

          it "returns the term time vacancy" do
            expect(subject.ids).to include(term_time_vacancy.id)
          end
        end
      end

      context "with part time job share filter" do
        let(:filters) { { working_patterns: %w[part_time job_share] } }

        it "returns two jobs" do
          expect(subject.map(&:job_title)).to contain_exactly("College QTS", "College non QTS", "Vacancy 10FR", "Vacancy 10S",
                                                              "ECT Suitable", "Full Time Job", "Part Time Job", "Vacancy 12FR", "Vacancy 12S",
                                                              "Vacancy 13F", "Vacancy 191FR", "Vacancy 19FR", "Vacancy 3", "Vacancy 4FR", "Vacancy 5", "Vacancy 6FR",
                                                              "Vacancy 13FR", "Vacancy 14", "Vacancy 14-NFV3", "Vacancy 15-NFV2", "Vacancy 15FR", "Vacancy 16FR", "Vacancy 17FR", "Vacancy 18FR",
                                                              "Vacancy 11FR", "Vacancy 11S", "Vacancy 7FR", "Vacancy 7S", "Vacancy 8FR", "Vacancy 8S", "Vacancy 9FR", "Vacancy 9S")
        end
      end

      context "with legacy filters" do
        let(:filters) { { working_patterns: %w[compressed_hours staggered_hours] } }

        it "ignores the legacy filters and returns many jobs" do
          expect(subject.count).to eq(32)
        end
      end

      context "with no filters" do
        let(:filters) { { working_patterns: [] } }

        it "ignores the legacy filters and returns many jobs" do
          expect(subject.count).to eq(32)
        end
      end
    end

    describe "phases search" do
      context "with no filters" do
        let(:filters) { { phases: [] } }

        it "returns many jobs" do
          expect(subject.count).to eq(30)
        end
      end

      context "with primary filter" do
        let(:filters) { { phases: %w[primary] } }

        it "returns primary jobs" do
          expect(subject.count).to eq(29)
        end
      end

      context "with primary and secondary filter" do
        let(:filters) { { phases: %w[primary secondary] } }

        it "returns both primary and secondary jobs" do
          expect(subject.count).to eq(30)
        end
      end

      context "with legacy no longer defined filters" do
        let(:filters) { { phases: %w[middle] } }

        it "ignores the legacy filters and returns many jobs" do
          expect(subject.count).to eq(30)
        end
      end

      context "with both legacy and a valid filter" do
        let(:filters) { { phases: %w[middle primary] } }

        it "ignores the legacy filters and applies the filter for the valid value" do
          expect(subject.count).to eq(29)
        end
      end
    end

    describe "roles mapping" do
      context "with leadership" do
        let(:filters) { { teaching_job_roles: %w[leadership] } }

        it "transforms legacy 'leadership' to all senior leadership roles" do
          expect(subject).to contain_exactly(vacancy7, vacancy8, vacancy9)
        end
      end

      context "with senior_leader" do
        let(:filters) { { teaching_job_roles: %w[senior_leader] } }

        it "transforms legacy 'senior_leader' to all senior leadership roles" do
          expect(subject).to contain_exactly(vacancy7, vacancy8, vacancy9)
        end
      end

      context "with middle_leader" do
        let(:filters) { { teaching_job_roles: %w[middle_leader] } }

        it "transforms legacy 'middle_leader' to all middle leadership roles" do
          expect(subject).to contain_exactly(vacancy5, vacancy6)
        end
      end

      context "with invalid role" do
        let(:filters) { { teaching_job_roles: %w[non_valid_role] } }

        it "doesn't filter by role if it is not included in current job roles list" do
          expect(subject.map(&:job_title)).to match_array([
            ect_suitable_job,
            vacancy3,
            vacancy4,
            vacancy5,
            vacancy6,
            vacancy7,
            vacancy8,
            vacancy9,
            special_vacancy1,
            special_vacancy2,
            special_vacancy3,
            special_vacancy4,
            special_vacancy5,
            special_vacancy6,
            faith_vacancy,
            non_faith_vacancy1,
            non_faith_vacancy2,
            non_faith_vacancy3,
            teaching_assistant_vacancy,
            hlta_vacancy,
            education_support_vacancy,
            sendco_vacancy,
            administration_hr_data_and_finance_vacancy,
            it_support_vacancy,
            pastoral_health_and_welfare_vacancy,
            other_leadership_vacancy,
            other_support_vacancy,
            catering_cleaning_and_site_management_vacancy,
          ].map(&:job_title) + ["College QTS", "College non QTS"])
        end
      end

      context "with multiple filters" do
        let(:filters) do
          {
            teaching_job_roles: %w[headteacher],
            support_job_roles: %w[other_support higher_level_teaching_assistant],
          }
        end

        it "correctly filters by multiple roles, including all roles selected" do
          expect(subject.count).to eq(3)
          expect(subject).to contain_exactly(vacancy7, other_support_vacancy, hlta_vacancy)
        end
      end

      context "with pastoral" do
        let(:filters) { { support_job_roles: %w[pastoral_health_and_welfare sendco] } }

        it "correctly filters by multiple roles, including all roles selected" do
          expect(subject.count).to eq(3)
          expect(subject).to contain_exactly(pastoral_health_and_welfare_vacancy, sendco_vacancy, vacancy3)
        end
      end

      context "with catering and assistant" do
        let(:filters) { { support_job_roles: %w[teaching_assistant catering_cleaning_and_site_management] } }

        it "correctly filters by multiple roles, including all roles selected" do
          expect(subject.count).to eq(2)
          expect(subject).to contain_exactly(teaching_assistant_vacancy, catering_cleaning_and_site_management_vacancy)
        end
      end

      context "with catering and teacher" do
        let(:filters) do
          {
            teaching_job_roles: %w[teacher],
            support_job_roles: %w[catering_cleaning_and_site_management],
          }
        end

        it "correctly filters by multiple roles, including all roles selected" do
          expect(subject.map(&:job_title)).to match_array([
            ect_suitable_job,
            vacancy4,
            catering_cleaning_and_site_management_vacancy,
            special_vacancy1,
            special_vacancy2,
            special_vacancy3,
            special_vacancy4,
            special_vacancy5,
            special_vacancy6,
            faith_vacancy,
            non_faith_vacancy1,
            non_faith_vacancy2,
            non_faith_vacancy3,
          ].map(&:job_title) + ["College QTS", "College non QTS"])
        end
      end
    end
  end
end
