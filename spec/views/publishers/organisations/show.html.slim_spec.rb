require "rails_helper"

RSpec.describe "publishers/organisations/show" do
  before do
    assign :organisation, organisation
    allow(view).to receive_messages(current_organisation: organisation)
    render
  end

  context "with a school with capacity" do
    let(:organisation) { build_stubbed(:school, :with_school_capacity) }

    it "shows capacity" do
      expect(rendered).to have_text("pupils enrolled")
    end
  end
end
