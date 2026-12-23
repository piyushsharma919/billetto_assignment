FactoryBot.define do
  factory :recommendation do
    association :event
    association :recommended_event, factory: :event
    clerk_user_id { "clerk_user_123" }
    reason { "Another live night, similar to the concert you liked." }
  end
end
