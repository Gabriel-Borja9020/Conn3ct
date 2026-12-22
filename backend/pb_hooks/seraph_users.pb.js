/// <reference path="../pb_data/types.d.ts" />

// Seraph Conn3ct — Stage 3 user discovery routes (profile + search).
//
// Security contract (PROJECT_SPEC.md §3.3, API_RULES.md, SECURITY.md):
// - Only authenticated `users` records may call these routes.
// - Only users with `discoverable = true` are returned.
// - Responses contain only public fields: id, public_id, display_name, bio
//   and avatar file name.
//   Email, authentication fields, verification flags and administrative data
//   are never included.
// - Search is paginated server-side in pages of five records.

// GET /api/seraph/users/search?q=<public_id>&page=<n>
routerAdd(
  "GET",
  "/api/seraph/users/search",
  (e) => {
    const lib = require(`${__hooks}/seraph_lib.js`);
    const perPage = lib.USER_SEARCH_PER_PAGE;
    const query = e.requestInfo().query || {};
    const rawQ = String(query.q || "")
      .trim()
      .toLowerCase()
      .replace(/^@/, "");
    const pageRaw = String(query.page || "1");
    let page = 1;
    if (/^[0-9]{1,6}$/.test(pageRaw)) {
      page = parseInt(pageRaw, 10);
      if (page < 1) {
        page = 1;
      }
    }

    if (rawQ.length === 0) {
      return e.json(200, {
        items: [],
        page: 1,
        per_page: perPage,
        has_more: false,
      });
    }

    if (!/^[a-z0-9_]{1,20}$/.test(rawQ)) {
      throw new BadRequestError(
        "El identificador público solo admite letras minúsculas, números y guion bajo (máximo 20 caracteres).",
      );
    }

    const offset = (page - 1) * perPage;
    const records = e.app.findRecordsByFilter(
      "users",
      "discoverable = true && public_id ~ {:q}",
      "public_id",
      perPage + 1,
      offset,
      { q: rawQ },
    );

    const hasMore = records.length > perPage;
    const items = records.slice(0, perPage).map((record) => lib.toPublicUser(record));

    return e.json(200, {
      items: items,
      page: page,
      per_page: perPage,
      has_more: hasMore,
    });
  },
  $apis.requireAuth("users"),
);

// GET /api/seraph/users/{publicId}
routerAdd(
  "GET",
  "/api/seraph/users/{publicId}",
  (e) => {
    const lib = require(`${__hooks}/seraph_lib.js`);
    const publicId = String(e.request.pathValue("publicId") || "")
      .trim()
      .toLowerCase()
      .replace(/^@/, "");

    if (!/^[a-z0-9_]{3,20}$/.test(publicId)) {
      throw new NotFoundError("El perfil solicitado no está disponible.");
    }

    const matches = e.app.findRecordsByFilter(
      "users",
      "public_id = {:publicId} && discoverable = true",
      "",
      1,
      0,
      { publicId: publicId },
    );

    if (matches.length !== 1) {
      throw new NotFoundError("El perfil solicitado no está disponible.");
    }

    return e.json(200, lib.toPublicUser(matches[0]));
  },
  $apis.requireAuth("users"),
);
