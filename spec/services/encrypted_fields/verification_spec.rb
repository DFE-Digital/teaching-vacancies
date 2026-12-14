require "rails_helper"

RSpec.describe EncryptedFields::Verification do
  subject(:result) { described_class.new(Referee).call }

  let!(:referee) { create(:referee, name: "Alex Example", phone_number: "") }

  it "succeeds when the copies match" do
    expect(result).to have_attributes(checked: 1, out_of_step: 0, failed_ids: [])
    expect(result).to be_success
  end

  it "reports records out of step by id, without their values" do
    referee.update_columns(name_plaintext: "stale")

    expect(result).to have_attributes(out_of_step: 1, sample_ids: [referee.id])
    expect(result).not_to be_success
    expect(result.report).to include(referee.id)
    expect(result.report).not_to include("Alex Example", "stale")
  end

  it "counts a missing copy of an empty string as out of step, as nil is not an empty string" do
    Referee.where(id: referee.id).update_all(phone_number_plaintext: nil)

    expect(result).to have_attributes(out_of_step: 1)
  end

  it "counts a record once however many fields are wrong, and only keeps a sample of ids" do
    stub_const("#{described_class}::SAMPLE_SIZE", 1)
    create(:referee)
    Referee.update_all(name_plaintext: nil, email_plaintext: nil)

    expect(result).to have_attributes(out_of_step: 2, sample_ids: have_attributes(size: 1))
  end

  it "reports records it cannot decrypt" do
    Referee.where(id: referee.id).update_all(name_ciphertext: referee.name_ciphertext.reverse)

    expect(result.failed_ids).to eq([referee.id])
    expect(result).not_to be_success
  end
end
