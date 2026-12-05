class Jobseekers::ProfilesController < Jobseekers::BaseController
  include Jobseekers::QualificationFormConcerns

  before_action :set_profile

  helper_method :qualification_form_param_key

  SECTIONS = [
    {
      title: "Personal details",
      display_summary: ->(profile) { profile.personal_details.present? },
      key: "personal_details",
      link_text: "Add personal details",
      page_path: -> { edit_jobseekers_profile_personal_details_path },
    },
    {
      title: "Professional status",
      display_summary: ->(profile) { profile.qualified_teacher_status.present? },
      key: "qualified_teacher_status",
      link_text: "Add qualified teacher status",
      page_path: -> { edit_jobseekers_profile_qualified_teacher_status_path },
    },
  ].map(&:freeze).freeze

  def show
    @sections = SECTIONS
  end

  private

  def set_profile
    @profile = JobseekerProfile.prepare(jobseeker: current_jobseeker) do
      flash.now[:success] = t("jobseekers.profiles.show.imported")
    end
  end
end
