# Access-boundary tests

`role_boundaries.sql` is a transaction-safe SQL verification script intended for the Supabase SQL editor after the migration is applied. It creates isolated fixture users and rows, impersonates authenticated JWT claims, asserts visibility and update boundaries, then rolls everything back.

A successful run returns a final `PASS` row. Any failed boundary raises an exception and aborts. This repository does not claim a successful hosted test until the script has actually run against the target Supabase project.

`safe_deletion.sql` runs after all migrations and rolls back its fixtures. It checks restrictive foreign keys, permitted and denied deletion, and preservation of linked records.
