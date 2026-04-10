class EnableRowLevelSecurityForTenants < ActiveRecord::Migration[8.1]
  def up
    # Create a helper function to get the current tenant_id from the session variable
    execute <<-SQL
      CREATE OR REPLACE FUNCTION current_tenant_id() RETURNS uuid AS $$
        SELECT NULLIF(current_setting('app.current_tenant_id', true), '')::uuid;
      $$ LANGUAGE sql STABLE;
    SQL
  end

  def down
    execute "DROP FUNCTION IF EXISTS current_tenant_id();"
  end
end
