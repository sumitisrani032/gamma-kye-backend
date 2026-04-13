Rails.application.routes.draw do
  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      resource :tenant, only: [:show] do
        get :check, on: :collection
      end

      namespace :auth do
        post "register/tenant", to: "registrations#create_tenant"
        post "register/user", to: "registrations#create_user"
        post "login", to: "sessions#create"
        post "refresh", to: "sessions#refresh"
        delete "logout", to: "sessions#destroy"
        get "me", to: "sessions#me"
      end
    end
  end
end
