class Geocoding
  # Chooses the Ordnance Survey Names API result that answers a search, if any. Ordnance Survey answers whenever it
  # has a match in England; Google is only the fallback for when it has none.
  class OrdnanceSurveyMatcher
    # How far from the locality in a search such as "Bolton Abbey, Skipton" a place can be.
    LOCALITY_RADIUS_KM = 20

    # `segments` are the comma-separated parts of the search. A part that is a postcode makes it a postcode search.
    def initialize(segments:, results:)
      @segments = segments
      @postcode = segments.find { |segment| UK_POSTCODE.match?(segment) }
      @results = results
    end

    def match
      postcode ? postcode_match : best_place
    end

    # The place with exactly the searched name, for a locality: no longer names or whole words ("Virginia Water" is not
    # Virginia).
    def exact_match
      best(results.select { |place| place.in_england? && same_name?(place) })
    end

    def name_matches?
      results.any? { |place| place.in_england? && name_match?(place) }
    end

    # Google Places suggestions, still held by job alerts and preferences, describe a place with a nearby locality that
    # Ordnance Survey doesn't record against it ("Bolton Abbey, Skipton"). Among the places with the searched name,
    # whatever the rest of the search says, this is the one closest to that locality, if it is near enough.
    def nearest_to(locality, radius_km: LOCALITY_RADIUS_KM)
      places = results.select { |place| place.in_england? && name_match?(place) }
      nearest = places.min_by { |place| distance_km(place, locality) }
      nearest if nearest && distance_km(nearest, locality) <= radius_km
    end

    private

    attr_reader :segments, :postcode, :results

    def postcode_match
      results.find { |place| place.postcode? && place.in_england? && place.named?(postcode) }
    end

    # Of the places in England sharing the searched name, the most prominent.
    def best_place
      places = exact_places
      places = whole_word_places if places.empty?
      best(places)
    end

    def best(places)
      places.min_by(&:prominence)
    end

    # For a bare name, towns and cities with a longer name starting with it as a whole word (Newcastle upon Tyne)
    # compete too, unless an exact match is already a town or city.
    def exact_places
      places = results.select { |place| place.in_england? && same_name?(place) }
      places += longer_named_towns if segments.one? && places.none?(&:town?)
      places
    end

    # Ordnance Survey sometimes names a place with extra words (Royal Leamington Spa, Kingston upon Hull, Upper
    # Tooting). When nothing is called exactly the first part of the search, in England or elsewhere (Cardiff is not
    # Walton Cardiff), the places with it as whole words are used, except villages and hamlets.
    def whole_word_places
      if results.any? { |place| name_match?(place) }
        []
      else
        whole_word = /(\A|[\s-])#{Regexp.escape(segments.first)}(\z|[\s-])/i
        results.select do |place|
          place.in_england? && !place.minor? && whole_word.match?(place.name) && qualifiers_match?(place)
        end
      end
    end

    def longer_named_towns
      longer_name = /\A#{Regexp.escape(segments.first)}[\s-]/i
      results.select { |place| place.in_england? && place.town? && longer_name.match?(place.name) }
    end

    def same_name?(place)
      name_match?(place) && qualifiers_match?(place)
    end

    def name_match?(place)
      place.named?(segments.first)
    end

    def qualifiers_match?(place)
      segments.drop(1).all? { |segment| place.location_fields.any? { |field| Place.normalise(field) == Place.normalise(segment) } }
    end

    def distance_km(place, other)
      Geocoder::Calculations.distance_between(place.coordinates, other.coordinates, units: :km)
    end
  end
end
