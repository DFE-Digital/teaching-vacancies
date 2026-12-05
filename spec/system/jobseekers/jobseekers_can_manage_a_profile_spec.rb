require "rails_helper"

RSpec.describe "Jobseekers can manage their profile", :geocode do
  let(:jobseeker) { create(:jobseeker) }
  let(:bexleyheath) { %w[0.14606549011864176 51.457814649098104] }
  let(:organisation) do
    create(:school,
           publishers: [build(:publisher)],
           geopoint: RGeo::Geographic.spherical_factory(srid: 4326).point(*bexleyheath))
  end
  let(:publisher) { organisation.publishers.first }

  context "with a jobseeker" do
    before { login_as(jobseeker, scope: :jobseeker) }

    after { logout }

    describe "changing the jobseekers's QTS status" do
      before do
        visit jobseekers_profile_path
      end

      let(:subject_ages) { "Primary school particle physics" }

      it "allows the jobseeker to edit their QTS status to yes with year achieved" do
        click_link("Add qualified teacher status")
        within(find("fieldset", text: "Do you have qualified teacher status (QTS)?")) do
          choose "Yes"
        end
        fill_in "jobseekers_profiles_qualified_teacher_status_form[qualified_teacher_status_year]", with: "2019"
        fill_in "What is your teacher reference number?", with: "1234567"
        fill_in "Age range and subject you trained to teach", with: subject_ages
        choose "No, I have not completed my induction period"
        fill_in "jobseekers-profiles-qualified-teacher-status-form-statutory-induction-complete-details-field", with: "I am working on it."
        click_on I18n.t("buttons.save_and_continue")

        expect(page).to have_content("2019")
        expect(page).to have_content("I am working on it.")
        expect(page).to have_content(subject_ages)
      end

      it "allows the jobseeker to edit their QTS status to no" do
        click_link("Add qualified teacher status")

        choose "I’m on track to receive QTS"
        click_on I18n.t("buttons.save_and_continue")

        expect(page).to have_content("I’m on track to receive QTS")
        expect(page).not_to have_content("2019")
      end
    end
  end
end
