class Current < ActiveSupport::CurrentAttributes
  attribute :tenant, :user

  def tenant=(tenant)
    super
    # Set the tenant_id on the database session for RLS policies
    if tenant
      ActiveRecord::Base.connection.execute(
        ActiveRecord::Base.sanitize_sql(["SET app.current_tenant_id = '%s'", tenant.id])
      )
    else
      ActiveRecord::Base.connection.execute("RESET app.current_tenant_id")
    end
  end
end
