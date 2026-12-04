require "rails_helper"

RSpec.describe Publishers::JobListing::CollegeJobLocationForm, type: :model do
  let(:college) { create(:college) }
  let(:publisher) { create(:publisher, organisations: [college]) }
  let(:campus) { create(:campus, organisation: college) }
  let(:new_campus_params) do
    { new_campus_name: "Riverside campus", new_campus_address_line1: "10 Campus Road", new_campus_town: "Brighton", new_campus_postcode: "BN1 1AA" }
  end

  delegate :location_id, to: :described_class

  describe ".load_from_model" do
    let(:vacancy) { create(:vacancy, organisations: [college], campuses: [campus]) }

    it "ticks the main sites and campuses of the vacancy" do
      form = described_class.load_from_model(vacancy, current_publisher: publisher)
      expect(form.location_ids).to contain_exactly(location_id(:organisation, college.id), location_id(:campus, campus.id))
    end

    it "allows no organisations without a publisher" do
      expect(described_class.load_from_model(vacancy, current_publisher: nil).college_ids).to be_empty
    end
  end

  describe ".load_from_params" do
    subject(:form) { described_class.load_from_params({ location_ids: location_ids }, nil, current_publisher: publisher) }

    let(:other_campus) { create(:campus) }
    let(:discarded_campus) { create(:campus, organisation: college).tap(&:discard) }
    let(:location_ids) do
      [location_id(:campus, campus.id),
       location_id(:campus, other_campus.id),
       location_id(:campus, discarded_campus.id),
       location_id(:organisation, college.id),
       location_id(:organisation, other_campus.organisation_id),
       "new_campus",
       "rubbish"]
    end

    it "keeps only the publisher's organisations, kept campuses and a new campus" do
      expect(form.location_ids).to contain_exactly(location_id(:campus, campus.id), location_id(:organisation, college.id), "new_campus")
    end
  end

  describe "validations" do
    subject(:form) { described_class.load_from_params(params, nil, current_publisher: publisher) }

    context "when nothing is selected" do
      let(:params) { {} }

      it "asks for a location" do
        expect(form).not_to be_valid
        expect(form.errors.of_kind?(:location_ids, :blank)).to be(true)
      end
    end

    context "when adding an address without its details" do
      let(:params) { { location_ids: %w[new_campus] } }

      it "asks for the required address fields" do
        expect(form).not_to be_valid
        expect(form.errors.attribute_names).to contain_exactly(:new_campus_name, :new_campus_address_line1, :new_campus_town, :new_campus_postcode)
      end
    end

    context "when the publisher has several colleges and adds an address" do
      let(:publisher) { create(:publisher, organisations: [trust]) }
      let(:trust) { create(:trust, schools: [college, create(:college)]) }
      let(:params) { new_campus_params.merge(location_ids: %w[new_campus]) }

      it "asks which college the address belongs to" do
        expect(form).not_to be_valid
        expect(form.errors.attribute_names).to eq([:new_campus_organisation_id])
      end

      it "is valid once a college is chosen" do
        form.new_campus_organisation_id = college.id
        expect(form).to be_valid
      end
    end

    context "when a publisher of several colleges lists a job for one of them" do
      subject(:form) { described_class.load_from_params(new_campus_params.merge(location_ids: %w[new_campus]), vacancy, current_publisher: publisher) }

      let(:publisher) { create(:publisher, organisations: [college, create(:college)]) }
      let(:vacancy) { build_stubbed(:draft_vacancy, publisher_organisation: college) }

      it "adds the address to that college without asking which one" do
        expect(form).to be_valid
        expect(form.new_campus_organisation_id).to eq(college.id)
      end
    end
  end

  describe "#params_to_save" do
    subject(:params_to_save) { described_class.load_from_params(params, nil, current_publisher: publisher).params_to_save }

    context "when choosing a saved campus only" do
      let(:params) { { location_ids: [location_id(:campus, campus.id)] } }

      it "links the campus and its college without the main site" do
        expect(params_to_save).to include(organisations: [college], campuses: [campus], main_site_organisation_ids: [], job_address_line1: nil)
      end
    end

    context "when adding a new address" do
      let(:params) { new_campus_params.merge(location_ids: [location_id(:organisation, college.id), "new_campus"]) }

      it "saves the address as a campus of the college" do
        expect { params_to_save }.to change(college.campuses, :count).by(1)
        expect(params_to_save[:campuses].map(&:name)).to eq(["Riverside campus"])
        expect(params_to_save[:main_site_organisation_ids]).to eq([college.id])
      end
    end
  end
end
