Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      resource :tenant, only: [ :show ] do
        get :check, on: :collection
        get :setup_status, on: :member
        post :complete_setup, on: :member
      end

      namespace :auth do
        post "register/tenant", to: "registrations#create_tenant"
        # User self-registration removed — employees are onboarded by HR via POST /manage/employees
        post "login", to: "sessions#create"
        post "refresh", to: "sessions#refresh"
        delete "logout", to: "sessions#destroy"
        get "me", to: "sessions#me"
      end

      # Phase 0: Workflows, Notifications, Attachments
      resources :workflow_instances, only: [ :index, :show ] do
        member do
          post :approve
          post :reject
          post :cancel
        end
      end

      resources :notifications, only: [ :index ] do
        member do
          patch :mark_read
        end
        collection do
          post :mark_all_read
        end
      end

      resources :attachments, only: [ :create, :show, :destroy ]

      # Phase 1: Employee self-service
      resource :my_profile, only: [ :show, :update ], controller: "my_profile" do
        get :personal_details
        patch :update_personal_details
        get :bank_details
        get :documents
        get :leave_balances
        get :attendance_summary
      end

      resources :employees, only: [ :index, :show ]

      # Unified "My Requests" — aggregates leave, WFH, regularization for the
      # current employee. Use this for the "My Requests" tab in the UI.
      resources :my_requests, only: [ :index ], controller: "my_requests"

      resources :leave_requests, only: [ :index, :show, :create ] do
        member do
          post :cancel
        end
        collection do
          get :balances
        end
      end

      # Calendar (unified view — holidays, leaves, attendance, weekly offs)
      resource :calendar, only: [], controller: "calendar" do
        get :monthly, on: :collection
        get :holidays, on: :collection
        get :upcoming, on: :collection
      end

      resources :attendance, only: [ :index ], controller: "attendance" do
        collection do
          post :clock_in
          post :clock_out
          get :today
          get :monthly_summary
          # WFH (integrated into attendance)
          post :request_wfh
          post "cancel_wfh/:id", action: :cancel_wfh, as: :cancel_wfh
          get :wfh_requests
          get :wfh_policy
        end
      end

      resources :attendance_regularizations, only: [ :index, :show, :create ] do
        member do
          post :cancel
        end
      end

      # Document Management: Employee-facing
      resources :policy_documents, only: [ :index, :show ] do
        member do
          post :acknowledge
        end
        collection do
          get :pending_acknowledgements
        end
      end

      resources :my_documents, only: [ :index, :show, :create, :update ], controller: "my_documents" do
        collection do
          get :requirements
        end
      end

      # Tenant management endpoints
      namespace :manage do
        # Tenant settings
        resource :tenant_settings, only: [ :show, :update ], controller: "tenant_settings"

        # Phase 0
        resources :roles do
          put :permissions, to: "roles#assign_permissions", on: :member
          collection do
            get :rank_guide
            get :templates
          end
        end
        resources :permissions, only: [ :index ]
        resources :users, only: [ :index, :show, :update ] do
          member do
            post :assign_role
            delete :remove_role
          end
        end
        resources :workflow_definitions do
          resources :steps, controller: "workflow_steps", only: [ :create, :update, :destroy ]
        end
        resources :audit_logs, only: [ :index, :show ]

        # Phase 1: Organization Structure
        resources :companies
        resources :locations
        resources :grades
        resources :designations
        resources :business_units
        resources :departments do
          member do
            patch :assign_head
          end
        end

        # Phase 1: Employee Management
        resources :employees do
          member do
            post :promote
            post :transfer
            post :change_manager
            post :offboard
            post :assign_role
            delete :remove_role
            patch :update_account
            post :set_password
          end
        end

        # Phase 1: Leave Config
        resources :leave_types
        resources :leave_policies
        resources :holiday_calendars do
          resources :holidays, only: [ :index, :create, :update, :destroy ]
        end

        # Phase 1: Attendance Config
        resources :shifts
        resources :shift_assignments, only: [ :index, :create, :update, :destroy ]
        resources :overtime_rules

        # WFH Policy Config
        resources :wfh_policies

        # Document Management
        resources :policy_documents do
          member do
            post :publish
            post :archive
            post :new_version
            get :acknowledgement_report
            post :remind
          end
        end

        resources :document_requirements

        resources :document_verifications, only: [ :index, :show ] do
          member do
            post :verify
            post :reject
          end
          collection do
            get :compliance_report
          end
        end
      end
    end
  end
end
