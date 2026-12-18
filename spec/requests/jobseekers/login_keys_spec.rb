require "rails_helper"

RSpec.describe "Jobseeker login keys" do
  let(:jobseeker) { create(:jobseeker) }

  before { allow(AuthenticationFallbackForJobseekers).to receive(:enabled?).and_return(true) }

  describe "GET #new" do
    context "when a jobseeker is signed in" do
      before { sign_in(jobseeker, scope: :jobseeker) }

      after { sign_out(jobseeker) }

      it "redirects to the account page" do
        expect(get(new_jobseekers_login_key_path)).to redirect_to(jobseekers_account_path)
      end
    end
  end
end
