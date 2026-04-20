class RoleSerializer
  def self.basic(role)
    {
      id: role.id,
      name: role.name,
      description: role.description,
      rank: role.rank,
      tier_label: role.tier_label,
      is_system_role: role.is_system_role,
      users_count: role.user_roles.size,
      permissions_count: role.role_permissions.size,
      created_at: role.created_at
    }
  end

  def self.detailed(role)
    basic(role).merge(
      permissions: role.permissions.map { |p| PermissionSerializer.basic(p) }
    )
  end
end
