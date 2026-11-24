class VacancyFormPageHeadingComponent < ApplicationComponent
  delegate :current_organisation, to: :helpers
  attr_reader :sub_caption

  def initialize(vacancy, step_process, heading: nil, sub_caption: {})
    @vacancy = vacancy
    @step_process = step_process
    @sub_caption = sub_caption
    @heading = heading
  end

  def heading_class
    "govuk-heading-l"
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

  attr_reader :vacancy, :step_process
end
