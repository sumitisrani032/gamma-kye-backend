class UserSerializer
  def self.basic(user)
    return nil unless user

    {
      id: user.id,
      email: user.email,
      first_name: user.first_name,
      last_name: user.last_name,
      roles: user.role_names
    }
  end

  def self.with_permissions(user)
    basic(user).merge(
      permissions: AuthorizationService.permissions_for(user)
    )
  end
end
