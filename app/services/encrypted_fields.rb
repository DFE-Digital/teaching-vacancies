# Shared by the temporary services that copy Lockbox encrypted attributes into plain text columns
# (documentation/adr/0017_stop_encrypting_individual_database_fields.md).
module EncryptedFields
  # One model per table. Employment reads every row of `employments`, whichever model wrote it,
  # as Lockbox derives the key from the table name.
  MODEL_NAMES = %w[
    Employment
    JobApplication
    JobReference
    Jobseeker
    JobseekerProfile
    PersonalDetails
    Publisher
    Qualification
    Referee
    SelfDisclosure
  ].freeze

  def self.models(name = nil)
    return MODEL_NAMES.map(&:constantize) if name.blank?
    raise ArgumentError, "Unknown model #{name}. Expected one of: #{MODEL_NAMES.join(', ')}" unless MODEL_NAMES.include?(name)

    [name.constantize]
  end

  def self.ciphertext_column(model, field)
    model.lockbox_attributes.fetch(field.to_sym).fetch(:encrypted_attribute)
  end

  # What the plain text column should hold. Postgres text can't store null bytes, which the
  # base64 ciphertext can.
  def self.plaintext_value(value)
    value.is_a?(String) ? value.delete("\u0000") : value
  end

  # Loads only the columns needed to compare the encrypted and plain text values
  def self.records(model)
    columns = model.plaintext_mirrored_fields.flat_map { |field| [ciphertext_column(model, field), "#{field}_plaintext"] }

    model.unscoped.select(model.primary_key, *columns)
  end

  def self.find_each_record(model, &)
    records(model).find_each(batch_size: 500, &)
  end
end
