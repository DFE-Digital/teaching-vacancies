# Copies existing encrypted values into the plain text columns. Safe to run again.
#
# Writes with `update_all`, so there are no callbacks, `updated_at` doesn't change and nothing is
# sent to DfE Analytics. Results hold record ids and counts only, never field values.
class EncryptedFields::Backfill
  ATTEMPTS = 3

  Result = Struct.new(:model_name, :updated, :already_in_step, :changed_concurrently_ids, :failed_ids) do
    def success?
      changed_concurrently_ids.empty? && failed_ids.empty?
    end

    def report
      lines = ["#{model_name}: updated=#{updated} already_in_step=#{already_in_step} " \
               "changed_concurrently=#{changed_concurrently_ids.size} failed=#{failed_ids.size}"]
      lines << "  kept changing, run again, ids: #{changed_concurrently_ids.join(', ')}" if changed_concurrently_ids.any?
      lines << "  could not decrypt ids: #{failed_ids.join(', ')}" if failed_ids.any?
      lines.join("\n")
    end
  end

  def initialize(model)
    @model = model
    @result = Result.new(model.name, 0, 0, [], [])
  end

  def call
    EncryptedFields.find_each_record(model) { |record| backfill(record) }
    result
  end

  private

  attr_reader :model, :result

  # A write misses if the row was saved since we read it. That save only copied the fields it
  # changed, so read the row again and retry.
  def backfill(record)
    id = record.id

    ATTEMPTS.times do
      return if in_step_or_written?(record)

      record = EncryptedFields.records(model).find_by(model.primary_key => id)
      # deleted since we read it
      return unless record
    end

    result.changed_concurrently_ids << id
  rescue Lockbox::DecryptionError
    result.failed_ids << id
  end

  def in_step_or_written?(record)
    values = plaintext_values(record)

    if values.all? { |column, value| record[column] == value }
      result.already_in_step += 1
    elsif write(record, values).positive?
      result.updated += 1
    else
      false
    end
  end

  def plaintext_values(record)
    model.plaintext_mirrored_fields.to_h { |field| ["#{field}_plaintext", EncryptedFields.plaintext_value(record.public_send(field))] }
  end

  # Only writes if the ciphertext is still the one we decrypted
  def write(record, values)
    unchanged = model.plaintext_mirrored_fields.to_h do |field|
      column = EncryptedFields.ciphertext_column(model, field)
      [column, record[column]]
    end

    model.unscoped.where(unchanged.merge(model.primary_key => record.id)).update_all(values)
  end
end
