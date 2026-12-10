# Checks that every plain text copy matches its encrypted value. Run it after the backfill, and
# again some days later to confirm the save trigger is keeping them in step.
# Results hold counts and record ids only, never field values.
class EncryptedFields::Verification
  # Enough ids to investigate, without printing a million of them on a first run.
  SAMPLE_SIZE = 20

  Result = Struct.new(:model_name, :checked, :out_of_step, :sample_ids, :failed_ids) do
    def success?
      out_of_step.zero? && failed_ids.empty?
    end

    def report
      lines = ["#{model_name}: checked=#{checked} out_of_step=#{out_of_step} failed=#{failed_ids.size}"]
      lines << "  for example ids: #{sample_ids.join(', ')}" if sample_ids.any?
      lines << "  could not decrypt ids: #{failed_ids.join(', ')}" if failed_ids.any?
      lines.join("\n")
    end
  end

  def initialize(model)
    @model = model
    @result = Result.new(model.name, 0, 0, [], [])
  end

  def call
    EncryptedFields.find_each_record(model) { |record| verify(record) }
    result
  end

  private

  attr_reader :model, :result

  def verify(record)
    result.checked += 1
    return if EncryptedFields.stale_copies(model, record).empty?

    result.out_of_step += 1
    result.sample_ids << record.id if result.sample_ids.size < SAMPLE_SIZE
  rescue Lockbox::DecryptionError
    result.failed_ids << record.id
  end
end
