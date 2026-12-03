module Search
  class WiderSuggestionsBuilder
    RADIUS_OPTIONS = [0, 1, 5, 10, 15, 20, 25, 50, 100, 200].freeze

    class << self
      def call(scope:, location:, radius:, polygon:)
        return if location.blank?
        return if wider_results_count(scope_without_location: scope, location: location, radius: radius, polygon: polygon) >= 1

        suggestions scope_without_location: scope, location: location, radius: radius, polygon: polygon
      end

      def suggestions(scope_without_location:, location:, radius:, polygon:)
        initial_radius = radius.to_i
        RADIUS_OPTIONS.select { |r| r > initial_radius }
                      .map { |radius| [radius.to_s, wider_results_count(scope_without_location: scope_without_location, location: location, radius: radius, polygon: polygon)] }
                      .uniq(&:second)
                      .reject { |options| options.second.zero? }
      end

      private

      def wider_results_count(scope_without_location:, location:, radius:, polygon:)
        scope_without_location.search_by_location(location, radius, polygon: polygon).count
      end
    end
  end
end
