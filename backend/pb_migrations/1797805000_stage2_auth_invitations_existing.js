/// <reference path="../pb_data/types.d.ts" />

// Stage 2 security migration for authentication and invitations on an existing
// PocketBase instance that already contains the owner-provided collections and
// the `created_by` text field migration.
//
// It is idempotent and only adjusts API Rules, adds uniqueness constraints and
// creates the auxiliary rate-limit table. It does not rename, remove or invent
// business fields.
//
// Approved by the project owner on 2026-12-20 for the local PocketBase instance.

migrate((app) => {
  const users = app.findCollectionByNameOrId("users");
  const usersIndexes = users.indexes.filter((sql) => !sql.includes("idx_users_public_id"));
  users.listRule = "id = @request.auth.id";
  users.viewRule = "id = @request.auth.id";
  users.createRule = null;
  users.updateRule = "id = @request.auth.id";
  users.deleteRule = null;
  users.indexes = usersIndexes.concat([
    "CREATE UNIQUE INDEX `idx_users_public_id` ON `users` (`public_id`) WHERE `public_id` != ''",
  ]);
  app.save(users);

  const invitations = app.findCollectionByNameOrId("invitations");
  const invitationIndexes = invitations.indexes.filter(
    (sql) => !sql.includes("idx_invitations_code_hash") && !sql.includes("idx_invitations_expires_at"),
  );
  // Invitations are only created/consumed/revoked through the custom server
  // routes in pb_hooks/seraph.pb.js. Direct client access is denied.
  invitations.listRule = null;
  invitations.viewRule = null;
  invitations.createRule = null;
  invitations.updateRule = null;
  invitations.deleteRule = null;
  // created_by is a required text field in the owner-approved schema and stores
  // the superuser record id that created the invitation. It is not a relation
  // to `users`; see DATABASE.md §5 and PROGRESS.md.
  invitations.indexes = invitationIndexes.concat([
    "CREATE UNIQUE INDEX `idx_invitations_code_hash` ON `invitations` (`code_hash`)",
    "CREATE INDEX `idx_invitations_expires_at` ON `invitations` (`expires_at`)",
  ]);
  app.save(invitations);

  // Internal auxiliary table used by the server-side rate limiter. It lives
  // in auxiliary.db, not in the application schema or API.
  app
    .auxDB()
    .newQuery(
      "CREATE TABLE IF NOT EXISTS `seraph_rate_limits` (`limit_key` TEXT NOT NULL, `attempt_at` INTEGER NOT NULL)",
    )
    .execute();
  app
    .auxDB()
    .newQuery(
      "CREATE INDEX IF NOT EXISTS `idx_seraph_rate_limits_key` ON `seraph_rate_limits` (`limit_key`, `attempt_at`)",
    )
    .execute();
}, (app) => {
  const users = app.findCollectionByNameOrId("users");
  users.listRule = "";
  users.viewRule = "";
  users.createRule = "";
  users.updateRule = "";
  users.deleteRule = "";
  users.indexes = users.indexes.filter((sql) => !sql.includes("idx_users_public_id"));
  app.save(users);

  const invitations = app.findCollectionByNameOrId("invitations");
  invitations.listRule = "";
  invitations.viewRule = "";
  invitations.createRule = "";
  invitations.updateRule = "";
  invitations.deleteRule = "";
  invitations.indexes = invitations.indexes.filter(
    (sql) => !sql.includes("idx_invitations_code_hash") && !sql.includes("idx_invitations_expires_at"),
  );
  app.save(invitations);

  app.auxDB().newQuery("DROP TABLE IF EXISTS `seraph_rate_limits`").execute();
});
