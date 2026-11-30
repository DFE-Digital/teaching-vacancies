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
