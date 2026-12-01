require "rails_helper"

RSpec.describe "Api::LocationSuggestion" do
  let(:json) { JSON.parse(response.body, symbolize_names: true) }
  let(:location) { "pla" }

  describe "GET /api/v1/location_suggestion/lon?format=html" do
    it "returns status :not_found as only JSON format is allowed" do
      get api_location_suggestion_path(api_version: 1), params: { location: location, format: :html }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /api/v1/location_suggestion/lon?format=json", json: true do
    let(:location_suggestion) { instance_double(LocationSuggestion, ordnance_survey_failed?: ordnance_survey_failed) }
    let(:ordnance_survey_failed) { false }

    before do
      allow(LocationSuggestion).to receive(:new).with(location).and_return(location_suggestion)
    end

    context "location is nil" do
      it "returns status :bad_request" do
        get api_location_suggestion_path(api_version: 1), params: { format: :json }

        expect(response).to have_http_status(:bad_request)
        expect(json[:error]).to eq("Missing location input")
      end
    end

    context "location is less than 3 characters long" do
      let(:location) { "pl" }

      it "returns status :bad_request" do
        get api_location_suggestion_path(api_version: 1), params: { format: :json, location: location }

        expect(response).to have_http_status(:bad_request)
        expect(json[:error]).to eq("Insufficient location input")
      end
    end

    context "when the action cache is on", :geocode do
      let(:location) { "pla" }
      let(:store) { ActiveSupport::Cache::MemoryStore.new }
      let(:legacy_key) { "views/www.example.com/api/v1/location_suggestion/pla.json" }

      around do |example|
        previous = [ActionController::Base.perform_caching, ActionController::Base.cache_store]
        ActionController::Base.perform_caching = true
        ActionController::Base.cache_store = store
        example.run
        ActionController::Base.perform_caching, ActionController::Base.cache_store = previous
      end

      before do
        allow(LocationSuggestion).to receive(:new).and_call_original
      end

      it "does not serve a response cached before Ordnance Survey, which may hold Google suggestions" do
        store.write(legacy_key, { query: location, suggestions: ["Place Road, London"], matched_terms: [] }.to_json)

        get api_location_suggestion_path(api_version: 1, location:), params: { format: :json }

        expect(json[:suggestions]).not_to include("Place Road, London")
        expect(store.exist?("#{legacy_key}?cache_version=#{Api::LocationSuggestionController::CACHE_VERSION}")).to be(true)
      end

      it "does not cache the response when Ordnance Survey fails" do
        stub_request(:get, %r{api\.os\.uk/search/names/v1/find}).to_timeout

        get api_location_suggestion_path(api_version: 1, location:), params: { format: :json }

        expect(response).to have_http_status(:service_unavailable)
        expect(store.instance_variable_get(:@data)).to be_empty
      end
    end

    context "location is 3 or more characters long" do
      let(:suggestions) { ["first playful place, UK", "second place, UK"] }
      let(:matched_terms) { [%w[playful place], %w[place]] }

      subject do
        get api_location_suggestion_path(api_version: 1), params: { format: :json, location: location }
      end

      before do
        allow(location_suggestion).to receive(:suggest_locations).and_return([suggestions, matched_terms])
      end

      it "returns status :ok" do
        subject
        expect(response).to have_http_status(:ok)
        expect(json[:query]).to eq(location)
        expect(json[:suggestions]).to eq(suggestions)
        expect(json[:matched_terms]).to eq(matched_terms)
      end

      context "when Ordnance Survey failed, so the suggestions are incomplete" do
        let(:ordnance_survey_failed) { true }

        it "returns status :service_unavailable, which is not cached" do
          subject

          expect(response).to have_http_status(:service_unavailable)
          expect(json[:error]).to eq("Location suggestions are unavailable")
          expect(json).not_to have_key(:suggestions)
        end
      end
    end
  end
end
