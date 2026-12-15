class VacancyFormPageFieldsetComponent < ApplicationComponent
  def initialize(vacancy, step_process, heading: nil)
    super()
    @vacancy = vacancy
    @step_process = step_process
    @heading = heading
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
