# Temporary: keeps `<field>_plaintext` in step with each Lockbox encrypted attribute while we stop
# encrypting individual fields (documentation/adr/0017_stop_encrypting_individual_database_fields.md).
# The encrypted attribute remains the source of truth. Remove once the models stop using Lockbox.
#
# Include it after any `before_save` callback that changes an encrypted attribute.
module EncryptedFieldsPlaintextMirror
  extend ActiveSupport::Concern

  # What the plain text column should hold. Postgres text can't store null bytes, which the
  # base64 ciphertext can.
  def self.plaintext_value(value)
    value.is_a?(String) ? value.delete("\u0000") : value
  end

  included do
    before_save :mirror_encrypted_fields_to_plaintext
  end

  class_methods do
    def plaintext_mirrored_fields
      lockbox_attributes.keys.map(&:to_s).select { |field| column_names.include?("#{field}_plaintext") }
    end

    def ciphertext_column(field)
      lockbox_attributes.fetch(field.to_sym).fetch(:encrypted_attribute)
    end
  end

  private

  # Only copies the fields this save is writing. Copying others could overwrite a newer copy with
  # the value this instance loaded. Existing gaps are filled by the backfill.
  def mirror_encrypted_fields_to_plaintext
    self.class.plaintext_mirrored_fields.each do |field|
      # has_attribute? is false for records loaded without the ciphertext column
      next unless has_attribute?(field) && saving_encrypted_field?(field)

      # no presence or truthiness checks: false and "" must be copied as they are
      self["#{field}_plaintext"] = EncryptedFieldsPlaintextMirror.plaintext_value(public_send(field))
      # write it even if it matches what this instance loaded, which may be out of date
      attribute_will_change!("#{field}_plaintext")
    end
  end

  # The attribute changes without its ciphertext when mutated in place or set with `self[]=`
  def saving_encrypted_field?(field)
    will_save_change_to_attribute?(field) || will_save_change_to_attribute?(self.class.ciphertext_column(field))
  end
end
