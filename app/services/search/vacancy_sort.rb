class Search::VacancySort < RecordSort
  def initialize(keyword:, location: nil)
    @keyword = keyword
    @location = location
    super
  end

  def options
    if location.present?
      [distance_option, publish_on_desc_option, closing_date_asc_option]
    else
      [closing_date_asc_non_default_option, publish_on_desc_option]
    end
  end

  def default_sort_option
    if location.present?
      distance_option
    else
      closing_date_asc_non_default_option
    end
  end

  def by_db_column?
    if sort_by == "expires_at_non_default"
      true
    else
      super
    end
  end

  def db_column_name
    if sort_by == "expires_at_non_default"
      "expires_at"
    else
      sort_by
    end
  end

  private

  attr_reader :keyword, :location

  def publish_on_desc_option
    SortOption.new("publish_on", I18n.t("jobs.sort_by.publish_on.descending"), "desc")
  end

  def closing_date_asc_option
    SortOption.new("expires_at", I18n.t("jobs.sort_by.expires_at.ascending.vacancy.jobseeker"), "asc")
  end

  def closing_date_asc_non_default_option
    SortOption.new("expires_at_non_default", I18n.t("jobs.sort_by.expires_at.ascending.vacancy.jobseeker"), "asc")
  end

  def distance_option
    SortOption.new("distance", "Distance", "asc")
  end
end
