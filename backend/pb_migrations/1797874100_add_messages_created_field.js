/// <reference path="../pb_data/types.d.ts" />

// Adds a creation timestamp to messages so conversations can be ordered
// chronologically. Existing rows keep an empty value until updated.
migrate((app) => {
  const collection = app.findCollectionByNameOrId("messages");
  if (collection.fields.fieldNames().indexOf("created") === -1) {
    collection.fields.add(
      new AutodateField({
        name: "created",
        onCreate: true,
        onUpdate: false,
        hidden: false,
        presentable: false,
        system: false,
      }),
    );
    app.save(collection);
  }
}, (app) => {
  const collection = app.findCollectionByNameOrId("messages");
  if (collection.fields.fieldNames().indexOf("created") !== -1) {
    collection.fields.removeByName("created");
    app.save(collection);
  }
});
