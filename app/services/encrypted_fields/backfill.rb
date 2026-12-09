# Copies existing encrypted values into the plain text columns. Safe to run again, and it should be
# run again, followed by the verification, until neither finds anything to do.
#
# Writes with `update_all`, so there are no callbacks, `updated_at` doesn't change and nothing is
# sent to DfE Analytics. Results hold record ids and counts only, never field values.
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
    values = plaintext_values(record)

    if values.all? { |column, value| record[column] == value }
      result.already_in_step += 1
    elsif write(record, values).positive?
      result.updated += 1
    else
      # saved since we read it, so some of its copies may still be missing
      result.changed_concurrently += 1
    end
  rescue Lockbox::DecryptionError
    result.failed_ids << record.id
  end

  def plaintext_values(record)
    model.plaintext_mirrored_fields.to_h do |field|
      ["#{field}_plaintext", EncryptedFieldsPlaintextMirror.plaintext_value(record.public_send(field))]
    end
  end

  # Only writes if the ciphertext is still the one we decrypted
  def write(record, values)
    unchanged = model.plaintext_mirrored_fields.to_h do |field|
      column = model.ciphertext_column(field)
      [column, record[column]]
    end

    model.unscoped.where(unchanged.merge(model.primary_key => record.id)).update_all(values)
  end
end
