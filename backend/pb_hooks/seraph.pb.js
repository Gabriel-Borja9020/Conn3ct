/// <reference path="../pb_data/types.d.ts" />

// Seraph Conn3ct — Stage 2 server logic (authentication + invitations).
//
// Security contract (PROJECT_SPEC.md §3.1-3.2, SECURITY.md §2/§5, API_RULES.md):
// - Invitation codes are 9 random digits generated with a CSPRNG.
// - Only an HMAC-SHA256 of the code is stored (keyed with the server-only
//   secret SERAPH_INVITATION_PEPPER). Plain codes are returned once to the
//   superuser and are never stored or logged.
// - Invitations expire 24 hours after creation, are single-use and can be
//   revoked.
// - Validation and consumption happen only on the server, atomically inside a
//   transaction. Flutter never reads or writes the invitations collection.
// - Registration is open to any person without an invitation, per the product
//   decision in Arquitectura/PROJECT_SPEC.md. The
//   server validates every field, enforces unique email/public_id and creates
//   the auth record atomically.
//
// Required server environment variable (for invitation admin routes):
//   SERAPH_INVITATION_PEPPER=<at least 32 random characters>

// POST /api/seraph/register
// Public open-registration route. Creates the account and returns a standard
// PocketBase auth response so the client enters the platform automatically.
routerAdd("POST", "/api/seraph/register", (e) => {
  const lib = require(`${__hooks}/seraph_lib.js`);

  lib.checkRegisterRateLimit(e.app, e.realIP());

  const body = e.requestInfo().body || {};
  const email = String(body.email || "").trim().toLowerCase();
  const password = typeof body.password === "string" ? body.password : "";
  const displayName = String(body.display_name || "").trim();
  const publicId = String(body.public_id || "").trim().toLowerCase();

  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 254) {
    throw new BadRequestError("El correo electrónico no es válido.");
  }
  if (password.length < 8 || password.length > 128) {
    throw new BadRequestError(
      "La contraseña debe tener entre 8 y 128 caracteres.",
    );
  }
  if (displayName.length < 1 || displayName.length > 40) {
    throw new BadRequestError(
      "El nombre visible debe tener entre 1 y 40 caracteres.",
    );
  }
  if (!/^[a-z0-9_]{3,20}$/.test(publicId)) {
    throw new BadRequestError(
      "El identificador público debe tener entre 3 y 20 caracteres (letras minúsculas, números o guion bajo).",
    );
  }

  let createdUser = null;

  e.app.runInTransaction((txApp) => {
    const existingEmail = txApp.findRecordsByFilter(
      "users",
      "email = {:email}",
      "",
      1,
      0,
      { email: email },
    );
    if (existingEmail.length > 0) {
      throw new BadRequestError(
        "Ya existe una cuenta con ese correo electrónico.",
      );
    }

    const existingPublicId = txApp.findRecordsByFilter(
      "users",
      "public_id = {:publicId}",
      "",
      1,
      0,
      { publicId: publicId },
    );
    if (existingPublicId.length > 0) {
      throw new BadRequestError("El identificador público ya está en uso.");
    }

    const users = txApp.findCollectionByNameOrId("users");
    const user = new Record(users);
    user.set("email", email);
    user.setPassword(password);
    user.set("emailVisibility", false);
    user.set("verified", false);
    user.set("public_id", publicId);
    user.set("display_name", displayName);
    user.set("bio", "");
    user.set("discoverable", true);
    txApp.save(user);

    createdUser = user;
  });

  // Empty auth method skips MFA/login-alert email flows that are not part of
  // the MVP. The token is still issued for the newly created record.
  return $apis.recordAuthResponse(e, createdUser, "");
});

// POST /api/seraph/invitations (superuser only)
// Generates a 9-digit code, stores only its HMAC and returns the plain code
// once. Never log this response.
routerAdd(
  "POST",
  "/api/seraph/invitations",
  (e) => {
    const lib = require(`${__hooks}/seraph_lib.js`);

    const code = lib.generateInvitationCode();
    const expiresAt = lib.pbDateAfter(lib.INVITATION_TTL_MS);

    const collection = e.app.findCollectionByNameOrId("invitations");
    const invitation = new Record(collection);
    invitation.set("code_hash", lib.hashInvitationCode(code));
    invitation.set("expires_at", expiresAt);
    invitation.set("revoked", false);
    // created_by is a text field (not a relation). Store the superuser record
    // id so the creator remains traceable without inventing a `users` record.
    invitation.set("created_by", e.auth.id);
    e.app.save(invitation);

    e.app.logger().info(
      "Invitation created",
      "invitationId",
      invitation.id,
      "superuserId",
      e.auth ? e.auth.id : "",
    );

    return e.json(200, {
      id: invitation.id,
      code: code,
      expires_at: expiresAt,
    });
  },
  $apis.requireSuperuserAuth(),
);

// POST /api/seraph/invitations/{id}/revoke (superuser only)
routerAdd(
  "POST",
  "/api/seraph/invitations/{id}/revoke",
  (e) => {
    const id = e.request.pathValue("id");
    let invitation = null;
    try {
      invitation = e.app.findRecordById("invitations", id);
    } catch (err) {
      throw new NotFoundError("Invitación no encontrada.");
    }

    invitation.set("revoked", true);
    e.app.save(invitation);

    e.app.logger().info(
      "Invitation revoked",
      "invitationId",
      invitation.id,
      "superuserId",
      e.auth ? e.auth.id : "",
    );

    return e.json(200, { id: invitation.id, revoked: true });
  },
  $apis.requireSuperuserAuth(),
);

// Users may only update their own profile through the native API
// (updateRule = "id = @request.auth.id"). Sensitive fields cannot be changed
// from the client; administrative changes remain superuser-only.
onRecordUpdateRequest((e) => {
  if (e.hasSuperuserAuth()) {
    return e.next();
  }

  if (e.record.collection().name !== "users") {
    return e.next();
  }

  const original = e.record.original();
  const changedSensitiveField =
    e.record.getString("public_id") !== original.getString("public_id") ||
    e.record.getString("email") !== original.getString("email") ||
    e.record.getBool("verified") !== original.getBool("verified") ||
    e.record.getBool("emailVisibility") !== original.getBool("emailVisibility");

  if (changedSensitiveField) {
    throw new BadRequestError("No está permitido modificar ese campo del perfil.");
  }

  const displayName = e.record.getString("display_name").trim();
  if (displayName.length < 1 || displayName.length > 40) {
    throw new BadRequestError("El nombre visible debe tener entre 1 y 40 caracteres.");
  }

  const bio = e.record.getString("bio").trim();
  if (bio.length > 0 && (bio.length < 4 || bio.length > 160)) {
    throw new BadRequestError(
      "La biografía debe tener entre 4 y 160 caracteres o quedar vacía.",
    );
  }

  if (!e.record.getBool("discoverable")) {
    throw new BadRequestError(
      "El perfil debe permanecer visible para otros usuarios.",
    );
  }

  e.record.set("display_name", displayName);
  e.record.set("bio", bio);

  return e.next();
}, "users");
