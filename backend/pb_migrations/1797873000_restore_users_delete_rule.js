/// <reference path="../pb_data/types.d.ts" />

// Restores the original deny-by-default delete rule on `users`.
//
// Migration 1797871746 temporarily set `deleteRule` to "" while testing open
// registration. That allowed anonymous clients to delete any account, which
// contradicts the owner schema and API_RULES.md. Registration now uses the
// server endpoint `/api/seraph/register`, so client delete remains denied.
migrate((app) => {
  const collection = app.findCollectionByNameOrId("users");
  unmarshal(
    {
      createRule: null,
      deleteRule: null,
    },
    collection,
  );
  return app.save(collection);
}, (app) => {
  const collection = app.findCollectionByNameOrId("users");
  unmarshal(
    {
      createRule: null,
      deleteRule: "",
    },
    collection,
  );
  return app.save(collection);
});
