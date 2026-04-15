module Api
  module V1
    module Manage
      class PermissionsController < Api::BaseController
        before_action -> { authorize!("role", "read") }

        def index
          if params[:grouped] == "true"
            render_success(permissions: PermissionSerializer.grouped)
          else
            permissions = Permission.all.order(:resource, :action, :scope)
            permissions = permissions.where(resource: params[:resource]) if params[:resource].present?

            render_success(
              permissions: permissions.map { |p| PermissionSerializer.basic(p) }
            )
          end
        end
      end
    end
  end
end
