module Api
  module V1
    module Manage
      class RolesController < Api::BaseController
        before_action -> { authorize!("role", "read") }, only: [ :index, :show, :rank_guide, :templates ]
        before_action -> { authorize!("role", "create") }, only: [ :create ]
        before_action -> { authorize!("role", "update") }, only: [ :update, :assign_permissions ]
        before_action -> { authorize!("role", "delete") }, only: [ :destroy ]
        before_action :set_role, only: [ :show, :update, :destroy, :assign_permissions ]

        def index
          roles = Role.all

          render_success(
            roles: roles.map { |r| RoleSerializer.basic(r) }
          )
        end

        def show
          render_success(
            role: RoleSerializer.detailed(@role)
          )
        end

        def create
          role = Role.create!(role_params.merge(is_system_role: false))

          if params[:permission_ids].present?
            sync_permissions(role, params[:permission_ids])
          end

          render_created(
            message: "Role created",
            role: RoleSerializer.detailed(role)
          )
        end

        def update
          return if guard_system_role!("update")

          # System roles have ranks managed by RbacSeedService and must not be
          # overwritten here. For custom roles, the tenant controls the rank.
          @role.update!(role_params)

          # Role rank or permission changes can affect workflow skip decisions,
          # so invalidate permission cache for all users holding this role.
          @role.users.each { |u| AuthorizationService.invalidate_cache(u) }

          render_success(
            message: "Role updated",
            role: RoleSerializer.detailed(@role)
          )
        end

        def destroy
          return if guard_system_role!("delete")
          return if guard_role_in_use!

          @role.destroy!
          render_success(message: "Role deleted")
        end

        # GET /manage/roles/rank_guide
        # Returns the semantic tiers so the UI can explain what each rank means.
        # Tier definitions live in config/role_rank_tiers.yml.
        def rank_guide
          render_success(
            min_rank: Role::MIN_RANK,
            max_rank: Role::MAX_RANK,
            tiers: RoleRankTier.all
          )
        end

        # GET /manage/roles/templates
        # Returns system roles as copyable presets. UI shows a "Copy from..."
        # dropdown so HR can create a new role based on HR Manager / Department Manager / etc.
        # Response includes permissions so the UI can pre-select them in the new role form.
        def templates
          templates = Role.system_roles.includes(:permissions).order(:rank).reverse_order.map do |role|
            {
              source_role_id: role.id,
              name: role.name,
              description: role.description,
              rank: role.rank,
              tier_label: role.tier_label,
              permission_ids: role.permissions.pluck(:id),
              permissions_count: role.permissions.size
            }
          end

          render_success(templates: templates)
        end

        # PUT /manage/roles/:id/permissions
        def assign_permissions
          return if guard_system_role!("modify permissions on")

          permission_ids = params.require(:permission_ids)
          sync_permissions(@role, permission_ids)

          # Invalidate cache for all users with this role
          @role.users.each { |u| AuthorizationService.invalidate_cache(u) }

          render_success(
            message: "Permissions updated",
            role: RoleSerializer.detailed(@role.reload)
          )
        end

        private

        def set_role
          @role = Role.find(params[:id])
        end

        def role_params
          params.require(:role).permit(:name, :description, :rank)
        end

        def guard_system_role!(action)
          if @role.system_role?
            render_error("Cannot #{action} a system role", status: :forbidden)
            return true
          end
          false
        end

        def guard_role_in_use!
          if @role.user_roles.exists?
            render_error("Cannot delete a role that is assigned to users. Remove all user assignments first.", status: :unprocessable_entity)
            return true
          end
          false
        end

        def sync_permissions(role, permission_ids)
          valid_ids = Permission.where(id: permission_ids).pluck(:id)
          existing_ids = role.role_permissions.pluck(:permission_id)

          to_add = valid_ids - existing_ids
          to_remove = existing_ids - valid_ids

          role.role_permissions.where(permission_id: to_remove).destroy_all if to_remove.any?
          to_add.each { |pid| role.role_permissions.create!(permission_id: pid) }
        end
      end
    end
  end
end
