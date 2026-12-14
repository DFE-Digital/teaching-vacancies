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

  # Fixes the wrong copies of ONE record, and nothing else. For a referee whose name copy is
  # missing, this runs exactly one statement:
  #
  #   UPDATE references
  #   SET    name_plaintext = 'Alex'              -- only the copies that are wrong
  #   WHERE  id = 42                              -- only this record
  #   AND    name_ciphertext = '<as we read it>'  -- only if nobody has changed it since
  #
  # It is `update_all` so that no callbacks run, `updated_at` stays as it is and DfE Analytics
  # hears nothing. `update_all` does not skip anything else: it writes whatever it is given, which
  # is why it is given a hash built only from `_plaintext` column names.
  #
  # The last condition is what makes it safe to run while the service is live. If a user saved
  # this field after we read it, the ciphertext no longer matches, nothing is written, and the
  # caller counts the record as changed while we ran. We never overwrite a newer copy.
  #
  # Returns the number of rows written: 1, or 0 if the record changed (or was deleted).
  def write(record, stale)
    columns_to_set = stale.to_h { |field, value| ["#{field}_plaintext", value] }

    # What the WHERE must match: this record's id, plus the encrypted value of each field we are
    # about to fix, exactly as we read it a moment ago. For example:
    #   { "id" => 42, "name_ciphertext" => "abc..." }
    # If a user saves a new name in between, `name_ciphertext` changes, the WHERE matches no row
    # and nothing is written. Only the fields we are fixing are checked, so a save to an unrelated
    # field does not stop the backfill.
    record_as_we_read_it = { model.primary_key => record.id }
    stale.each_key do |field|
      ciphertext = model.ciphertext_column(field)
      record_as_we_read_it[ciphertext] = record[ciphertext]
    end

    model.unscoped.where(record_as_we_read_it).update_all(columns_to_set)
  end
end
