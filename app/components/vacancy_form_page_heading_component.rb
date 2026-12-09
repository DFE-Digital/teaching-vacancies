class VacancyFormPageHeadingComponent < ApplicationComponent
  delegate :current_organisation, to: :helpers
  attr_reader :sub_caption

  def initialize(vacancy, step_process, back_path:, heading: nil, fieldset: true, sub_caption: {})
    @vacancy = vacancy
    @step_process = step_process
    @back_path = back_path
    @fieldset = fieldset
    @sub_caption = sub_caption
    @heading = heading
  end

  def heading_class
    @fieldset ? "govuk-fieldset__heading" : "govuk-heading-l"
  end

  def heading
    @heading.presence || t("publishers.vacancies.steps.#{step_process.current_step}")
  end

  def caption
    vacancy.published? ? t("jobs.edit_job_caption") : t("jobs.create_job_caption")
  end

  def progress_percentage
    return if vacancy.published?

    step_process.progress_percentage
  end

  private

  attr_reader :vacancy, :step_process, :back_path

  def page_title_from_vacancy_organisations
    return current_organisation.name if vacancy.organisations.none?

    vacancy.organisations.many? ? "multiple schools" : vacancy.organisation_name
  end
end
