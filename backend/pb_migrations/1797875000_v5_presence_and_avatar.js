/// <reference path="../pb_data/types.d.ts" />

// Version 5:
// - `users.avatar` was limited to 10 bytes, so every upload was rejected. The
//   existing field is kept and only its size limit and thumbnail are fixed.
// - `presence` stores one row per user with server-side timestamps. Clients
//   write it only through POST /api/seraph/presence and may read the rows of
//   their own contacts.
// - `messages` gets the index used by the cursor pagination of the history.
migrate((app) => {
  const users = app.findCollectionByNameOrId("users");
  const avatar = users.fields.getByName("avatar");
  avatar.maxSize = 5 * 1024 * 1024;
  avatar.thumbs = ["200x200"];
  app.save(users);

  const messages = app.findCollectionByNameOrId("messages");
  if (!messages.indexes.some((index) => index.indexOf("idx_messages_history") !== -1)) {
    messages.indexes.push(
      "CREATE INDEX `idx_messages_history` ON `messages` (`conversation`, `created`, `id`)",
    );
    app.save(messages);
  }

  const rule =
    '@request.auth.id != "" && (user = @request.auth.id' +
    " || (@collection.contacts:asa.user_a ?= @request.auth.id" +
    " && @collection.contacts:asa.user_b ?= user)" +
    " || (@collection.contacts:asb.user_b ?= @request.auth.id" +
    " && @collection.contacts:asb.user_a ?= user))";
  const presence = new Collection({
    type: "base",
    name: "presence",
    listRule: rule,
    viewRule: rule,
    createRule: null,
    updateRule: null,
    deleteRule: null,
    fields: [
      {
        name: "user",
        type: "relation",
        required: true,
        maxSelect: 1,
        collectionId: users.id,
        cascadeDelete: true,
      },
      { name: "last_seen_at", type: "date", required: true },
      { name: "last_active_at", type: "date" },
    ],
    indexes: ["CREATE UNIQUE INDEX `idx_presence_user` ON `presence` (`user`)"],
  });
  app.save(presence);
}, (app) => {
  app.delete(app.findCollectionByNameOrId("presence"));

  const messages = app.findCollectionByNameOrId("messages");
  messages.indexes = messages.indexes.filter(
    (index) => index.indexOf("idx_messages_history") === -1,
  );
  app.save(messages);

  const users = app.findCollectionByNameOrId("users");
  const avatar = users.fields.getByName("avatar");
  avatar.maxSize = 10;
  avatar.thumbs = [];
  app.save(users);
});
