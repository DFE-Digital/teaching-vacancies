require "rails_helper"

RSpec.describe "Managing college campuses" do
  let(:publisher) { create(:publisher, organisations: [organisation]) }
  let(:organisation) { create(:college) }
  let(:campus) { create(:campus, organisation: organisation, name: "Riverside campus") }
  let(:profile_path) { publishers_organisation_path(organisation, anchor: "campuses") }
  let(:campus_params) { { campus: { name: "Hilltop campus", address_line1: "1 Hill Road", town: "Leeds", postcode: "LS1 1AA" } } }

  before do
    sign_in(publisher, scope: :publisher)
    allow_any_instance_of(ApplicationController).to receive(:current_organisation).and_return(organisation) # rubocop:disable RSpec/AnyInstance
  end

  after { sign_out(publisher) }

  it "shows the add and change pages" do
    get new_publishers_organisation_campus_path(organisation)
    expect(response.body).to include(I18n.t("publishers.organisations.campuses.new.title"))

    get edit_publishers_organisation_campus_path(organisation, campus)
    expect(response.body).to include(I18n.t("publishers.organisations.campuses.edit.title"))
  end

  it "adds a campus" do
    expect { post publishers_organisation_campuses_path(organisation), params: campus_params }.to change(organisation.campuses, :count).by(1)
    expect(response).to redirect_to(profile_path)
  end

  it "shows errors for an incomplete campus" do
    post publishers_organisation_campuses_path(organisation), params: { campus: { name: "" } }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("govuk-error-summary")
    expect(response.body).to include(I18n.t("activerecord.errors.models.campus.attributes.name.blank"))
  end

  it "changes a campus" do
    patch publishers_organisation_campus_path(organisation, campus), params: campus_params
    expect(response).to redirect_to(profile_path)
    expect(campus.reload.name).to eq("Hilltop campus")
  end

  it "shows errors when a change is invalid" do
    patch publishers_organisation_campus_path(organisation, campus), params: { campus: { postcode: "" } }
    expect(response.body).to include(I18n.t("activerecord.errors.models.campus.attributes.postcode.blank"))
    expect(campus.reload.postcode).to be_present
  end

  it "removes a campus after confirming" do
    get confirm_destroy_publishers_organisation_campus_path(organisation, campus)
    expect(response.body).to include(I18n.t("publishers.organisations.campuses.confirm_destroy.title", name: "Riverside campus"))

    delete publishers_organisation_campus_path(organisation, campus)
    expect(response).to redirect_to(profile_path)
    expect(campus.reload).to be_discarded
  end

  context "when the organisation is not a college" do
    let(:organisation) { create(:school) }

    it "redirects to the profile" do
      get new_publishers_organisation_campus_path(organisation)
      expect(response).to redirect_to(publishers_organisation_path(organisation))
    end
  end

  context "when a trust manages one of its colleges" do
    let(:college) { create(:college) }
    let(:organisation) { create(:trust, schools: [college]) }

    it "adds a campus to the college" do
      expect { post publishers_organisation_campuses_path(college), params: campus_params }.to change(college.campuses, :count).by(1)
    end
  end

  context "when the publisher can't manage the organisation" do
    let(:organisation) { create(:school) }

    it "is not found" do
      expect { get new_publishers_organisation_campus_path(create(:college)) }.to raise_error(ActiveRecord::RecordNotFound)
    end
  end
end
