require "rails_helper"

RSpec.describe "Publishers::Vacancies::ExpiredFeedbacksController" do
  describe "POST /organisation/jobs/:job_id/expired-feedback" do
    let(:valid_publisher) { create(:publisher, :with_organisation) }
    let(:invalid_publisher) { create(:publisher, :with_organisation) }
    let(:vacancy) { create(:vacancy, publisher: valid_publisher) }
    let(:valid_params) do
      {
        publishers_job_listing_expired_feedback_form: {
          hired_status: "hired_other_free",
          listed_elsewhere: "listed_dont_know",
        },
      }
    end

    context "when making a request without a signed id" do
      let(:job_id) { vacancy.id.to_s } # use unsigned ID to force fallback

      context  "when a hiring staff user is logged in" do
        before do
          sign_in(valid_publisher, scope: :publisher)
          # rubocop:disable RSpec/AnyInstance
          allow_any_instance_of(Publishers::BaseController).to receive(:current_organisation).and_return(vacancy.organisations.first)
          # rubocop:enable RSpec/AnyInstance
        end

        after { sign_out(valid_publisher) }

        it "finds the vacancy via fallback and updates it" do
          expect {
            post "/organisation/jobs/#{job_id}/expired-feedback", params: valid_params
          }.to change { vacancy.reload.attributes.slice("hired_status", "listed_elsewhere") }
           .from({ "hired_status" => nil, "listed_elsewhere" => nil })
           .to({ "hired_status" => "hired_other_free", "listed_elsewhere" => "listed_dont_know" })

          expect(response).to redirect_to(submitted_organisation_job_expired_feedback_path)
        end

        it "does not update another organisation's vacancy" do
          other_vacancy = create(:vacancy)

          expect {
            post "/organisation/jobs/#{other_vacancy.id}/expired-feedback", params: valid_params
          }.to raise_error(ActiveRecord::RecordNotFound)
          expect(other_vacancy.reload.hired_status).to be_nil
        end
      end

      context "when a hiring staff user is not logged in" do
        # Do not stub authenticate_scope! so that Devise authentication is enforced
        it "does not update vacancy and redirects to the login page" do
          expect {
            post "/organisation/jobs/#{job_id}/expired-feedback", params: valid_params
          }.not_to(change { vacancy.reload.attributes.slice("hired_status", "listed_elsewhere") })

          expect(response).to redirect_to(new_publisher_session_path(redirected: true))
        end
      end
    end
  end
end
