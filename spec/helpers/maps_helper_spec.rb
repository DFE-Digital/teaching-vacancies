require "rails_helper"

RSpec.describe MapsHelper do
  let(:college) { create(:college, geopoint: "POINT(1 2)") }
  let(:campus) { create(:campus, organisation: college, geopoint: "POINT(3 4)") }

  describe "#vacancy_organisations_map_markers" do
    let(:vacancy) { create(:vacancy, organisations: [college], campuses: [campus], main_site_organisation_ids: []) }

    it "has a marker for each campus but not the unused main site" do
      expect(helper.vacancy_organisations_map_markers(vacancy)).to contain_exactly(
        hash_including(id: vacancy.id, parent_id: college.id, campus_id: campus.id),
      )
    end
  end

  describe "#organisation_map_marker" do
    before do
      campus
      create(:campus, organisation: college).discard
    end

    it "has a marker for the main site and each kept campus" do
      expect(helper.organisation_map_marker(college)).to contain_exactly(
        { parent_id: college.id, geopoint: RGeo::GeoJSON.encode(college.geopoint).to_json },
        hash_including(parent_id: college.id, campus_id: campus.id),
      )
    end
  end

  context "when a campus has no geopoint" do
    before { campus.update_column(:geopoint, nil) }

    it "leaves the geopoint out of its marker" do
      expect(helper.organisation_map_marker(college)).to include({ parent_id: college.id, campus_id: campus.id })
    end
  end
end
