require "rails_helper"

RSpec.describe PersonalDetails do
  subject(:personal_details) { build(:personal_details) }

  it "requires an answer to the previous last name question" do
    personal_details.has_previous_names = nil

    expect(personal_details).not_to be_valid
  end

  context "when the jobseeker has used a different last name" do
    before { personal_details.has_previous_names = true }

    it { is_expected.to validate_presence_of(:previous_names) }
  end

  it "clears previous last names when the jobseeker answers no" do
    personal_details.assign_attributes(has_previous_names: false, previous_names: "Smith")
    personal_details.save!

    expect(personal_details.reload.previous_names).to be_nil
  end
end
