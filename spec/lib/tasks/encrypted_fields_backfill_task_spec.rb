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
  # rubocop:enable RSpec/NamedSubject
end
