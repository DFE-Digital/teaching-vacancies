require "rails_helper"

RSpec.describe "Publisher Your account page" do
  let(:publisher) { create(:publisher, accepted_terms_at: 1.day.ago) }
  let(:organisation) { create(:school, :with_image) }

  # rubocop:disable-next RSpec/AnyInstance
  before do
    allow_any_instance_of(Publishers::BaseController).to receive(:current_organisation).and_return(organisation)
    sign_in(publisher, scope: :publisher)
  end

  after { sign_out(publisher) }

  describe "GET #show" do
    it "renders the account page" do
      get publishers_account_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("publishers.your_accounts.show.page_title"))
    end

    context "when the organisation profile is incomplete" do
      let(:organisation) { create(:school, :profile_incomplete) }

      it "renders the account page" do
        get publishers_account_path

        expect(response).to have_http_status(:ok)
      end
    end

    context "when a local authority publisher has not chosen their schools" do
      let(:organisation) { create(:local_authority) }

      it "redirects to choose schools" do
        get publishers_account_path

        expect(response).to redirect_to(new_publishers_publisher_preference_path)
      end
    end
  end

  describe "GET publisher root after signing in" do
    it "renders the account page" do
      get publisher_root_path

      expect(response).to have_http_status(:ok)
    end

    context "when the organisation profile is incomplete" do
      let(:organisation) { create(:school, :profile_incomplete) }

      it "redirects to complete the profile" do
        get publisher_root_path

        expect(response).to redirect_to(publishers_organisation_profile_incomplete_path(organisation))
      end
    end

    context "when the publisher works for a local authority" do
      let(:organisation) { create(:local_authority) }

      it "redirects to choose schools when they have no preference" do
        get publisher_root_path

        expect(response).to redirect_to(new_publishers_publisher_preference_path)
      end

      it "renders the account page when they have a preference" do
        create(:publisher_preference, publisher: publisher, organisation: organisation)

        get publisher_root_path

        expect(response).to have_http_status(:ok)
      end
    end
  end
end
