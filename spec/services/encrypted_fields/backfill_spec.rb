require "rails_helper"

RSpec.describe EncryptedFields::Backfill do
  subject(:result) { described_class.new(model).call }

  let(:model) { Referee }
  let!(:referee) { create(:referee, name: "Alex Example", phone_number: "") }

  before { blank_copies(referee) }

  def blank_copies(record)
    record.class.where(id: record.id).update_all(record.class.plaintext_mirrored_fields.to_h { |field| ["#{field}_plaintext", nil] })
  end

  it "copies the decrypted values, keeping empty strings" do
    expect(result).to have_attributes(updated: 1, already_in_step: 0, failed_ids: [])
    expect(referee.reload).to have_attributes(name_plaintext: "Alex Example", phone_number_plaintext: "")
  end

  it "changes nothing when run again" do
    described_class.new(model).call

    expect(result).to have_attributes(updated: 0, already_in_step: 1)
  end

  it "changes nothing except the wrong copies of the records that need them" do
    described_class.new(model).call
    untouched = create(:referee)
    described_class.new(model).call
    Referee.where(id: referee.id).update_all(name_plaintext: nil)
    rows = -> { Referee.connection.select_all(Referee.unscoped.order(:id).to_sql).index_by { |row| row["id"] } }
    before = rows.call

    result
    after = rows.call

    expect(after[untouched.id]).to eq(before[untouched.id])
    changed_columns = after[referee.id].keys.reject { |column| after[referee.id][column] == before[referee.id][column] }
    expect(changed_columns).to eq(%w[name_plaintext])
    expect(after[referee.id]["name_plaintext"]).to eq("Alex Example")
  end

  it "does not change updated_at or send anything to DfE Analytics", :dfe_analytics do
    # a normal update is sent, so the expectation below can fail
    expect { referee.reload.update!(relationship: "Mentor") }.to have_enqueued_job(DfE::Analytics::SendEvents)
    blank_copies(referee)

    expect { expect { result }.not_to have_enqueued_job(DfE::Analytics::SendEvents) }.not_to(change { referee.reload.updated_at })
  end

  it "skips a record saved since it was read, and a second run finishes it" do
    allow(EncryptedFields).to receive(:find_each_record).and_wrap_original do |original, *args, &block|
      original.call(*args) do |record|
        Referee.find(record.id).update!(name: "Sam Example")
        block.call(record)
      end
    end

    expect(result).to have_attributes(updated: 0, changed_concurrently: 1)
    expect(result).not_to be_success
    expect(result.report).to include("run it again")
    expect(EncryptedFields::Verification.new(Referee).call).not_to be_success

    allow(EncryptedFields).to receive(:find_each_record).and_call_original

    expect(described_class.new(model).call).to have_attributes(updated: 1, changed_concurrently: 0)
    expect(EncryptedFields::Verification.new(Referee).call).to be_success
  end

  it "only writes the copies that are wrong, so a save to another field does not block it" do
    # every copy right, apart from the name
    described_class.new(model).call
    Referee.where(id: referee.id).update_all(name_plaintext: nil)
    allow(EncryptedFields).to receive(:find_each_record).and_wrap_original do |original, *args, &block|
      original.call(*args) do |record|
        Referee.find(record.id).update!(email: "new@contoso.com")
        block.call(record)
      end
    end

    expect(result).to have_attributes(updated: 1, changed_concurrently: 0)
    expect(referee.reload).to have_attributes(name_plaintext: "Alex Example", email_plaintext: "new@contoso.com")
  end

  it "removes null bytes from the copy, which verification accepts" do
    Referee.where(id: referee.id).update_all(name_ciphertext: Referee.generate_name_ciphertext("Alex\u0000Example"))

    expect(result).to have_attributes(updated: 1, failed_ids: [])
    expect(referee.reload).to have_attributes(name: "Alex\u0000Example", name_plaintext: "AlexExample")
    expect(EncryptedFields::Verification.new(Referee).call).to be_success
  end

  it "reports records it cannot decrypt and carries on" do
    other = create(:referee)
    blank_copies(other)
    Referee.where(id: referee.id).update_all(name_ciphertext: other.name_ciphertext.reverse)

    expect(result).to have_attributes(updated: 1, failed_ids: [referee.id])
    expect(other.reload.name_plaintext).to eq(other.name)
  end

  context "with rows written by the other models of the employments table" do
    let(:model) { Employment }
    let!(:records) do
      [
        create(:profile_employment),
        ProfileEmploymentGap.create!(attributes_for(:profile_employment).merge(jobseeker_profile: create(:jobseeker_profile))),
      ]
    end

    before { records.each { |record| blank_copies(record) } }

    it "decrypts and copies them" do
      expect(result).to have_attributes(updated: 2, failed_ids: [])
      records.each { |record| expect(record.reload.organisation_plaintext).to eq(record.organisation) }
    end
  end

  context "with dates and booleans" do
    let(:model) { SelfDisclosure }
    let!(:disclosure) do
      create(:self_disclosure, self_disclosure_request: create(:self_disclosure_request),
                               date_of_birth: Date.new(1990, 1, 31), is_barred: false)
    end

    before { blank_copies(disclosure) }

    it "keeps their types" do
      result

      expect(disclosure.reload).to have_attributes(date_of_birth_plaintext: Date.new(1990, 1, 31), is_barred_plaintext: false)
    end
  end

  {
    "Employment" => -> { create(:employment, job_application: create(:job_application)) },
    "JobApplication" => -> { create(:job_application) },
    "JobReference" => -> { create(:job_reference, reference_request: create(:reference_request), punctuality: "good") },
    "Jobseeker" => -> { create(:jobseeker, current_sign_in_ip: "192.0.2.1") },
    "JobseekerProfile" => -> { create(:jobseeker_profile, teacher_reference_number: "1234567") },
    "PersonalDetails" => -> { create(:personal_details) },
    "Publisher" => -> { create(:publisher) },
    "Qualification" => -> { create(:qualification, finished_studying_details: "Details", job_application: create(:job_application)) },
    "Referee" => -> { create(:referee) },
    "SelfDisclosure" => -> { create(:self_disclosure, self_disclosure_request: create(:self_disclosure_request)) },
  }.each do |name, factory|
    context "with the #{name} table" do
      let(:model) { name.constantize }

      before do
        instance_exec(&factory)
        model.unscoped.find_each { |record| blank_copies(record) }
      end

      it "backfills it so that it verifies" do
        expect(result.updated).to be_positive
        expect(result).to be_success
        expect(EncryptedFields::Verification.new(model).call).to be_success
      end
    end
  end
end
