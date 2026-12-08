# Temporary: keeps `<field>_plaintext` in step with each Lockbox encrypted attribute while we stop
# encrypting individual fields (documentation/adr/0017_stop_encrypting_individual_database_fields.md).
# The encrypted attribute remains the source of truth. Remove once the models stop using Lockbox.
#
# Include it after any `before_save` callback that changes an encrypted attribute.
module EncryptedFieldsPlaintextMirror
  extend ActiveSupport::Concern

  included do
    # A save with nothing to write must stay that way, so that it doesn't touch `updated_at`
    # or send an update to DfE Analytics.
    before_save :mirror_encrypted_fields_to_plaintext, if: -> { new_record? || has_changes_to_save? }
  end

  class_methods do
    def plaintext_mirrored_fields
      lockbox_attributes.keys.map(&:to_s).select { |field| column_names.include?("#{field}_plaintext") }
    end
  end

  private

  def mirror_encrypted_fields_to_plaintext
    self.class.plaintext_mirrored_fields.each do |field|
      # false for records loaded without the ciphertext column
      next unless has_attribute?(field)

      # no presence or truthiness checks: false and "" must be copied as they are
      self["#{field}_plaintext"] = public_send(field)
    end
  end
end
