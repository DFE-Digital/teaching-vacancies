module Search
  class RadiusBuilder
    DEFAULT_RADIUS_FOR_POINT_SEARCHES = 15
    DEFAULT_BUFFER_FOR_POLYGON_SEARCHES = 0

    attr_reader :radius, :polygon

    class << self
      def default_radius_for_location(location)
        # polygons are mapped, so exists? would return slightly the wrong answer
        polygon = LocationPolygon.with_name(location)
        polygon.present? ? DEFAULT_BUFFER_FOR_POLYGON_SEARCHES : DEFAULT_RADIUS_FOR_POINT_SEARCHES
      end
    end

    def initialize(location, radius)
      @location = location
      @polygon = LocationPolygon.with_name(location) if location.present?
      @radius = get_radius(radius)
    end

    private

    attr_reader :location

    def get_radius(radius)
      if location.blank?
        DEFAULT_BUFFER_FOR_POLYGON_SEARCHES
      elsif polygon.blank? && radius.to_s == DEFAULT_BUFFER_FOR_POLYGON_SEARCHES.to_s
        DEFAULT_RADIUS_FOR_POINT_SEARCHES
      else
        Integer(radius, exception: false)&.abs || default_radius
      end
    end

    def default_radius
      polygon.present? ? DEFAULT_BUFFER_FOR_POLYGON_SEARCHES : DEFAULT_RADIUS_FOR_POINT_SEARCHES
    end
  end
end
