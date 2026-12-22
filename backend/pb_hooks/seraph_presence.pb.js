/// <reference path="../pb_data/types.d.ts" />

// Seraph Conn3ct — user presence.
//
// POST /api/seraph/presence { "active": true|false } (authenticated users)
// Heartbeat sent periodically by every open app. The user comes from the
// session and both dates from the server clock, so nobody can set someone
// else's presence or forge a time. `last_seen_at` changes on every heartbeat;
// `last_active_at` only when some device reports real interaction, which keeps
// the result correct with several devices per user.
routerAdd(
  "POST",
  "/api/seraph/presence",
  (e) => {
    const lib = require(`${__hooks}/seraph_lib.js`);
    const body = e.requestInfo().body || {};
    if (typeof body.active !== "boolean") {
      throw new BadRequestError("El estado de actividad no es válido.");
    }

    const now = lib.pbDateAfter(0);
    e.app.runInTransaction((txApp) => {
      const matches = txApp.findRecordsByFilter(
        "presence",
        "user = {:user}",
        "",
        1,
        0,
        { user: e.auth.id },
      );
      let presence = matches[0];
      if (!presence) {
        presence = new Record(txApp.findCollectionByNameOrId("presence"));
        presence.set("user", e.auth.id);
      }
      presence.set("last_seen_at", now);
      if (body.active) {
        presence.set("last_active_at", now);
      }
      txApp.save(presence);
    });

    return e.json(200, { server_time: now });
  },
  $apis.requireAuth("users"),
);
