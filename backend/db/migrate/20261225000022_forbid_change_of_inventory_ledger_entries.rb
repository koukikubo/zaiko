class ForbidChangeOfInventoryLedgerEntries < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      CREATE FUNCTION forbid_ledger_change() RETURNS trigger AS $$
      BEGIN
        RAISE EXCEPTION 'inventory_ledger_entries is append-only';
      END
      $$ LANGUAGE plpgsql;

      CREATE TRIGGER inventory_ledger_entries_append_only
      BEFORE UPDATE OR DELETE ON inventory_ledger_entries
      FOR EACH ROW EXECUTE FUNCTION forbid_ledger_change();
    SQL
  end

  def down
    execute "DROP TRIGGER inventory_ledger_entries_append_only ON inventory_ledger_entries"
    execute "DROP FUNCTION forbid_ledger_change()"
  end
end
