class Publishers::Vacancies::BuildController < Publishers::Vacancies::WizardBaseController
  include Wicked::Wizard
  include OrganisationsHelper

  before_action :redirect_confirm_job_address, only: %i[show update]
  before_action :set_vacancy, only: %i[show update]

  before_action :set_steps
  before_action :setup_wizard

  helper_method :form

  before_action :strip_checkbox_params, only: %i[update]
  before_action :set_school_options

  helper_method :current_publisher_preference

  def show
    if step_process.all_steps.fetch(step)
      case step
      when :documents
        return redirect_to(new_organisation_job_document_path(@vacancy.id,
                                                              back_to_review: params[:back_to_review],
                                                              back_to_show: params[:back_to_show]))
      else
        @form = form_class.load_from_model(@vacancy, current_publisher: current_publisher)
      end
    else
      skip_step
    end

    render_wizard
  end

  def update
    @form = form_class.load_from_params(form_params, @vacancy, current_publisher: current_publisher)

    if @form.valid?
      updated_completed_steps = completed_steps(steps_to_reset: @form.steps_to_reset)
      @vacancy.assign_attributes(@form.params_to_save.merge(completed_steps: updated_completed_steps))
      @vacancy.refresh_slug
      update_google_index(@vacancy) if @vacancy.live?

      @vacancy.save!

      redirect_to_next_step
    else
      render_wizard
    end
  end

  private

  attr_reader :form

  def form_params
    case step
    when :important_dates
      if vacancy.disable_editing_publish_on?
        expiry_date_time_params(params)
      else
        super
      end
    when :about_the_role, :job_location
      params.fetch(form_key, {}).permit(form_class.fields)
    else
      super
    end
  end

  def form_class
    if step == :important_dates && @vacancy.disable_editing_publish_on?
      Publishers::JobListing::ExpiryDateTimeForm
    elsif step == :job_location && college_locations?
      Publishers::JobListing::CollegeJobLocationForm
    else
      "publishers/job_listing/#{step}_form".camelize.constantize
    end
  end

  def form_key
    ActiveModel::Naming.param_key(form_class)
  end

  def location_organisations
    @location_organisations ||= if current_organisation.school?
                                  [current_organisation]
                                elsif current_organisation.local_authority?
                                  current_publisher_preference.schools.kept.order(:name).to_a
                                else
                                  [current_organisation] + current_organisation.schools.kept.order(:name).to_a
                                end
  end

  def college_locations?
    location_organisations.any?(&:fe_college?)
  end
  helper_method :college_locations?, :location_organisations

  def render_step(the_step, options = {}, params = {})
    return render(:college_job_location, options) if the_step == :job_location && college_locations?

    super
  end

  def redirect_confirm_job_address
    return unless params[:id] == "confirm_job_address"

    redirect_to organisation_job_build_path(params[:job_id], :job_location, params.permit(:back_to_review, :back_to_show).to_h)
  end

  def set_school_options # rubocop:disable Metrics/AbcSize
    return unless step == :job_location && current_organisation.school_group?

    schools = current_organisation.local_authority? ? current_publisher_preference.schools : current_organisation.schools
    @school_options = schools.kept.order(:name).map do |school|
      Option.new(id: school.id, name: school.name, address: full_address(school))
    end

    return if current_organisation.local_authority?

    @school_options.unshift(
      Option.new(id: current_organisation.id, name: t("organisations.job_location_heading.central_office"), address: full_address(current_organisation)),
    )
  end

  def current_publisher_preference
    current_publisher.publisher_preferences.find_by(organisation: current_organisation)
  end

  def strip_checkbox_params
    return unless STRIP_CHECKBOXES.key?(step)

    strip_empty_checkboxes(STRIP_CHECKBOXES[step], :"publishers_job_listing_#{step}_form")
  end

  def set_steps
    self.steps = step_process.all_steps.keys - [:review]
  end
end
