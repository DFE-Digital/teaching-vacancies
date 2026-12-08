# Temporary, see documentation/adr/0017_stop_encrypting_individual_database_fields.md
namespace :encrypted_fields do
  desc "Copy encrypted values into the plain text columns, for one model or all of them"
  task :backfill, [:model] => :environment do |_task, args|
    results = EncryptedFields.models(args[:model]).map do |model|
      result = EncryptedFields::Backfill.new(model).call
      puts "#{result.model_name}: updated=#{result.updated} already_in_step=#{result.already_in_step} " \
           "changed_concurrently=#{result.changed_concurrently} failed=#{result.failed_ids.size}"
      puts "  could not decrypt ids: #{result.failed_ids.join(', ')}" if result.failed_ids.any?
      result
    end

    abort "Some records could not be backfilled" if results.any? { |result| result.failed_ids.any? }
  end

  desc "Check the plain text columns match the encrypted values, for one model or all of them"
  task :verify, [:model] => :environment do |_task, args|
    results = EncryptedFields.models(args[:model]).map do |model|
      result = EncryptedFields::Verification.new(model).call
      puts "#{result.model_name}: checked=#{result.checked} mismatched_fields=#{result.mismatches.size} " \
           "failed=#{result.failed_ids.size}"
      result.mismatches.each do |field, mismatch|
        puts "  #{field}: #{mismatch.total} mismatched, for example ids: #{mismatch.sample_ids.join(', ')}"
      end
      puts "  could not decrypt ids: #{result.failed_ids.join(', ')}" if result.failed_ids.any?
      result
    end

    abort "Verification failed" unless results.all?(&:success?)
  end
end
