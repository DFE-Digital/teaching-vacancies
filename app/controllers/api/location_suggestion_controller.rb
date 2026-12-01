class Api::LocationSuggestionController < Api::ApplicationController
  before_action :verify_json_request, only: %i[show]
  before_action :check_valid_params, only: %i[show]

  # Caching saves Ordnance Survey Names API calls, which are rate limited per minute (see LocationSuggestion).
  # Only 200 responses are cached, so the 503 below, for suggestions missing because Ordnance Survey failed, is not.
  # The key carries a version because the production cache never expires entries: without it, suggestions cached from
  # Google Places (streets, businesses, places outside England) would still be served. Change it to discard all entries.
  CACHE_VERSION = "ordnance-survey-1".freeze
  # A proc, because the gem would call Hash#to_proc on a hash and ignore it.
  caches_action :show, cache_path: proc { { cache_version: CACHE_VERSION } }

  def show
    location_suggestion = LocationSuggestion.new(location)
    suggestions, matched_terms = location_suggestion.suggest_locations
    return render(json: { error: "Location suggestions are unavailable" }, status: :service_unavailable) if location_suggestion.ordnance_survey_failed?

    render json: {
      query: location,
      suggestions: suggestions,
      matched_terms: matched_terms,
    }
  end

  private

  def location
    params[:location]
  end

  def check_valid_params
    return render(json: { error: "Missing location input" }, status: :bad_request) if location.nil?

    render(json: { error: "Insufficient location input" }, status: :bad_request) if location.length < 3
  end
end
