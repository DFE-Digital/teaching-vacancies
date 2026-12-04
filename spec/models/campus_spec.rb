require "rails_helper"

RSpec.describe Campus do
  describe "#address and #name_and_address" do
    subject(:campus) { build_stubbed(:campus, name: "Riverside campus", address_line1: "10 Campus Road", address_line2: "", town: "Brighton", county: nil, postcode: "BN1 1AA") }

    it "joins the present address parts" do
      expect(campus.address).to eq("10 Campus Road, Brighton, BN1 1AA")
      expect(campus.name_and_address).to eq("Riverside campus, 10 Campus Road, Brighton, BN1 1AA")
    end
  end

  describe "geocoding" do
    let(:campus) { create(:campus) }

    it "geocodes the address when created" do
      expect(campus.geopoint.lat).to eq(Geocoder::DEFAULT_STUB_COORDINATES.first)
      expect(campus.uk_geopoint).to be_present
    end

    it "geocodes again when the address changes" do
      campus
      allow_any_instance_of(Geocoding).to receive(:coordinates).and_return([52.0, -1.0]) # rubocop:disable RSpec/AnyInstance
      expect { campus.update!(postcode: "BN2 2BB") }.to change { campus.geopoint.lat }.to(52.0)
    end

    it "does not geocode when only the name changes" do
      campus
      allow_any_instance_of(Geocoding).to receive(:coordinates).and_return([52.0, -1.0]) # rubocop:disable RSpec/AnyInstance
      expect { campus.update!(name: "New name") }.not_to(change { campus.geopoint.lat })
    end

    it "keeps a geopoint that is given" do
      point = GeoFactories::FACTORY_4326.point(-2.0, 53.0)
      expect(create(:campus, geopoint: point).geopoint.lat).to eq(53.0)
    end

    it "clears the geopoint when the address can't be found" do
      allow_any_instance_of(Geocoding).to receive(:coordinates).and_return(Geocoding::COORDINATES_NO_MATCH) # rubocop:disable RSpec/AnyInstance
      expect(campus.geopoint).to be_nil
      expect(campus.uk_geopoint).to be_nil
    end
  end
end
