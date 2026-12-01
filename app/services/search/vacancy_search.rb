module Search
  class VacancySearch
    # coverage doesn't cope at all with delegate methods.
    # simplecov:disable
    delegate :polygon, :point_coordinates, to: :location_search
    # simplecov:enable

    attr_reader :keyword, :location, :radius, :organisation_slug, :sort

    def initialize(search_criteria, sort: nil)
      @search_criteria = search_criteria.except(:keyword, :location, :radius)
      @keyword = search_criteria[:keyword]
      @location = search_criteria[:location]
      @radius = search_criteria[:radius]
      @organisation_slug = search_criteria[:organisation_slug]
      @sort = sort || VacancySort.new(keyword: @keyword, location: @location)
      @scope = PublishedVacancy.live
    end

    def active_criteria
      @search_criteria.merge(keyword: @keyword, location: @location, radius: @radius)
        .reject { |k, v| v.blank? || (k == :radius && @location.blank?) }
    end

    def clear_filters_params
      active_criteria.merge(teaching_job_roles: [], support_job_roles: [], ect_statuses: [],
                            phases: [], working_patterns: [],
                            quick_apply: [], subjects: [], organisation_types: [],
                            school_types: [], visa_sponsorship_availability: [], skip_strip_checkboxes: true)
    end

    def active_criteria?
      active_criteria.any?
    end

    def location_search
      @location_search ||= Search::LocationBuilder.new(@location, @radius)
    end

    def organisation
      @organisation ||= Organisation.find_by(slug: @organisation_slug) if @organisation_slug
    end

    def vacancies
      @vacancies ||= scope
    end

    def total_count
      @total_count ||= vacancies.size
    end

    def scope_without_location
      scope = @scope.includes(:organisations)
      scope = scope.in_organisation_ids(organisation.all_organisation_ids) if organisation
      scope = scope.search_by_filter(@search_criteria) if @search_criteria.any?
      scope = scope.search_by_full_text(@keyword) if @keyword.present?
      scope
    end

    private

    def scope
      scope = scope_without_location
      sort_by_distance = @sort.by == "distance"
      scope = scope.search_by_location(@location, @radius, polygon:, sort_by_distance:) if @location
      # if sort_by_distance is true then the sorting is handled by the search_by_filter method so we do not re-order here.
      scope = order_scope(scope) unless sort_by_distance
      scope
    end

    def sort_by
      if @sort.by == "expires_at_non_default"
        "expires_at"
      else
        @sort.by
      end
    end

    # simplecov:disable
    def order_scope(scope)
      # only re-order the query if sort is a valid db column
      if @sort.by_db_column?
        scope.reorder(sort_by => @sort.order)
      else
        scope
      end
    end
    # simplecov:enable
  end
end
