/// <reference path="../pb_data/types.d.ts" />

// A friendship is stored as a single row for both users, with the pair of
// identifiers sorted consistently. The unique index prevents duplicate pairs
// even if two requests try to link the same users at the same time.
migrate((app) => {
  const collection = app.findCollectionByNameOrId("contacts");
  const indexName = "idx_contacts_user_pair";
  const exists = (collection.indexes || []).some(
    (index) => index.indexOf(indexName) !== -1,
  );
  if (!exists) {
    collection.indexes.push(
      "CREATE UNIQUE INDEX `" + indexName + "` ON `contacts` (`user_a`, `user_b`)",
    );
    app.save(collection);
  }
}, (app) => {
  const collection = app.findCollectionByNameOrId("contacts");
  collection.indexes = (collection.indexes || []).filter(
    (index) => index.indexOf("idx_contacts_user_pair") === -1,
  );
  app.save(collection);
});
