module Voting
  class RemoveVote
    include ActiveModel::Model
    include ActiveModel::Attributes
    include ActiveModel::Validations

    attribute :event_id, :integer
    attribute :clerk_user_id, :string

    validates :event_id, presence: true
    validates :clerk_user_id, presence: true
  end
end
