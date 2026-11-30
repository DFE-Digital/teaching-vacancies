require "rails_helper"

RSpec.describe "Accessing the service data FE colleges with no accepted publisher terms and no vacancies" do
  context "when signed in as a support user" do
    let(:support_user) { create(:support_user, email: "test@contoso.com") }
    let!(:college_without_publishers) { create(:college, name: "College Without Publishers") }
    let!(:college_with_accepted_publisher) { create(:college, name: "College With Accepted Publisher") }
    let!(:college_with_unaccepted_publisher) { create(:college, name: "College With Unaccepted Publisher") }
    let!(:old_college) { create(:college, name: "Old College") }

    before do
      create(:college, :discarded, name: "Discarded College")
      create(:school, name: "A School")
      create(:publisher, accepted_terms_at: Time.current, organisations: [college_with_accepted_publisher])
      create(:publisher, accepted_terms_at: nil, organisations: [college_with_accepted_publisher])
      create(:publisher, accepted_terms_at: nil, organisations: [college_with_unaccepted_publisher])
      # update_column bypasses the ActionText `touch: true` callback that would otherwise reset this to now.
      old_college.update_column(:updated_at, 2.weeks.ago)
      sign_in(support_user, scope: :support_user)
    end

    after { sign_out(support_user) }

    it "lists eligible FE colleges with neither accepted publisher terms nor vacancies in alphabetical order" do
      get support_users_service_data_fe_colleges_without_publishers_path

      expect(response).to have_http_status(:success)
      expect(response).to render_template(:index)
      expect(response.body).to include("College Without Publishers")
      expect(response.body).to include("College With Unaccepted Publisher")
      expect(response.body).not_to include("College With Accepted Publisher")
      expect(response.body).not_to include("Discarded College")
      expect(response.body).not_to include("Old College")
      expect(response.body).not_to include("A School")
      expect(response.body).to match(/College With Unaccepted Publisher.*College Without Publishers/m)
    end

    it "explains the selection criteria and shows the count" do
      get support_users_service_data_fe_colleges_without_publishers_path

      expect(response.body).to include(I18n.t("support_users.service_data.fe_colleges_without_publishers.index.title"))
      expect(response.body).to include(I18n.t("support_users.service_data.fe_colleges_without_publishers.index.description"))
      expect(response.body).to include(I18n.t("support_users.service_data.fe_colleges_without_publishers.index.count", count: 2))
    end

    [
      ["draft", :draft_vacancy, [], {}],
      ["scheduled", :vacancy, [:future_publish], {}],
      ["live", :vacancy, [:live], {}],
      ["expired", :vacancy, [:expired], {}],
      ["soft-deleted", :vacancy, [], { discarded_at: Time.current }],
      ["ATS API", :external_vacancy, [], { external_source: nil }],
      ["external feed", :external_vacancy, [], { publisher_ats_api_client: nil }],
    ].each do |description, factory, traits, attributes|
      context "when a college has a #{description} vacancy but no accepted publisher terms" do
        before do
          create(factory, *traits, **attributes,
                 publisher: college_with_unaccepted_publisher.publishers.first,
                 organisations: [college_with_unaccepted_publisher])
        end

        it "excludes the college with the vacancy" do
          get support_users_service_data_fe_colleges_without_publishers_path

          expect(response.body).not_to include(college_with_unaccepted_publisher.name)
          expect(response.body).to include(college_without_publishers.name)
        end
      end
    end

    it "does not attribute a publisher's vacancy to their other colleges" do
      create(:draft_vacancy, publisher: college_with_unaccepted_publisher.publishers.first,
                             organisations: [college_with_accepted_publisher])

      get support_users_service_data_fe_colleges_without_publishers_path

      expect(response.body).to include(college_with_unaccepted_publisher.name)
    end

    it "keeps colleges with vacancies excluded after a terms reset but lists those with no vacancies" do
      publisher = college_with_unaccepted_publisher.publishers.first
      publisher.update!(accepted_terms_at: Time.current)
      create(:vacancy, publisher: publisher,
                       organisations: [college_with_unaccepted_publisher])
      get support_users_service_data_fe_colleges_without_publishers_path

      expect(response.body).not_to include(college_with_accepted_publisher.name, college_with_unaccepted_publisher.name)

      Publisher.update_all(accepted_terms_at: nil)
      get support_users_service_data_fe_colleges_without_publishers_path

      expect(response.body).to include(college_with_accepted_publisher.name)
      expect(response.body).not_to include(college_with_unaccepted_publisher.name)
    end

    it "lists a college again when its only vacancy is a permanently deleted draft" do
      vacancy = create(:draft_vacancy, publisher: college_with_unaccepted_publisher.publishers.first,
                                       organisations: [college_with_unaccepted_publisher])
      get support_users_service_data_fe_colleges_without_publishers_path

      expect(response.body).not_to include(college_with_unaccepted_publisher.name)

      vacancy.trash!
      get support_users_service_data_fe_colleges_without_publishers_path

      expect(response.body).to include(college_with_unaccepted_publisher.name)
    end

    context "when every eligible FE college has accepted publisher terms or vacancies" do
      before do
        create(:vacancy, publisher: college_with_unaccepted_publisher.publishers.first,
                         organisations: [college_without_publishers, college_with_unaccepted_publisher])
      end

      it "shows an empty state" do
        get support_users_service_data_fe_colleges_without_publishers_path

        expect(response.body).to include(I18n.t("support_users.service_data.fe_colleges_without_publishers.index.no_results"))
      end
    end
  end

  context "when not signed in" do
    it "cannot access the page" do
      get support_users_service_data_fe_colleges_without_publishers_path

      expect(response).to redirect_to(new_support_user_session_path(redirected: true))
    end
  end

  context "when signed in as a publisher" do
    let(:publisher) { create(:publisher) }

    before { sign_in(publisher, scope: :publisher) }
    after { sign_out(publisher) }

    it "cannot access the page" do
      get support_users_service_data_fe_colleges_without_publishers_path

      expect(response).to redirect_to(new_support_user_session_path(redirected: true))
    end
  end

  context "when signed in as a jobseeker" do
    let(:jobseeker) { create(:jobseeker) }

    before { sign_in(jobseeker, scope: :jobseeker) }
    after { sign_out(jobseeker) }

    it "cannot access the page" do
      get support_users_service_data_fe_colleges_without_publishers_path

      expect(response).to redirect_to(new_support_user_session_path(redirected: true))
    end
  end
end
