# Compares each decrypted value with its plain text copy. Results hold record ids and counts only,
# never field values.
class EncryptedFields::Verification
  SAMPLE_SIZE = 20

  Mismatch = Struct.new(:total, :sample_ids)

  Result = Struct.new(:model_name, :checked, :mismatches, :failed_ids) do
    def success?
      mismatches.empty? && failed_ids.empty?
    end
  end

  def initialize(model)
    @model = model
    @result = Result.new(model.name, 0, {}, [])
  end

  def call
    EncryptedFields.find_each_record(model) { |record| verify(record) }
    result
  end

  private

  attr_reader :model, :result

  def verify(record)
    result.checked += 1

    model.plaintext_mirrored_fields.each do |field|
      # strict equality: nil, false and "" are all different
      expected = EncryptedFieldsPlaintextMirror.plaintext_value(record.public_send(field))
      add_mismatch(field, record.id) unless expected == record["#{field}_plaintext"]
    end
  rescue Lockbox::DecryptionError
    result.failed_ids << record.id
  end

  def add_mismatch(field, id)
    mismatch = result.mismatches[field] ||= Mismatch.new(0, [])
    mismatch.total += 1
    mismatch.sample_ids << id if mismatch.sample_ids.size < SAMPLE_SIZE
  end
end
