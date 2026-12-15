class Jobseekers::JobApplications::QuickApply
  def initialize(jobseeker, vacancy)
    @jobseeker = jobseeker
    @vacancy = vacancy
  end

  def job_application
    return new_job_application if @vacancy.uploaded_form?

    application = if jobseeker.has_submitted_native_job_application?
                    Jobseekers::JobApplications::PrefillJobApplicationFromPreviousApplication.new(jobseeker, new_job_application).call
                  else
                    new_job_application
                  end
    prefill_previous_names_from_profile(application)
  end

  private

  attr_reader :jobseeker, :vacancy

  def prefill_previous_names_from_profile(application)
    personal_details = jobseeker.jobseeker_profile&.personal_details
    return application if personal_details&.has_previous_names.nil?

    application.tap { |a| a.update!(personal_details.slice(:has_previous_names, :previous_names)) }
  end

  def new_job_application
    vacancy.create_job_application_for(jobseeker)
  end
end
