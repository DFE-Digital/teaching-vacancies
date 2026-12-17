require "rails_helper"

RSpec.describe JobPreferences::Location do
  describe "name" do
    it "is saved without surrounding spaces, so that an area is found by its name" do
      location = build(:job_preferences_location, name: " Surrey ")

      expect(location.name).to eq("Surrey")
    end
  end
end
