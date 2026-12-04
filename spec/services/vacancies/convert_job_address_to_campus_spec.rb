require "rails_helper"

RSpec.describe Vacancies::ConvertJobAddressToCampus do
  subject(:convert) { described_class.new(vacancy).call }

  let(:college) { create(:college) }
  let(:vacancy) do
    create(:vacancy, organisations: [college],
                     job_address_line1: "10 Campus Road", job_address_town: "Brighton", job_address_postcode: "BN1 1AA",
                     geolocation: GeoFactories::FACTORY_4326.point(-0.1, 50.8))
  end

  it "moves the job address onto a new campus of the college" do
    expect { convert }.to change(Campus, :count).by(1)

    campus = Campus.last
    expect(campus).to have_attributes(organisation: college, name: "10 Campus Road", address_line1: "10 Campus Road",
                                      town: "Brighton", postcode: "BN1 1AA")
    expect(campus.geopoint.lat).to eq(50.8)

    vacancy.reload
    expect(vacancy.campuses).to eq([campus])
    expect(vacancy.main_site_organisation_ids).to be_empty
    expect(vacancy.job_address_line1).to be_nil
  end

  it "reuses a saved campus with the same address" do
    campus = create(:campus, organisation: college, address_line1: "10 Campus Road", postcode: "BN1 1AA")

    expect { convert }.not_to change(Campus, :count)
    expect(vacancy.reload.campuses).to eq([campus])
  end

  it "doesn't link a campus the vacancy already has twice" do
    campus = create(:campus, organisation: college, address_line1: "10 Campus Road", postcode: "BN1 1AA")
    vacancy.campuses << campus

    convert
    expect(vacancy.reload.campuses).to eq([campus])
  end

  context "when the vacancy has no job address" do
    let(:vacancy) { create(:vacancy, organisations: [college]) }

    it { is_expected.to be(false) }
  end

  context "when the vacancy is not for a college" do
    let(:vacancy) { create(:vacancy, organisations: [create(:school)]).tap { |v| v.update_column(:job_address_line1, "10 Campus Road") } }

    it { is_expected.to be(false) }
  end

  context "when the address can't make a valid campus" do
    before { vacancy.update_column(:job_address_town, nil) }

    it "leaves the vacancy unchanged" do
      expect(convert).to be(false)
      expect(vacancy.reload.job_address_line1).to eq("10 Campus Road")
    end
  end

  context "when the vacancy has several locations" do
    before { vacancy.update_column(:geolocation, GeoFactories::FACTORY_4326.multi_point([GeoFactories::FACTORY_4326.point(-0.1, 50.8)])) }

    it "geocodes the campus instead of copying the location" do
      convert
      expect(Campus.last.geopoint.lat).to eq(Geocoder::DEFAULT_STUB_COORDINATES.first)
    end
  end
end
