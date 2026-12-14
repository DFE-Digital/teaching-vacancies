# Temporary, see documentation/adr/0017_stop_encrypting_individual_database_fields.md
#
# Both tasks take an optional model, so a big rollout can go one table at a time:
#   rails "encrypted_fields:backfill[Publisher]"
namespace :encrypted_fields do
  desc "Copy encrypted values into the plain text columns, for one model or all of them"
  task :backfill, [:model] => :environment do |_task, args|
    results = EncryptedFields.models(args[:model]).map do |model|
      EncryptedFields::Backfill.new(model).call.tap { |result| puts result.report }
    end

    # Fail, rather than finish quietly, so nobody assumes a partial run was complete
    abort "Some records were not backfilled, run it again" unless results.all?(&:success?)
  end

  desc "Check the plain text columns match the encrypted values, for one model or all of them"
  task :verify, [:model] => :environment do |_task, args|
    results = EncryptedFields.models(args[:model]).map do |model|
      EncryptedFields::Verification.new(model).call.tap { |result| puts result.report }
    end

    abort "Verification failed" unless results.all?(&:success?)
  end
end
