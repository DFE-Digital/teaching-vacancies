class ActionText::RichText < ApplicationRecord
  class << self
    def ransackable_attributes(_auth_object = nil)
      []
    end
  end
end
