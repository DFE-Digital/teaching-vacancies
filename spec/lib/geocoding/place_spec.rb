require "rails_helper"
require "geocoder/results/uk_ordnance_survey_names"

RSpec.describe Geocoding::Place do
  subject(:place) { build_place }

  def build_place(**data)
    attributes = { "NAME1" => "Clapham", "LOCAL_TYPE" => "Village", "COUNTRY" => "England" }.merge(data.stringify_keys)
    described_class.new(instance_double(Geocoder::Result::UkOrdnanceSurveyNames, data: attributes, coordinates: [51.46, -0.13]))
  end

  describe ".normalise" do
    it "ignores case, spaces and punctuation" do
      expect(described_class.normalise("Stoke-on-Trent")).to eq("stokeontrent")
    end
  end

  it "reads the name, coordinates and what identifies the result" do
    place = build_place(GEOMETRY_X: 1, GEOMETRY_Y: 2)

    expect(place).to have_attributes(name: "Clapham", coordinates: [51.46, -0.13], key: ["Clapham", 1, 2])
  end

  it "compares names ignoring case and punctuation" do
    expect(place.named?("CLAPHAM.")).to be(true)
    expect(place.named?("Clapton")).to be(false)
  end

  it "knows what kind of place it is, however the type is spelled" do
    expect(build_place(LOCAL_TYPE: "Postcode")).to be_postcode
    expect(build_place(LOCAL_TYPE: "City")).to be_town
    expect(build_place(LOCAL_TYPE: "Hamlet")).to be_minor
    expect(build_place(LOCAL_TYPE: "Suburban_Area")).not_to be_minor
  end

  it "knows where it is" do
    expect(place).to be_in_england
    expect(place).not_to be_london
    expect(build_place(COUNTRY: "Wales")).not_to be_in_england
    expect(build_place(REGION: "London")).to be_london
  end

  describe "#prominence" do
    it "ranks the type, then London, then the size" do
      place = build_place(MBR_XMIN: 0, MBR_XMAX: 2, MBR_YMIN: 0, MBR_YMAX: 3)

      expect(place.prominence).to eq([3, 1, -6.0])
    end

    it "ranks types spelled with underscores or spaces the same" do
      expect(build_place(LOCAL_TYPE: "Suburban_Area").prominence.first).to eq(build_place(LOCAL_TYPE: "Other Settlement").prominence.first)
    end

    it "ranks unknown types last" do
      expect(build_place(LOCAL_TYPE: "Bay").prominence.first).to eq(5)
    end

    it "ranks a large place in London as a town" do
      expect(build_place(LOCAL_TYPE: "Suburban Area", REGION: "London").prominence.first(2)).to eq([1, 0])
    end

    it "does not raise a village in London" do
      expect(build_place(REGION: "London").prominence.first).to eq(3)
    end
  end

  describe "#qualifiers" do
    it "lists London first, without repeats" do
      place = build_place(REGION: "London", DISTRICT_BOROUGH: "Lambeth")

      expect(place.qualifiers).to eq(%w[London Lambeth])
    end

    it "puts the district before the county, and skips one repeating the name" do
      place = build_place(NAME1: "Ashford", DISTRICT_BOROUGH: "Ashford", COUNTY_UNITARY: "Kent", REGION: "South East")

      expect(place.qualifiers).to eq(["Kent", "South East"])
      expect(place.location_fields).to eq(["Ashford", "Ashford", "Kent", "South East"])
    end
  end
end
