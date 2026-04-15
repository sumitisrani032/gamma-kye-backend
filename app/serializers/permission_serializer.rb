class PermissionSerializer
  def self.basic(permission)
    {
      id: permission.id,
      resource: permission.resource,
      action: permission.action,
      scope: permission.scope,
      key: permission.key,
      description: permission.description
    }
  end

  def self.grouped
    Permission.all.group_by(&:resource).transform_values do |perms|
      perms.map { |p| basic(p) }
    end
  end
end
