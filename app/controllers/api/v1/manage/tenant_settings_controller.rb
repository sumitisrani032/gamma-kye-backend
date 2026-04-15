module Api
  module V1
    module Manage
      class TenantSettingsController < Api::BaseController
        before_action -> { authorize!("tenant_settings", "read") }, only: [ :show ]
        before_action -> { authorize!("tenant_settings", "update") }, only: [ :update ]

        ALLOWED_SETTINGS = %w[
          timezone locale currency date_format time_format
          financial_year_start employee_number_format employee_number_prefix
          attendance_auto_clockout leave_requires_reason
          max_leave_advance_days password_min_length
          employee_directory_visibility
          wfh_enabled
        ].freeze

        def show
          render_success(settings: current_tenant.settings)
        end

        def update
          filtered = params.require(:settings).permit(*ALLOWED_SETTINGS).to_h
          merged = current_tenant.settings.merge(filtered)
          current_tenant.update!(settings: merged)

          render_success(message: "Settings updated", settings: current_tenant.settings)
        end
      end
    end
  end
end
