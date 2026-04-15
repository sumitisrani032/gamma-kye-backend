class Current < ActiveSupport::CurrentAttributes
  attribute :tenant, :user, :ip_address, :user_agent

  def tenant=(tenant)
    super
    sync_tenant_to_database(tenant)
  end

  private

  def sync_tenant_to_database(tenant)
    if tenant
      ActiveRecord::Base.connection.execute(
        ActiveRecord::Base.sanitize_sql([ "SET app.current_tenant_id = '%s'", tenant.id ])
      )
    else
      ActiveRecord::Base.connection.execute("RESET app.current_tenant_id")
    end
  rescue ActiveRecord::ConnectionNotEstablished
    # No-op if DB connection isn't available
  end
end
