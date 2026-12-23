Rails.application.routes.draw do
  mount SolidQueueMonitor::Engine => "/solid_queue" if Rails.env.development?
  root "events#index"

  get "up" => "rails/health#show", as: :rails_health_check
  get "sign-in", to: "sessions#new", as: :sign_in

  resource :vote, only: [ :create, :destroy ]
end
