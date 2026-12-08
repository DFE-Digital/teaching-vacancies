# Temporary: keeps `<field>_plaintext` in step with each Lockbox encrypted attribute while we stop
# encrypting individual fields (documentation/adr/0017_stop_encrypting_individual_database_fields.md).
# The encrypted attribute remains the source of truth. Remove once the models stop using Lockbox.
#
# Include it after any `before_save` callback that changes an encrypted attribute.
module EncryptedFieldsPlaintextMirror
  extend ActiveSupport::Concern

  included do
    before_save :mirror_encrypted_fields_to_plaintext
  end

  class_methods do
    def plaintext_mirrored_fields
      lockbox_attributes.keys.map(&:to_s).select { |field| column_names.include?("#{field}_plaintext") }
    end
  end

  # Keeps the copies out of `as_json` and friends, as Lockbox does for the encrypted attributes
  def serializable_hash(options = nil)
    options = options.to_h
    copies = self.class.plaintext_mirrored_fields.map { |field| "#{field}_plaintext" }

    super(options.merge(except: Array(options[:except]) + copies))
  end

  private

  # Only copies the fields this save is writing. Copying others could overwrite a newer copy with
  # the value this instance loaded. Existing gaps are filled by the backfill.
  def mirror_encrypted_fields_to_plaintext
    self.class.plaintext_mirrored_fields.each do |field|
      # has_attribute? is false for records loaded without the ciphertext column
      next unless has_attribute?(field) && saving_encrypted_field?(field)

      # no presence or truthiness checks: false and "" must be copied as they are
      self["#{field}_plaintext"] = EncryptedFields.plaintext_value(public_send(field))
      # write it even if it matches what this instance loaded, which may be out of date
      attribute_will_change!("#{field}_plaintext")
    end
  end

  # The attribute changes without its ciphertext when mutated in place or set with `self[]=`
  def saving_encrypted_field?(field)
    will_save_change_to_attribute?(field) ||
      will_save_change_to_attribute?(EncryptedFields.ciphertext_column(self.class, field))
  end
end
