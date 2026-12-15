class StepProcess
  attr_reader :current_step, :step_groups, :all_steps

  # StepProcess now takes a hash of hashes, with true if the step is valid and false otherwise
  # This allows the controller to skip non-relevant steps whilst understanding the full step sequence
  def initialize(current_step, step_groups)
    @current_step = current_step.to_sym
    @step_groups = step_groups.compact_blank.transform_values { |hash| hash.select { |_k, v| v }.keys }
    @all_steps = step_groups.compact_blank.values.reduce({}) { |collection, hash| collection.merge(hash) }
  end

  # Returns the keys of all individual steps in order
  def steps
    step_groups.values.flatten
  end

  # Returns the key of the next step from the current one
  def next_step
    return nil if current_step == steps.last

    steps[steps.index(current_step) + 1]
  end

  # Returns the key of the previous step from the current one
  def previous_step
    return nil if current_step == steps.first

    steps[steps.index(current_step) - 1]
  end

  def first_step_for_group(section)
    step_groups.fetch(section).first
  end
end
