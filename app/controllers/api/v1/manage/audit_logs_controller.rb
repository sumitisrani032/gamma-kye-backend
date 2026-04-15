module Api
  module V1
    module Manage
      class AuditLogsController < Api::BaseController
        before_action -> { authorize!("audit_log", "read") }

        def index
          logs = AuditLog.recent.includes(:user)

          logs = logs.for_resource(params[:resource_type], params[:resource_id]) if params[:resource_type].present?
          logs = logs.by_user(params[:user_id]) if params[:user_id].present?
          logs = logs.by_action(params[:action_filter]) if params[:action_filter].present?

          if params[:from].present?
            logs = logs.where("created_at >= ?", params[:from])
          end
          if params[:to].present?
            logs = logs.where("created_at <= ?", params[:to])
          end

          logs = logs.limit(params.fetch(:limit, 50).to_i)
          logs = logs.offset(params.fetch(:offset, 0).to_i)

          render_success(
            audit_logs: logs.map { |l| AuditLogSerializer.basic(l) },
            total: logs.except(:limit, :offset).count
          )
        end

        def show
          log = AuditLog.find(params[:id])

          render_success(audit_log: AuditLogSerializer.basic(log))
        end
      end
    end
  end
end
