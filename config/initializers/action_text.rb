# The default is Rails::HTML5::Sanitizer but that seems to only allow a very small subset of HTML tags
# and attrs - specifically no divs and no class attributes.
Rails.application.config.after_initialize do
  ActionText::ContentHelper.sanitizer = Rails::HTML4::Sanitizer.safe_list_sanitizer.new
end

class ActionText::RichText < ActiveRecord::Base # rubocop:disable Rails/ApplicationRecord
  class << self
    def ransackable_attributes(_auth_object = nil)
      []
    end
  end
end
