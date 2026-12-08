class VacanciesController < ApplicationController # rubocop:disable Metrics/ClassLength
  include ReturnPathTracking::Helpers
  include TrnOnApplyAbTest

  before_action :set_landing_page, only: %i[index]

  before_action :store_jobseeker_location, only: %i[show], if: :storable_location?

  # Looking for a non-existent job should return a 404
  rescue_from ActiveRecord::RecordNotFound, with: :not_found

  def index
    @form = Jobseekers::SearchForm.new(search_params.merge(landing_page: @landing_page))
    set_vacancies_after_search
  end

  def show # rubocop:disable Metrics/AbcSize
    if session[:newly_created_user]
      @newly_created_user = true
      session.delete(:newly_created_user)
    end

    vacancy = PublishedVacancy.kept.listed.friendly.find(params[:id])
    # Only track views which have a referrer or our own utm_campaign tracker - this should reduce bots while in practice not affecting user tracking
    # Referrer is an 'optional, not to be trusted' header, but every browser sends it correctly at the time of writing (Aug 2026)
    if request.referer.present? || params.key?(:utm_campaign)
      fail_safe do
        VacancyAnalyticsService.track_visit(vacancy_id: vacancy.id, referrer_url: request.referer, hostname: request.host, params: request.query_parameters)
      end
    end

    @saved_job = vacancy.saved_jobs.find_by(jobseeker: current_jobseeker)
    @job_application = vacancy.job_applications.find_by(jobseeker: current_jobseeker)
    @invented_job_alert_search_criteria = Search::CriteriaInventor.new(vacancy).criteria
    @similar_jobs = Search::SimilarJobs.new(vacancy).similar_jobs
    @vacancy = vacancy.decorate
  end

  def apply
    vacancy = PublishedVacancy.live.friendly.find(params[:id])
    destination = vacancy.outbound_application_url
    raise ActiveRecord::RecordNotFound if destination.blank?
    return redirect_to(trn_interstitial_job_path(vacancy.id)) if vacancy.website? && !params[:trn_prompted] && trn_prompt_required?(vacancy)

    vacancy.increment!(:external_application_clicks)
    redirect_to destination, allow_other_host: true
  end

  def campaign_landing_page
    @campaign_page = CampaignPage[params[:utm_content]]
    campaign_params = CampaignSearchParamsMerger.new(campaign_search_params, @campaign_page).merged_params
    @form = Jobseekers::SearchForm.new(campaign_params.merge(landing_page: @campaign_page))
    @jobseeker_name = params[:email_name] || "Jobseeker"
    @subject = params[:email_subject] || ""

    set_vacancies_after_search
  end

  def trn_interstitial
    @vacancy = PublishedVacancy.kept.listed.friendly.find(params[:id])
    @job_application = @vacancy.job_applications.build
    @skip_trn_path = after_trn_path(@vacancy)
  end

  def send_trn
    vacancy = PublishedVacancy.kept.listed.friendly.find(params[:id])
    trn = params.expect(job_application: [:teacher_reference_number])[:teacher_reference_number]

    if trn.present?
      field_test_converted(:trn_on_apply)
    end
    redirect_to after_trn_path(vacancy)
  end

  private

  def set_vacancies_after_search # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
    @vacancies_search = Search::VacancySearch.new(@form.to_hash.except(:location, :radius))
    location_builder = Search::LocationBuilder.new(@form.location, @form.radius)
    @point_coordinates = location_builder.point_coordinates
    @wider_search_suggestions = Search::WiderSuggestionsBuilder.call(scope: @vacancies_search.vacancies,
                                                                     location: @form.location,
                                                                     radius: @form.radius,
                                                                     polygon: location_builder.polygon)
    scope = if @form.location
              @vacancies_search.vacancies.search_by_location(@form.location,
                                                             @form.radius,
                                                             polygon: location_builder.polygon,
                                                             sort_by_distance: @form.sort.sort_by == "distance")
            else
              @vacancies_search.vacancies
            end

    # only re-order the query if sort is a valid db column
    ordered =  if @form.sort.by_db_column?
                 scope.reorder(@form.sort.db_column_name => @form.sort.order)
               else
                 scope
               end

    @pagy, vacancies = pagy(ordered)
    @vacancies = vacancies.decorate

    set_search_coordinates unless do_not_show_distance?(location_builder.polygon)
    trigger_search_performed_event location_builder.polygon
  end

  def after_trn_path(vacancy)
    vacancy.website? ? apply_job_path(vacancy, trn_prompted: true) : new_jobseekers_job_job_application_path(vacancy.id)
  end

  def search_params
    return @landing_page.criteria if @landing_page

    strip_empty_checkboxes(%i[teaching_job_roles support_job_roles ect_statuses subjects phases quick_apply working_patterns organisation_types school_types visa_sponsorship_availability]) unless params[:skip_strip_checkboxes]
    %w[teaching_job_roles support_job_roles subjects phases working_patterns quick_apply organisation_types].each do |facet|
      params[facet] = params[facet].split if params[facet].is_a?(String)
    end
    params.permit(:keyword, :organisation_slug, :location, :radius, :subject, :sort_by, teaching_job_roles: [], support_job_roles: [], ect_statuses: [], subjects: [], phases: [], working_patterns: [], quick_apply: [], organisation_types: [], school_types: [], visa_sponsorship_availability: [])
  end

  # rubocop:disable Metrics/AbcSize
  def set_landing_page
    if params[:keyword_landing_page_name].present? && params[:location_landing_page_name].present?
      @landing_page = KeywordLocationLandingPage.new(params[:keyword_landing_page_name], params[:location_landing_page_name])
    elsif params[:job_role_landing_page_name].present? && params[:location_landing_page_name].present?
      @landing_page = JobRoleLocationLandingPage[params[:job_role_landing_page_name], params[:location_landing_page_name]]
    elsif params[:landing_page_slug].present?
      @landing_page = LandingPage[params[:landing_page_slug]]
    elsif params[:organisation_landing_page_name].present?
      @landing_page = OrganisationLandingPage[params[:organisation_landing_page_name]]
    elsif params[:location_landing_page_name].present?
      @landing_page = LocationLandingPage[params[:location_landing_page_name]]
    end
  end
  # rubocop:enable Metrics/AbcSize

  def set_headers
    if params[:landing_page_slug] == "teaching-assistant-jobs-v2"
      response.set_header("X-Robots-Tag", "noindex, noarchive")
    else
      response.set_header("X-Robots-Tag", "noarchive")
    end
  end

  def campaign_search_params
    params.permit(:email_name, :email_postcode, :email_location, :email_radius, :email_jobrole, :email_subject,
                  :email_phase, :email_ECT, :email_fulltime, :email_parttime, :email_jobshare, :email_contact)
  end

  def trigger_search_performed_event(polygon)
    fail_safe do
      event_data = {
        data: {
          search_criteria: @form.to_hash,
          sort_by: @form.sort.sort_by,
          page: @pagy.page,
          total_count: @pagy.count,
          vacancies_on_page: @vacancies.map(&:id),
          landing_page: params[:landing_page_slug],
        },
        hidden_data: {
          location_polygon_used: polygon&.id,
        },
      }

      trigger_dfe_analytics_event(:search_performed, event_data)
    end
  end

  def trigger_dfe_analytics_event(event_type, event_data)
    event = DfE::Analytics::Event.new
      .with_type(event_type)
      .with_request_details(request)
      .with_response_details(response)
      .with_user(current_jobseeker)
      .with_data(event_data)

    DfE::Analytics::SendEvents.do([event])
  end

  def set_search_coordinates
    @search_coordinates = Geocoding.new(@form.location).coordinates
  end

  def do_not_show_distance?(polygon)
    # We don't want to show distance if the user searches for a nationwide location such as "England" or if they search for a location we have a polygon for.
    # This is because the coordinates Google (or other providers) use for London (for example) could be miles away from the location of the school, even if the school is
    # actually in London which could potentially confuse jobseekers.
    normalised_query = @form.location&.strip&.downcase
    normalised_query.nil? || LocationQuery::NATIONWIDE_LOCATIONS.include?(normalised_query) || polygon.present?
  end

  def store_jobseeker_location
    store_return_location(scope: :jobseeker)
  end
end
