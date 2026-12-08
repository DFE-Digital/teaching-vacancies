# Copies existing encrypted values into the plain text columns. Safe to run again.
#
# Writes with `update_all`, so there are no callbacks, `updated_at` doesn't change and nothing is
# sent to DfE Analytics. Results hold record ids and counts only, never field values.
class EncryptedFields::Backfill
  Result = Struct.new(:model_name, :updated, :already_in_step, :changed_concurrently, :failed_ids)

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
    elsif write(record, values).zero?
      # saved since we read it, so the model has already copied the new values
      result.changed_concurrently += 1
    else
      result.updated += 1
    end
  rescue Lockbox::DecryptionError
    result.failed_ids << record.id
  end

  def plaintext_values(record)
    model.plaintext_mirrored_fields.to_h { |field| ["#{field}_plaintext", record.public_send(field)] }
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
