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

  it "does not change updated_at or send anything to DfE Analytics", :dfe_analytics do
    # a normal update is sent, so the expectation below can fail
    expect { referee.reload.update!(relationship: "Mentor") }.to have_enqueued_job(DfE::Analytics::SendEvents)
    blank_copies(referee)

    expect { expect { result }.not_to have_enqueued_job(DfE::Analytics::SendEvents) }.not_to(change { referee.reload.updated_at })
  end

  it "does not overwrite a record saved since it was read" do
    allow(EncryptedFields).to receive(:find_each_record).and_wrap_original do |original, *args, &block|
      original.call(*args) do |record|
        Referee.find(record.id).update!(name: "Sam Example")
        block.call(record)
      end
    end

    expect(result).to have_attributes(updated: 0, changed_concurrently: 1)
    expect(referee.reload.name_plaintext).to eq("Sam Example")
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

  EncryptedFields::MODEL_NAMES.each do |name|
    context "with the #{name} table" do
      let(:model) { name.constantize }

      it "can read it" do
        expect { result }.not_to raise_error
      end
    end
  end
end
