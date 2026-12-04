FactoryBot.define do
  factory :campus do
    organisation factory: :college
    name { "#{Faker::Address.community} campus" }
    address_line1 { Faker::Address.street_address }
    town { Faker::Address.city }
    postcode { Faker::Address.postcode }
  end
end
