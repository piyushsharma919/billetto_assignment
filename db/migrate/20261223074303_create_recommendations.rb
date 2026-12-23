class CreateRecommendations < ActiveRecord::Migration[8.1]
  def change
    create_table :recommendations do |t|
      t.string :clerk_user_id, null: false
      t.references :event, null: false, foreign_key: true
      t.references :recommended_event, null: false, foreign_key: { to_table: :events }
      t.string :reason, null: false

      t.timestamps
    end

    add_index :recommendations,
      [ :clerk_user_id, :event_id, :recommended_event_id ],
      unique: true,
      name: "index_recommendations_on_user_event_and_recommended_event"
  end
end
