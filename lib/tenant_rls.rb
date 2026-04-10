module TenantRls
  # Enable Row-Level Security on a table and create a policy
  # that restricts rows to the current tenant.
  #
  # Usage in a migration:
  #   TenantRls.enable!(self, :employees)
  #   TenantRls.disable!(self, :employees)
  #
  def self.enable!(migration, table_name)
    migration.execute <<-SQL
      ALTER TABLE #{table_name} ENABLE ROW LEVEL SECURITY;
      ALTER TABLE #{table_name} FORCE ROW LEVEL SECURITY;
      CREATE POLICY tenant_isolation_policy ON #{table_name}
        USING (tenant_id = current_tenant_id());
    SQL
  end

  def self.disable!(migration, table_name)
    migration.execute <<-SQL
      DROP POLICY IF EXISTS tenant_isolation_policy ON #{table_name};
      ALTER TABLE #{table_name} DISABLE ROW LEVEL SECURITY;
    SQL
  end
end
