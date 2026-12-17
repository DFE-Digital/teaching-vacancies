require "rails_helper"

RSpec.describe "publishers/organisations/show" do
  before do
    assign :organisation, organisation
    allow(view).to receive_messages(current_organisation: organisation)
    render
  end

  context "with a school with pupil counts" do
    let(:organisation) { build_stubbed(:school, number_of_pupils: 45) }

    it "shows capacity" do
      expect(rendered).to have_text("45 pupils enrolled")
    end
  end
end
