# Temporary. We are moving away from Lockbox field encryption (ADR 0017) because Airbyte cannot
# read encrypted columns. Until then, every encrypted field also gets a plain text copy in
# `<field>_plaintext`, and this concern keeps the two in step each time a record is saved.
#
# The encrypted attribute stays the source of truth and nothing reads the copies yet.
# Remove this once the models stop using Lockbox.
#
# Include it AFTER any `before_save` that changes an encrypted attribute. Callbacks run in the
# order they are declared, so one declared later would change the field after we have copied it,
# leaving the copy out of date.
module EncryptedFieldsPlaintextMirror
  extend ActiveSupport::Concern

  # Postgres text columns cannot hold a null byte, but the encrypted version can (it is stored as
  # base64). Without this, saving a value that contains one would start failing. We drop it from
  # the copy only, and the encrypted value keeps it.
  def self.plaintext_value(value)
    value.is_a?(String) ? value.delete("\u0000") : value
  end

  included do
    before_save :mirror_encrypted_fields_to_plaintext
  end

  class_methods do
    # Only fields that actually have a `_plaintext` column. Checking, rather than assuming, means
    # the app keeps working if the code is deployed before the migration has run.
    def plaintext_mirrored_fields
      lockbox_attributes.keys.map(&:to_s).select { |field| column_names.include?("#{field}_plaintext") }
    end

    # Lockbox stores the encrypted value in its own column, for example `name_ciphertext`. We look
    # at it to tell whether a save is writing the field.
    def ciphertext_column(field)
      lockbox_attributes.fetch(field.to_sym).fetch(:encrypted_attribute)
    end
  end

  private

  # We copy a field only when THIS save is writing it, not every field on every save.
  #
  # Why: a record loaded earlier can be out of date. Say one request changes a name to "Sam" and
  # saves. Another request still holds the old record with the name "Alex" and saves a different
  # field. If that second save also refreshed every copy, it would write "Alex" over "Sam" in the
  # plain text column, while the encrypted column still says "Sam".
  #
  # Records saved before this code existed have empty copies. The backfill fills those in, so
  # this method does not need to.
  def mirror_encrypted_fields_to_plaintext
    self.class.plaintext_mirrored_fields.each do |field|
      # A record loaded with `select(...)` may not include the encrypted column. Reading the
      # field then would raise an error, and there is nothing to copy, so skip it.
      next unless has_attribute?(field) && saving_encrypted_field?(field)

      # No `presence` or `||` here: false and "" are real values and must be copied as they are.
      self["#{field}_plaintext"] = EncryptedFieldsPlaintextMirror.plaintext_value(public_send(field))

      # Force the copy to be written even if it equals the value this record loaded. That value
      # may be out of date: another request may have changed the field, and this save puts it
      # back to what we loaded. Rails would see "no change" and skip the write, leaving the old
      # copy next to the new encrypted value.
      attribute_will_change!("#{field}_plaintext")
    end
  end

  # Is this save writing the field? Usually the field itself has changed. But sometimes it has
  # changed before its encrypted version has, so we check both:
  #   - the string was edited in place (`name << "x"`), or
  #   - it was set with `self[:name] = ...`, which Lockbox only encrypts later in the save
  #     (the app does this in `JobApplication#reset_support_needed_details`).
  def saving_encrypted_field?(field)
    will_save_change_to_attribute?(field) || will_save_change_to_attribute?(self.class.ciphertext_column(field))
  end
end
