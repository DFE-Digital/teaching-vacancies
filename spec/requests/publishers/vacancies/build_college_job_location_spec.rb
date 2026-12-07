require "rails_helper"

RSpec.describe "Choosing where a college job is based" do
  let(:publisher) { create(:publisher, organisations: [organisation]) }
  let(:college) { create(:college, name: "Northgate College") }
  let(:organisation) { college }
  let(:vacancy) { create(:draft_vacancy, organisations: [college]) }

  before do
    sign_in(publisher, scope: :publisher)
    allow_any_instance_of(Publishers::BaseController).to receive(:current_organisation).and_return(organisation) # rubocop:disable RSpec/AnyInstance
  end

  after { sign_out(publisher) }

  it "redirects the old confirm job address step to the location step" do
    get organisation_job_build_path(vacancy.id, :confirm_job_address, back_to_review: "true")
    expect(response).to redirect_to(organisation_job_build_path(vacancy.id, :job_location, back_to_review: "true"))
  end

  it "lists the main site and saved campuses" do
    create(:campus, organisation: college, name: "Riverside campus")
    get organisation_job_build_path(vacancy.id, :job_location)

    expect(response.body).to include(I18n.t("publishers.vacancies.build.college_job_location.main_site", name: "Northgate College"))
    expect(response.body).to include("Riverside campus")
  end

  it "shows an error when no location is chosen" do
    patch organisation_job_build_path(vacancy.id, :job_location), params: { publishers_job_listing_college_job_location_form: { location_ids: [""] } }
    expect(response.body).to include(I18n.t("activemodel.errors.models.publishers/job_listing/college_job_location_form.attributes.location_ids.blank"))
  end

  context "when a trust has several colleges" do
    let(:organisation) { create(:trust, name: "Northgate Trust", schools: [college, create(:college, name: "Southgate College")]) }
    let(:vacancy) { create(:draft_vacancy, organisations: [college]) }

    it "groups the locations by organisation and asks which college a new address belongs to" do
      get organisation_job_build_path(vacancy.id, :job_location)

      expect(response.body).to include("Northgate Trust").and include("Southgate College")
      expect(response.body).to include(I18n.t("publishers.vacancies.build.college_job_location.new_campus_organisation"))
    end
  end

  context "when a local authority has a college in its preferences" do
    let(:organisation) { create(:local_authority, schools: [college]) }
    let(:vacancy) { create(:draft_vacancy, organisations: [college]) }

    before { create(:publisher_preference, publisher: publisher, organisation: organisation, schools: [college]) }

    it "shows the college locations" do
      get organisation_job_build_path(vacancy.id, :job_location)
      expect(response.body).to include(I18n.t("publishers.vacancies.build.college_job_location.heading"))
    end
  end
end
