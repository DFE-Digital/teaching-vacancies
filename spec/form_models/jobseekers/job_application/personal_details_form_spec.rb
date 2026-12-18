require "rails_helper"

RSpec.describe Jobseekers::JobApplication::PersonalDetailsForm, type: :model do
  subject do
    described_class.new(personal_details_section_completed: true)
  end

  let(:valid_params) do
    {
      city: "city",
      postcode: "postcode",
      street_address: "address",
      country: "country",
      first_name: "Bob",
      last_name: "Bobbins",
      phone_number: "01234 12345678",
      email_address: "david@gmail.com",
      has_right_to_work_in_uk: "true",
      personal_details_section_completed: true,
      working_patterns: %w[part_time],
      working_pattern_details: "I will NOT work on Mondays.",
      has_ni_number: "yes",
      national_insurance_number: "DE 45 45 45 D",
      has_previous_names: "false",
    }
  end

  it { is_expected.to validate_presence_of(:street_address) }
  it { is_expected.to validate_presence_of(:postcode) }
  it { is_expected.to validate_presence_of(:city) }
  it { is_expected.to validate_presence_of(:country) }

  it { is_expected.to validate_presence_of(:first_name) }
  it { is_expected.to validate_presence_of(:last_name) }

  context "with national_insurance_number" do
    let(:form) do
      described_class.new(valid_params.merge(
                            has_ni_number: "yes", national_insurance_number: national_insurance_number,
                          ))
    end

    context "with valid NI number" do
      let(:national_insurance_number) { "AB 12 12 12 A" }

      it "is valid" do
        expect(form).to be_valid
      end
    end

    context "with invalid NI number" do
      let(:national_insurance_number) { "AB 12 12 12 A 12" }

      it "is not valid" do
        expect(form).not_to be_valid
        expect(form.errors.messages).to eq(national_insurance_number: ["Enter a National Insurance number in the correct format"])
      end
    end
  end

  context "without national_insurance_number" do
    let(:form) { described_class.new(valid_params.merge(has_ni_number: has_ni_number)) }

    context "without an NI number" do
      let(:has_ni_number) { "no" }

      it "is valid" do
        expect(form).to be_valid
      end
    end

    context "with an invalid entry" do
      let(:has_ni_number) { "" }

      it "is not valid" do
        expect(form).not_to be_valid
        expect(form.errors.messages).to eq(has_ni_number: ["Select yes if you have a National Insurance number"])
      end
    end
  end

  describe "previous last names" do
    let(:form) { described_class.new(valid_params.merge(has_previous_names:, previous_names:)) }
    let(:previous_names) { nil }

    context "when the question is not answered" do
      let(:has_previous_names) { "" }

      it "is not valid" do
        expect(form).not_to be_valid
        expect(form.errors.messages).to eq(has_previous_names: ["Select yes if you have used a different last name before"])
      end
    end

    context "when the jobseeker has used a different last name without giving it" do
      let(:has_previous_names) { "true" }

      it "is not valid" do
        expect(form).not_to be_valid
        expect(form.errors.messages).to eq(previous_names: ["Enter your previous last name or names"])
      end
    end

    context "when the jobseeker gives their previous last names" do
      let(:has_previous_names) { "true" }
      let(:previous_names) { "Smith, Jones" }

      it { expect(form).to be_valid }
    end
  end

  describe ".load_form" do
    it "answers yes for an application that only has previous names" do
      job_application = build_stubbed(:job_application, has_previous_names: nil, previous_names: "Smith")

      expect(described_class.load_form(job_application)[:has_previous_names]).to be(true)
    end

    it "leaves the question unanswered for an application without previous names" do
      job_application = build_stubbed(:job_application, has_previous_names: nil, previous_names: nil)

      expect(described_class.load_form(job_application)[:has_previous_names]).to be_nil
    end
  end

  describe "#working_pattern_details_does_not_exceed_maximum_words" do
    let(:form) do
      described_class.new(valid_params.merge(working_pattern_details: working_pattern_details))
    end

    context "when working_pattern_details is too long" do
      let(:working_pattern_details) { "word " * 51 }

      it "adds an error" do
        expect(form).not_to be_valid
        expect(form.errors.messages).to eq(working_pattern_details: ["Working pattern details must be 50 words or less"])
      end
    end

    context "when working_pattern_details is within the limit" do
      let(:working_pattern_details) { "word " * 49 }

      it "does not add an error" do
        expect(form).to be_valid
      end
    end
  end

  it { is_expected.to validate_presence_of(:email_address) }
  it { is_expected.to allow_value("david@gmail.com").for(:email_address) }
  it { is_expected.not_to allow_value("david at example.com").for(:email_address) }

  it { is_expected.to validate_presence_of(:phone_number) }
  it { is_expected.to allow_value("01234 12345678").for(:phone_number) }
  it { is_expected.not_to allow_value("01234 123456789").for(:phone_number) }

  it { is_expected.to validate_presence_of(:working_patterns) }
end
