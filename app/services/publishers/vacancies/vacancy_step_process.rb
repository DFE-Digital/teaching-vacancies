class Publishers::Vacancies::VacancyStepProcess < StepProcess
  attr_reader :vacancy, :organisation

  def initialize(current_step, vacancy:, organisation:)
    @vacancy = vacancy
    @organisation = organisation

    super(current_step, {
      job_details: job_details_steps,
      about_the_role: { about_the_role: true, school_visits: !vacancy.for_an_fe_college?, visa_sponsorship: true },
      important_dates: { important_dates: true },
      application_process: application_process_steps,
      review: { review: true },
    })
  end

  APPLICATION_METHOD_TO_STEP = {
    uploaded_form: :application_form,
    email: :application_form,
    website: :application_link,
  }.freeze

  # Counting one more step than there is keeps the bar from being full on the last question page
  def progress_percentage
    question_steps = steps - %i[review]
    position = question_steps.index(current_step)
    return if position.nil?

    ((position + 1) * 100.0 / (question_steps.size + 1)).round
  end

  private

  def job_details_steps
    %i[job_location job_title confirm_job_address job_role education_phases key_stages subjects contract_information start_date pay_package].index_with do |step|
      case step
      when :job_location
        @organisation.school_group?
      when :confirm_job_address
        vacancy.for_an_fe_college?
      when :education_phases
        vacancy.allow_phase_to_be_set?
      when :key_stages
        vacancy.allow_key_stages?
      when :subjects
        vacancy.allow_subjects?
      else
        true
      end
    end
  end

  def application_process_steps # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
    initial_step = {
      applying_for_the_job: !vacancy.published?,
    }
    steps = if vacancy.enable_job_applications
              {
                how_to_receive_applications: false,
                application_form: false,
                application_link: false,
                anonymise_applications: true,
              }
            elsif vacancy.receive_applications.present?
              {
                how_to_receive_applications: true,
                application_form: APPLICATION_METHOD_TO_STEP.fetch(vacancy.receive_applications.to_sym) == :application_form,
                application_link: APPLICATION_METHOD_TO_STEP.fetch(vacancy.receive_applications.to_sym) == :application_link,
                anonymise_applications: vacancy.uploaded_form?,
              }
            else
              {
                how_to_receive_applications: true,
                application_form: false,
                application_link: false,
                anonymise_applications: vacancy.uploaded_form?,
              }
            end
    initial_step.merge(steps).merge(additional_documents_steps)
      .merge(contact_details: true, confirm_contact_details: true)
  end

  def additional_documents_steps
    {
      include_additional_documents: true,
      documents: vacancy.include_additional_documents,
    }
  end
end
