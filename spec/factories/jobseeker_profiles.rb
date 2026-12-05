FactoryBot.define do
  factory :jobseeker_profile do
    about_you { Faker::Lorem.paragraph(sentence_count: 2) }
    qualified_teacher_status { "yes" }
    qualified_teacher_status_year { "2000" }

    association :jobseeker

    trait :with_trn do
      teacher_reference_number { Faker::Number.number(digits: 7).to_s }
    end

    trait :without_trn do
      teacher_reference_number { nil }
    end

    trait :with_personal_details do
      personal_details { build(:personal_details, jobseeker_profile: instance) }
    end

    trait :for_seed_data do
      personal_details { build(:personal_details, jobseeker_profile: instance) }
    end
  end
end
