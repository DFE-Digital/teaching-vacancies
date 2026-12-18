class Geocoding
  # The Ordnance Survey Names API (see ADR 0018), called through the geocoder gem.
  module OrdnanceSurvey
    # The LOCAL_TYPE values we search. The geocoder gem's own filter omits Suburban_Area, which Ordnance Survey uses for
    # places such as the London districts.
    LOCAL_TYPES = %w[City Town Suburban_Area Village Other_Settlement Hamlet Postcode].freeze

    # The API could not be used: no key, a timeout, or an error response.
    class Unavailable < StandardError; end

    def self.configured?
      Geocoder.config_for_lookup(:uk_ordnance_survey_names)[:api_key].present?
    end

    # The results for the term, as Places. Raises Unavailable if the API can't be used.
    def self.search(term, local_types: LOCAL_TYPES, **params)
      unless configured?
        Rails.logger.error("Ordnance Survey Names API key is not set")
        raise Unavailable
      end

      fq = local_types.map { |type| "local_type:#{type}" }.join(" ")
      Geocoder.search(term, lookup: :uk_ordnance_survey_names, params: { fq:, **params }).map { |result| Place.new(result) }
    rescue Unavailable
      raise
    rescue StandardError => e
      # Log the class only: the message can include the request URL, which carries the API key.
      Rails.logger.error("Ordnance Survey Names API lookup failed: #{e.class}")
      raise Unavailable, e.class.name, cause: nil
    end
  end
end
