require "rails_helper"

RSpec.describe EncryptedFields::Verification do
  subject(:result) { described_class.new(Referee).call }

  let!(:referee) { create(:referee, name: "Alex Example", phone_number: "") }

  it "succeeds when the copies match" do
    expect(result).to have_attributes(checked: 1, mismatches: {}, failed_ids: [])
    expect(result).to be_success
  end

  it "reports mismatched fields by id, without their values" do
    referee.update_columns(name_plaintext: "stale")
    # nil is not the same as an empty string
    Referee.where(id: referee.id).update_all(phone_number_plaintext: nil)

    expect(result).not_to be_success
    expect(result.mismatches.keys).to contain_exactly("name", "phone_number")
    expect(result.mismatches["name"]).to have_attributes(total: 1, sample_ids: [referee.id])
    expect(result.to_h.to_s).not_to include("Alex Example", "stale")
  end

  it "only keeps a sample of ids" do
    stub_const("#{described_class}::SAMPLE_SIZE", 1)
    create(:referee)
    Referee.update_all(name_plaintext: nil)

    expect(result.mismatches["name"]).to have_attributes(total: 2, sample_ids: have_attributes(size: 1))
  end

  it "reports records it cannot decrypt" do
    Referee.where(id: referee.id).update_all(name_ciphertext: referee.name_ciphertext.reverse)

    expect(result.failed_ids).to eq([referee.id])
    expect(result).not_to be_success
  end
end
