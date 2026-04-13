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

      # Workflow instances (runtime)
      resources :workflow_instances, only: [:index, :show] do
        member do
          post :approve
          post :reject
          post :cancel
        end
      end

      # Notifications
      resources :notifications, only: [:index] do
        member do
          patch :mark_read
        end
        collection do
          post :mark_all_read
        end
      end

      # File attachments
      resources :attachments, only: [:create, :show, :destroy]

      # Tenant management endpoints (config/setup by Tenant Admin, HR)
      namespace :manage do
        resources :roles do
          put :permissions, to: "roles#assign_permissions", on: :member
        end

        resources :permissions, only: [:index]

        resources :users, only: [:index, :show, :update] do
          member do
            post :assign_role
            delete :remove_role
          end
        end

        resources :workflow_definitions do
          resources :steps, controller: "workflow_steps", only: [:create, :update, :destroy]
        end

        resources :audit_logs, only: [:index, :show]
      end
    end
  end
end
