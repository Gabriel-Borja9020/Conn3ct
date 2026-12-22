/// <reference path="../pb_data/types.d.ts" />

// Adds message reactions and pinned messages.
//
// - `reactions` stores a JSON map { "<emoji>": ["<userId>", ...] }.
// - `pinned` marks a message as pinned in its conversation.
// - `pinned_at` records when it was pinned so the summary can be ordered.
//
// The routes that modify these fields live in `pb_hooks/seraph.pb.js` and
// verify that the authenticated user belongs to the conversation.
migrate((app) => {
  const collection = app.findCollectionByNameOrId("messages");
  const fieldNames = collection.fields.fieldNames();

  if (fieldNames.indexOf("reactions") === -1) {
    collection.fields.add(
      new JSONField({
        name: "reactions",
        maxSize: 20000,
        required: false,
        hidden: false,
        presentable: false,
        system: false,
      }),
    );
  }

  if (fieldNames.indexOf("pinned") === -1) {
    collection.fields.add(
      new BoolField({
        name: "pinned",
        required: false,
        hidden: false,
        presentable: false,
        system: false,
      }),
    );
  }

  if (fieldNames.indexOf("pinned_at") === -1) {
    collection.fields.add(
      new DateField({
        name: "pinned_at",
        required: false,
        hidden: false,
        presentable: false,
        system: false,
      }),
    );
  }

  app.save(collection);
}, (app) => {
  const collection = app.findCollectionByNameOrId("messages");
  ["pinned_at", "pinned", "reactions"].forEach((name) => {
    if (collection.fields.fieldNames().indexOf(name) !== -1) {
      collection.fields.removeByName(name);
    }
  });
  app.save(collection);
});
