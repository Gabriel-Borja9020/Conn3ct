/// <reference path="../pb_data/types.d.ts" />
migrate((app) => {
  const collection = new Collection({
    "createRule": null,
    "deleteRule": null,
    "fields": [
      {
        "autogeneratePattern": "[a-z0-9]{15}",
        "help": "",
        "hidden": false,
        "id": "text3208210256",
        "max": 15,
        "min": 15,
        "name": "id",
        "pattern": "^[a-z0-9]+$",
        "presentable": false,
        "primaryKey": true,
        "required": true,
        "system": true,
        "type": "text"
      },
      {
        "cascadeDelete": false,
        "collectionId": "pbc_1736455494",
        "help": "",
        "hidden": false,
        "id": "relation1902735506",
        "maxSelect": 10,
        "minSelect": 0,
        "name": "participants",
        "presentable": false,
        "required": true,
        "system": false,
        "type": "relation"
      },
      {
        "help": "",
        "hidden": false,
        "id": "date3558165700",
        "max": "",
        "min": "",
        "name": "last_activity",
        "presentable": false,
        "required": false,
        "system": false,
        "type": "date"
      }
    ],
    "id": "pbc_728114816",
    "indexes": [],
    "listRule": "participants.id ?= @request.auth.id",
    "name": "conversations",
    "system": false,
    "type": "base",
    "updateRule": null,
    "viewRule": "participants.id ?= @request.auth.id"
  });

  return app.save(collection);
}, (app) => {
  const collection = app.findCollectionByNameOrId("pbc_728114816");

  return app.delete(collection);
})
