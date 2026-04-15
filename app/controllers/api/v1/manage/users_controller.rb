module Api
  module V1
    module Manage
      class UsersController < Api::BaseController
        before_action -> { authorize!("user", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("user", "update") }, only: [ :update ]
        before_action -> { authorize!("role", "assign") }, only: [ :assign_role, :remove_role ]
        before_action :set_user, only: [ :show, :update, :assign_role, :remove_role ]

        def index
          users = User.includes(user_roles: :role)

          users = users.where(status: params[:status]) if params[:status].present?

          render_success(
            users: users.map { |u| serialize_user_with_roles(u) }
          )
        end

        def show
          render_success(
            user: serialize_user_with_roles(@user),
            permissions: AuthorizationService.permissions_for(@user)
          )
        end

        def update
          return if prevent_self_lock!
          @user.update!(user_update_params)

          render_success(
            message: "User updated",
            user: serialize_user_with_roles(@user)
          )
        end

        # POST /manage/users/:id/assign_role
        def assign_role
          role = Role.find(params[:role_id])
          RbacSeedService.assign_role!(@user, role.name)

          render_success(
            message: "Role '#{role.name}' assigned",
            user: serialize_user_with_roles(@user.reload)
          )
        rescue ActiveRecord::RecordNotFound
          render_error("Role not found", status: :not_found)
        end

        # DELETE /manage/users/:id/remove_role
        def remove_role
          user_role = @user.user_roles.find_by(role_id: params[:role_id])
          return render_error("User does not have this role", status: :not_found) unless user_role

          return if prevent_last_admin_role!(user_role)

          user_role.destroy!
          AuthorizationService.invalidate_cache(@user)

          render_success(
            message: "Role removed",
            user: serialize_user_with_roles(@user.reload)
          )
        end

        private

        def set_user
          @user = User.find(params[:id])
        end

        def user_update_params
          params.require(:user).permit(:first_name, :last_name, :status)
        end

        def serialize_user_with_roles(user)
          UserSerializer.basic(user).merge(
            status: user.status,
            roles: user.roles.map { |r| { id: r.id, name: r.name, is_system_role: r.is_system_role } },
            last_login_at: user.last_login_at,
            created_at: user.created_at
          )
        end

        def prevent_self_lock!
          return false unless @user.id == current_user.id
          return false unless params.dig(:user, :status).present?
          return false if params[:user][:status] == "active"

          render_error("Cannot deactivate your own account", status: :forbidden)
          true
        end

        def prevent_last_admin_role!(user_role)
          role = user_role.role
          return false unless role.name == "Tenant Admin"

          admin_count = UserRole.joins(:role)
                               .where(roles: { name: "Tenant Admin", tenant_id: Current.tenant.id })
                               .count

          if admin_count <= 1
            render_error("Cannot remove the last Tenant Admin role. Assign another admin first.", status: :forbidden)
            return true
          end
          false
        end
      end
    end
  end
end
