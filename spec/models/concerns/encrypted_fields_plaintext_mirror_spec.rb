require "rails_helper"

RSpec.describe EncryptedFieldsPlaintextMirror do
  let(:referee) { create(:referee, name: "Alex Example") }

  it "copies a value when a record is created and updated" do
    expect(referee.reload.name_plaintext).to eq("Alex Example")

    referee.update!(name: "Sam Example")

    expect(referee.reload).to have_attributes(name: "Sam Example", name_plaintext: "Sam Example")
  end

  it "clears the copy when the value is cleared" do
    referee.update!(phone_number: "01234 567890")
    referee.update!(phone_number: nil)

    expect(referee.reload.phone_number_plaintext).to be_nil
  end

  it "copies a value changed in place" do
    referee.reload.name << " Jr"
    referee.save!

    expect(referee.reload.name_plaintext).to eq("Alex Example Jr")
  end

  it "keeps dates as dates" do
    reference = create(:job_reference, reference_request: create(:reference_request), employment_start_date: Date.new(2020, 2, 29))

    expect(reference.reload.employment_start_date_plaintext).to eq(Date.new(2020, 2, 29))
  end

  it "keeps false as false and an empty string as an empty string" do
    disclosure = create(:self_disclosure, self_disclosure_request: create(:self_disclosure_request),
                                          has_unspent_convictions: false, address_line_2: "")

    expect(disclosure.reload).to have_attributes(has_unspent_convictions_plaintext: false, address_line_2_plaintext: "")
  end

  it "copies a value set by an earlier save callback" do
    job_application = create(:job_application, is_support_needed: true, support_needed_details: "Step free access")

    job_application.update!(is_support_needed: false)

    expect(job_application.reload.support_needed_details_plaintext).to eq("")
  end

  it "copies values for every model that encrypts columns of the employments table" do
    records = [
      create(:employment, job_application: create(:job_application)),
      create(:profile_employment),
      ProfileEmploymentGap.create!(attributes_for(:profile_employment).merge(jobseeker_profile: create(:jobseeker_profile))),
    ]

    records.each do |record|
      expect(record.reload.organisation_plaintext).to eq(record.organisation)
    end
  end

  it "does not stop the models without encrypted columns on that table from saving" do
    job_application = create(:job_application)

    [EmploymentBreak, EducationGap].each do |model|
      record = model.new(job_application: job_application, started_on: 2.years.ago, ended_on: 1.year.ago, reason_for_break: "Travel")
      record.employment_type = model == EducationGap ? :education_gap : :break

      expect(record.save).to be(true)
    end
  end

  it "leaves the copies of fields that are not being saved to the backfill" do
    referee.update_columns(name_plaintext: nil)

    referee.reload.update!(relationship: "Mentor")

    expect(referee.reload.name_plaintext).to be_nil
  end

  it "does not let a stale instance overwrite a newer copy when saving something else" do
    referee.update_columns(name_plaintext: nil)
    stale = Referee.find(referee.id)

    Referee.find(referee.id).update!(name: "Sam Example")
    stale.update!(relationship: "Mentor")

    expect(referee.reload).to have_attributes(name: "Sam Example", name_plaintext: "Sam Example")
  end

  it "writes both values when a stale instance sets a field back to what it loaded" do
    stale = Referee.find(referee.id)

    Referee.find(referee.id).update!(name: "Sam Example")
    stale.update!(name: "Alex Example")

    expect(referee.reload).to have_attributes(name: "Alex Example", name_plaintext: "Alex Example")
  end

  it "does not turn a save without changes into an update" do
    referee.update_columns(name_plaintext: nil)

    expect { referee.reload.save! }.not_to(change { referee.reload.updated_at })
  end

  it "can save a record loaded without the encrypted columns" do
    partial = Referee.select(:id, :job_application_id, :relationship, :updated_at).find(referee.id)

    expect { partial.update!(relationship: "Mentor") }.not_to(change { referee.reload.name_plaintext })
  end

  it "saves a value with a null byte, leaving it out of the copy only" do
    referee.update!(name: "Alex\u0000Example")

    expect(referee.reload).to have_attributes(name: "Alex\u0000Example", name_plaintext: "AlexExample")
  end

  it "leaves the plain text columns out of serialised records" do
    records = [referee.reload, create(:jobseeker), create(:job_application)]

    records.each do |record|
      expect(record.as_json.keys.grep(/_plaintext/)).to be_empty
      expect(record.serializable_hash(except: :id).keys.grep(/_plaintext|\Aid\z/)).to be_empty
    end
  end

  it "does not send the plain text columns to DfE Analytics" do
    attributes = DfE::Analytics.extract_model_attributes(referee)

    expect(attributes.values.flat_map(&:keys).grep(/_plaintext/)).to be_empty
  end

  it "has every plain text column in the analytics configuration" do
    Rails.application.eager_load!

    expect { DfE::Analytics::Fields.check! }.not_to raise_error
  end

  describe "filtering" do
    let(:columns) { EncryptedFields.models.flat_map { |model| model.column_names.grep(/_plaintext\z/) }.uniq }
    let(:values) { columns.index_with("value") }

    def readable(filtered)
      filtered.select { |_, value| value == "value" }.keys
    end

    it "filters the plain text columns from logs" do
      filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)

      # the declaration flag is deliberately left readable
      expect(readable(filter.filter(values))).to eq(%w[true_and_complete_plaintext])
    end

    # Sentry uses a shorter list than the logs, so check what it actually sends
    it "filters the plain text columns from Sentry events" do
      event = Struct.new(:extra, :tags, :request, :fingerprint, :user, :contexts).new(values)

      expect(readable(Sentry.configuration.before_send.call(event, nil).extra)).to eq(%w[true_and_complete_plaintext])
    end
  end

  it "is included in every model with encrypted attributes" do
    Rails.application.eager_load!
    encrypting = ApplicationRecord.descendants.select { |model| model.respond_to?(:lockbox_attributes) }

    expect(encrypting).not_to be_empty
    expect(encrypting.reject { |model| model.include?(described_class) }).to be_empty
  end

  it "has a plain text column for every encrypted attribute" do
    EncryptedFields.models.each do |model|
      expect(model.plaintext_mirrored_fields).to eq(model.lockbox_attributes.keys.map(&:to_s))
    end
  end
end
