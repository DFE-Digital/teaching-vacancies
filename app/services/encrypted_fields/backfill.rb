# Fills in the plain text copies of rows saved before the save trigger existed. Safe to run again,
# and it should be: run it, then the verification, until neither finds anything left to do.
#
# It writes with `update_all`, and only to the `_plaintext` columns. A normal save would run
# callbacks that change data, change `updated_at` and send a DfE Analytics update for every row.
# Results hold counts and record ids only, never field values.
class EncryptedFields::Backfill
  Result = Struct.new(:model_name, :updated, :already_in_step, :changed_concurrently, :failed_ids) do
    def success?
      changed_concurrently.zero? && failed_ids.empty?
    end

    def report
      lines = ["#{model_name}: updated=#{updated} already_in_step=#{already_in_step} " \
               "changed_concurrently=#{changed_concurrently} failed=#{failed_ids.size}"]
      lines << "  #{changed_concurrently} saved while this ran, run it again" if changed_concurrently.positive?
      lines << "  could not decrypt ids: #{failed_ids.join(', ')}" if failed_ids.any?
      lines.join("\n")
    end
  end

  def initialize(model)
    @model = model
    @result = Result.new(model.name, 0, 0, 0, [])
  end

  def call
    EncryptedFields.find_each_record(model) { |record| backfill(record) }
    result
  end

  private

  attr_reader :model, :result

  def backfill(record)
    stale = EncryptedFields.stale_copies(model, record)

    if stale.empty?
      result.already_in_step += 1
    elsif write(record, stale).positive?
      result.updated += 1
    else
      # Someone saved this row after we read it. That save only copied the fields it changed, so
      # others may still be missing. We don't retry: running the task again is simpler.
      result.changed_concurrently += 1
    end
  rescue Lockbox::DecryptionError
    result.failed_ids << record.id
  end

  # The WHERE also requires the ciphertext of each field we write to be unchanged since we read it.
  # If a user changed a field in the meantime, we would otherwise write the old value over the
  # newer copy their save made.
  def write(record, stale)
    copies = stale.transform_keys { |field| "#{field}_plaintext" }
    ciphertexts = stale.keys.map { |field| model.ciphertext_column(field) }

    model.unscoped.where(record.slice(model.primary_key, *ciphertexts)).update_all(copies)
  end
end
