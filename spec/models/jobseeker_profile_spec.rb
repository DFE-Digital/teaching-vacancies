require "rails_helper"

RSpec.describe JobseekerProfile, type: :model do
  context "with about_you context" do
    describe "about_you" do
      subject { build(:jobseeker_profile, about_you_richtext: about_you_content).save(context: :about_you) }

      context "with 1500 words" do
        let(:about_you_content) { Faker::Lorem.sentence(word_count: 1500) }

        it { is_expected.to be(true) }
      end

      context "with 1501 words" do
        let(:about_you_content) { Faker::Lorem.sentence(word_count: 1501) }

        it { is_expected.to be(false) }
      end

      context "when blank" do
        let(:about_you_content) { "" }

        it { is_expected.to be(false) }
      end
    end
  end

  describe ".prepare(jobseeker:)" do
    subject(:profile) { described_class.prepare(jobseeker:) }
    let(:jobseeker) { create(:jobseeker) }

    context "when a profile already exists for that jobseeker" do
      let!(:existing_profile) { create(:jobseeker_profile, jobseeker:) }

      it "returns the existing profile" do
        expect(profile).to eq(existing_profile)
      end
    end
  end

  describe "#save" do
    let(:profile) { create(:jobseeker_profile, is_statutory_induction_complete: is_statutory_induction_complete, statutory_induction_complete_details: "some info") }

    context "when statutory_induction_complete is true" do
      let(:is_statutory_induction_complete) { true }

      it "sets statutory_induction_complete_details to nil" do
        expect(profile.statutory_induction_complete_details).to be_nil
      end
    end

    context "when statutory_induction_complete is false" do
      let(:is_statutory_induction_complete) { false }

      it "does not modify statutory_induction_complete_details" do
        expect(profile.statutory_induction_complete_details).to eq "some info"
      end
    end
  end
end
