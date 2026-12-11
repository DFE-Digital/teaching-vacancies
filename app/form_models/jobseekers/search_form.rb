class Jobseekers::SearchForm
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :radius, :integer
  attribute :location

  attr_reader :ect_statuses,
              :keyword,
              :organisation_slug,
              :organisation_types,
              :phases,
              :quick_apply,
              :school_types,
              :sort,
              :subjects,
              :teaching_job_roles,
              :support_job_roles,
              :total_filters,
              :visa_sponsorship_availability,
              :working_patterns

  def initialize(input_params = {})
    params = strip_trailing_whitespaces_from_params(input_params)
    super(params.slice(:location).merge(radius: Search::RadiusBuilder.new(params[:location], params[:radius]).radius))
    set_filter_variables(params)
    @sort = Search::VacancySort.new(keyword: keyword, location: location).update(sort_by: params[:sort_by])
    set_total_filters
    @filters_list = %i[visa_sponsorship_availability teaching_job_roles support_job_roles phases subjects ect_statuses organisation_types school_types working_patterns quick_apply]
  end

  def to_hash
    {
      keyword: @keyword,
      location: location,
      radius: radius,
      organisation_slug: @organisation_slug,
      teaching_job_roles: @teaching_job_roles,
      support_job_roles: @support_job_roles,
      ect_statuses: @ect_statuses,
      subjects: @subjects,
      phases: @phases,
      quick_apply: @quick_apply,
      working_patterns: @working_patterns,
      organisation_types: @organisation_types,
      school_types: @school_types,
      visa_sponsorship_availability: @visa_sponsorship_availability,
    }.delete_if { |k, v| v.blank? || (k.eql?(:radius) && location.blank?) }
  end

  def filters
    to_hash.delete_if { |k, _| @filters_list.exclude?(k) }
  end

  private

  def strip_trailing_whitespaces_from_params(params)
    params.transform_values { |value| value.respond_to?(:strip) ? value.strip : value }
  end

  def set_filter_variables(params) # rubocop:disable Metrics/PerceivedComplexity, Metrics/CyclomaticComplexity
    @keyword = params[:keyword] || params[:subject]
    @landing_page = params[:landing_page]
    @visa_sponsorship_availability = params[:visa_sponsorship_availability] || []
    @teaching_job_roles = params[:teaching_job_roles] || []
    @support_job_roles = params[:support_job_roles] || []
    @ect_statuses = params[:ect_statuses] || []
    @subjects = params[:subjects] || []
    @phases = params[:phases] || []
    @quick_apply = params[:quick_apply] || []
    @working_patterns = params[:working_patterns] || []
    @organisation_slug = params[:organisation_slug]
    @organisation_types = VacancyFilterQuery.map_legacy_organisation_types(params[:organisation_types] || [])
    @school_types = params[:school_types] || []
  end

  def set_total_filters
    @total_filters = [
      @visa_sponsorship_availability,
      @teaching_job_roles,
      @support_job_roles,
      @ect_statuses,
      @subjects,
      @phases,
      @quick_apply,
      @working_patterns,
      @organisation_types,
      @school_types,
    ].compact.sum(&:count)
  end
end
