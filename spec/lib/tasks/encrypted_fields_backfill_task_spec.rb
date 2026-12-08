require "rails_helper"

RSpec.describe "encrypted_fields:backfill" do
  let(:task_path) { "lib/tasks/encrypted_fields" }
  let(:arguments) { Rake::TaskArguments.new([:model], %w[Referee]) }
  let!(:referee) { create(:referee) }

  before { referee.update_columns(name_plaintext: nil) }

  # rubocop:disable RSpec/NamedSubject
  it "backfills the named model" do
    expect { subject.execute(arguments) }.to output(/Referee: updated=1/).to_stdout

    expect(referee.reload.name_plaintext).to eq(referee.name)
  end

  it "fails and lists the ids it could not decrypt" do
    Referee.where(id: referee.id).update_all(name_ciphertext: referee.name_ciphertext.reverse)

    expect { subject.execute(arguments) }
      .to raise_error(SystemExit)
      .and output(/could not decrypt ids: #{referee.id}/).to_stdout
      .and output(/could not be backfilled/).to_stderr
  end

  it "fails and lists the ids that kept changing" do
    result = EncryptedFields::Backfill::Result.new("Referee", 0, 0, [referee.id], [])
    allow(EncryptedFields::Backfill).to receive(:new).and_return(instance_double(EncryptedFields::Backfill, call: result))

    expect { subject.execute(arguments) }
      .to raise_error(SystemExit)
      .and output(/kept changing, run again, ids: #{referee.id}/).to_stdout
      .and output(/could not be backfilled/).to_stderr
  end
  # rubocop:enable RSpec/NamedSubject
end
