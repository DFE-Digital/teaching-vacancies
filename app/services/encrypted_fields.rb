# Shared by the backfill and verification, which are temporary. They bring the `<field>_plaintext`
# copies of Lockbox encrypted attributes in step for rows saved before the save trigger existed
# (documentation/adr/0017_stop_encrypting_individual_database_fields.md).
module EncryptedFields
  # An explicit list, one model per table, rather than finding them: three models share the
  # `employments` table and `JobApplication` has subclasses, so finding them would visit the same
  # rows more than once. Employment can read all of its table because Lockbox derives the key from
  # the table name, not the model.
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

  # The model name arrives from the command line. Only constantize names from the list, so
  # nobody can make the task load an arbitrary constant.
  def self.models(name = nil)
    return MODEL_NAMES.map(&:constantize) if name.blank?
    raise ArgumentError, "Unknown model #{name}. Expected one of: #{MODEL_NAMES.join(', ')}" unless MODEL_NAMES.include?(name)

    [name.constantize]
  end

  # Loads only the columns we compare, in batches, because tables like job applications are large.
  def self.find_each_record(model, &)
    # If the migration has not run there are no copies to compare, and every row would look as if
    # it were already in step. Stop instead of reporting a clean run.
    unless model.plaintext_mirrored_fields.size == model.lockbox_attributes.size
      raise ArgumentError, "#{model.name} is missing plain text columns, has the migration run?"
    end

    columns = model.plaintext_mirrored_fields.flat_map { |field| [model.ciphertext_column(field), "#{field}_plaintext"] }

    model.unscoped.select(model.primary_key, *columns).find_each(batch_size: 500, &)
  end

  # The fields whose copy is wrong, as { "name" => what the copy should hold }. Reading the field
  # decrypts it, which is how the copy is compared with the encrypted value.
  # Compared strictly, so nil, false and "" count as different values.
  def self.stale_copies(model, record)
    model.plaintext_mirrored_fields.each_with_object({}) do |field, stale|
      expected = EncryptedFieldsPlaintextMirror.plaintext_value(record.public_send(field))
      stale[field] = expected unless record["#{field}_plaintext"] == expected
    end
  end
end
