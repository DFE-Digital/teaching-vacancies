class Api::LocationSuggestionController < Api::ApplicationController
  before_action :verify_json_request, only: %i[show]
  before_action :check_valid_params, only: %i[show]

  # Caching saves Ordnance Survey Names API calls, which are rate limited per minute (see LocationSuggestion).
  # Only 200 responses are cached, so the 503 below, for suggestions missing because Ordnance Survey failed, is not.
  caches_action :show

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
