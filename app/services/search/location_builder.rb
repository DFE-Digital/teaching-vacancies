require "geocoding"

module Search
  class LocationBuilder
    NATIONWIDE_LOCATIONS = ["england", "uk", "united kingdom", "britain", "great britain"].freeze

    include DistanceHelper

    attr_reader :location, :polygon, :radius

    def initialize(location, radius)
      radius_builder = Search::RadiusBuilder.new(location, radius)
      @location = location
      @radius = radius_builder.radius
      @location_filter = {}

      if NATIONWIDE_LOCATIONS.include?(@location&.downcase)
        @location = nil
      elsif radius_builder.polygon.present?
        @polygon = LocationPolygon.buffered(@radius).with_name(location)
      end
    end

    def point_coordinates
      Geocoding.new(location).coordinates if location.present?
    end
  end
end
