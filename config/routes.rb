require 'solid_queue_monitor'


Rails.application.routes.draw do
  mount SolidQueueMonitor::Engine => '/solid_queue'
  root "events#index"

  get "up" => "rails/health#show", as: :rails_health_check
  get "sign-in", to: "sessions#new", as: :sign_in

  resource :vote, only: [ :create, :destroy ]
end
