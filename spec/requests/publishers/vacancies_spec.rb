require "rails_helper"

RSpec.describe "Publisher vacancies dashboard" do
  let(:publisher) { create(:publisher, accepted_terms_at: 1.day.ago) }
  let(:organisation) { create(:local_authority) }

  # rubocop:disable-next RSpec/AnyInstance
  before do
    allow_any_instance_of(Publishers::BaseController).to receive(:current_organisation).and_return(organisation)
    sign_in(publisher, scope: :publisher)
  end

  after { sign_out(publisher) }

  describe "GET #index" do
    context "when a local authority publisher has not chosen their schools" do
      it "redirects to choose schools" do
        get organisation_jobs_with_type_path

        expect(response).to redirect_to(new_publishers_publisher_preference_path)
      end
    end

    context "when a local authority publisher has chosen their schools" do
      before { create(:publisher_preference, publisher: publisher, organisation: organisation) }

      it "renders the dashboard" do
        get organisation_jobs_with_type_path

        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET job location step" do
    let(:vacancy) { create(:draft_vacancy, organisations: [organisation]) }

    context "when a local authority publisher has not chosen their schools" do
      it "redirects to choose schools" do
        get organisation_job_build_path(vacancy.id, :job_location)

        expect(response).to redirect_to(new_publishers_publisher_preference_path)
      end
    end
  end
end
