module Search
  class VacancySearch
    attr_reader :search_criteria, :keyword, :organisation_slug

    def initialize(search_criteria)
      @search_criteria = search_criteria.except(:keyword)
      @keyword = search_criteria[:keyword]
      @organisation_slug = search_criteria[:organisation_slug]
      @scope = PublishedVacancy.live
    end

    def active_criteria
      search_criteria.merge(keyword: @keyword)
        .compact_blank
    end

    def clear_filters_params
      active_criteria.merge(teaching_job_roles: [], support_job_roles: [], ect_statuses: [], phases: [], working_patterns: [],
                            quick_apply: [], subjects: [], organisation_types: [], school_types: [],
                            visa_sponsorship_availability: [], skip_strip_checkboxes: true)
    end

    def active_criteria?
      active_criteria.any?
    end

    def organisation
      @organisation ||= Organisation.find_by(slug: organisation_slug) if organisation_slug
    end

    def vacancies
      scope = @scope.includes(:organisations)
      scope = scope.in_organisation_ids(organisation.all_organisation_ids) if organisation
      scope = scope.search_by_filter(@search_criteria) if @search_criteria.any?
      scope = scope.search_by_full_text(@keyword) if @keyword.present?
      scope
    end
  end
end
