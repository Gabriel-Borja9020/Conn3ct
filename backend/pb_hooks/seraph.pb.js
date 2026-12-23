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
//   decision in Arquitectura/PROJECT_SPEC.md §3.1. The
//   server validates every field, enforces unique email/public_id and creates
//   the auth record atomically.
//
// Required server environment variable (for invitation admin routes):
//   SERAPH_INVITATION_PEPPER=<at least 32 random characters>

// POST /api/seraph/register
// Public registration route. Creates the account and returns a standard
// PocketBase auth response so the client enters the platform automatically.
// Registration is open by default. When `invitation_code` is supplied, the
// personal 9-digit invitation is validated and consumed atomically, and the
// new account is linked to its inviter with a contact and a direct
// conversation so both can talk without searching for each other.
routerAdd("POST", "/api/seraph/register", (e) => {
  const lib = require(`${__hooks}/seraph_lib.js`);

  lib.checkRegisterRateLimit(e.app, e.realIP());

  const body = e.requestInfo().body || {};
  const email = String(body.email || "").trim().toLowerCase();
  const password = typeof body.password === "string" ? body.password : "";
  const displayName = String(body.display_name || "").trim();
  const publicId = String(body.public_id || "").trim().toLowerCase();
  const rawInvitationCode = body.invitation_code;
  const hasInvitationCode =
    rawInvitationCode !== undefined &&
    rawInvitationCode !== null &&
    String(rawInvitationCode).trim() !== "";
  const invitationCode = hasInvitationCode
    ? lib.normalizeInvitationCode(String(rawInvitationCode))
    : "";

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
  if (hasInvitationCode && !lib.isValidInvitationCode(invitationCode)) {
    throw new BadRequestError(lib.GENERIC_INVITATION_ERROR);
  }

  let createdUser = null;

  e.app.runInTransaction((txApp) => {
    let invitation = null;
    let inviter = null;

    if (hasInvitationCode) {
      const matches = txApp.findRecordsByFilter(
        "invitations",
        "code_hash = {:hash} && revoked = false",
        "",
        1,
        0,
        { hash: lib.hashInvitationCode(invitationCode) },
      );
      if (matches.length !== 1) {
        throw new BadRequestError(lib.GENERIC_INVITATION_ERROR);
      }
      invitation = matches[0];
      if (invitation.getString("used_at") !== "") {
        throw new BadRequestError(lib.GENERIC_INVITATION_ERROR);
      }
      const expiresAt = Date.parse(
        invitation.getString("expires_at").replace(" ", "T"),
      );
      if (!Number.isFinite(expiresAt) || expiresAt <= Date.now()) {
        throw new BadRequestError(lib.GENERIC_INVITATION_ERROR);
      }

      const inviterId = invitation.getString("created_by");
      if (inviterId) {
        try {
          inviter = txApp.findRecordById("users", inviterId);
        } catch (err) {
          // Invitations issued by a superuser have no inviter user to link.
          inviter = null;
        }
      }
    }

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

    if (inviter && inviter.id !== user.id) {
      const pair = [inviter.id, user.id].sort();
      const existingContact = txApp.findRecordsByFilter(
        "contacts",
        "user_a = {:a} && user_b = {:b}",
        "",
        1,
        0,
        { a: pair[0], b: pair[1] },
      );
      if (existingContact.length === 0) {
        const contacts = txApp.findCollectionByNameOrId("contacts");
        const contact = new Record(contacts);
        contact.set("user_a", pair[0]);
        contact.set("user_b", pair[1]);
        txApp.save(contact);
      }

      const existingConversation = lib.findDirectConversation(
        txApp,
        inviter.id,
        user.id,
      );
      if (!existingConversation) {
        const conversations = txApp.findCollectionByNameOrId("conversations");
        const conversation = new Record(conversations);
        conversation.set("participants", [inviter.id, user.id]);
        conversation.set("last_activity", lib.pbDateAfter(0));
        txApp.save(conversation);
      }
    }

    if (invitation) {
      invitation.set("used_at", lib.pbDateAfter(0));
      txApp.save(invitation);
    }

    createdUser = user;
  });

  // Empty auth method skips MFA/login-alert email flows that are not part of
  // the MVP. The token is still issued for the newly created record.
  return $apis.recordAuthResponse(e, createdUser, "");
});

// POST /api/seraph/invitations/create (authenticated users)
// Any authenticated user can issue a personal 9-digit code valid for 24
// hours. Only its HMAC is stored; the plain code is returned once and never
// logged. Ownership is derived from the authenticated record, never from the
// request body. This route does not change open registration.
routerAdd(
  "POST",
  "/api/seraph/invitations/create",
  (e) => {
    const lib = require(`${__hooks}/seraph_lib.js`);
    lib.checkInvitationRateLimit(e.app, e.auth.id);

    const code = lib.generateInvitationCode();
    const expiresAt = lib.pbDateAfter(lib.INVITATION_TTL_MS);

    const collection = e.app.findCollectionByNameOrId("invitations");
    const invitation = new Record(collection);
    invitation.set("code_hash", lib.hashInvitationCode(code));
    invitation.set("expires_at", expiresAt);
    invitation.set("revoked", false);
    invitation.set("created_by", e.auth.id);
    e.app.save(invitation);

    e.app.logger().info(
      "Invitation issued",
      "invitationId",
      invitation.id,
      "userId",
      e.auth.id,
    );

    return e.json(200, {
      id: invitation.id,
      code: code,
      expires_at: expiresAt,
    });
  },
  $apis.requireAuth("users"),
);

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

// GET /api/seraph/conversations?page=<n> (authenticated users)
// Returns only conversations where the authenticated user is a participant,
// ordered by most recent activity. For direct conversations it includes the
// public projection of the other participant so the UI can show who invited
// the user without exposing private fields.
routerAdd(
  "GET",
  "/api/seraph/conversations",
  (e) => {
    const lib = require(`${__hooks}/seraph_lib.js`);
    const perPage = lib.CONVERSATIONS_PER_PAGE;
    const query = e.requestInfo().query || {};
    const pageRaw = String(query.page || "1");
    let page = 1;
    if (/^[0-9]{1,6}$/.test(pageRaw)) {
      page = parseInt(pageRaw, 10);
      if (page < 1) {
        page = 1;
      }
    }

    const offset = (page - 1) * perPage;
    const records = e.app.findRecordsByFilter(
      "conversations",
      "participants.id ?= {:uid}",
      "-last_activity,-id",
      perPage + 1,
      offset,
      { uid: e.auth.id },
    );

    const hasMore = records.length > perPage;
    const items = records.slice(0, perPage).map((record) => {
      const participants = record.getStringSlice("participants");
      let peer = null;
      for (let i = 0; i < participants.length; i++) {
        const participantId = participants[i];
        if (participantId && participantId !== e.auth.id) {
          try {
            peer = lib.toPublicUser(
              e.app.findRecordById("users", participantId),
            );
          } catch (err) {
            peer = null;
          }
          break;
        }
      }

      let lastMessage = null;
      const lastMessageId = record.getString("last_message");
      if (lastMessageId) {
        try {
          const message = e.app.findRecordById("messages", lastMessageId);
          lastMessage = {
            id: message.id,
            sender: message.getString("sender"),
            content: message.getString("content"),
            created: message.getString("created"),
          };
        } catch (err) {
          lastMessage = null;
        }
      }

      return {
        id: record.id,
        last_activity: record.getString("last_activity"),
        peer: peer,
        last_message: lastMessage,
      };
    });

    return e.json(200, {
      items: items,
      page: page,
      per_page: perPage,
      has_more: hasMore,
    });
  },
  $apis.requireAuth("users"),
);

// POST /api/seraph/messages/send (authenticated members only)
// Derives the sender from the authenticated session, verifies that the user
// belongs to the conversation and updates the conversation activity
// atomically with the new message. The optional `id` is chosen by the client
// and makes retries idempotent: resending the same id returns the stored
// message instead of creating a duplicate.
routerAdd(
  "POST",
  "/api/seraph/messages/send",
  (e) => {
    const lib = require(`${__hooks}/seraph_lib.js`);
    const body = e.requestInfo().body || {};
    const conversationId = String(body.conversation_id || "").trim();
    const content = typeof body.content === "string" ? body.content.trim() : "";
    const messageId = String(body.id || "").trim();

    if (messageId && !/^[a-z0-9]{15}$/.test(messageId)) {
      throw new BadRequestError("El identificador del mensaje no es válido.");
    }
    if (!conversationId) {
      throw new BadRequestError("La conversación no es válida.");
    }
    if (content.length < 1 || content.length > lib.MESSAGE_MAX_LENGTH) {
      throw new BadRequestError(
        `El mensaje debe tener entre 1 y ${lib.MESSAGE_MAX_LENGTH} caracteres.`,
      );
    }

    let createdMessage = null;
    e.app.runInTransaction((txApp) => {
      let conversation = null;
      try {
        conversation = txApp.findRecordById("conversations", conversationId);
      } catch (err) {
        throw new NotFoundError("La conversación no está disponible.");
      }

      const participants = conversation.getStringSlice("participants");
      if (participants.indexOf(e.auth.id) === -1) {
        throw new ForbiddenError(
          "No tienes permiso para escribir en esta conversación.",
        );
      }

      if (messageId) {
        const existing = txApp.findRecordsByFilter(
          "messages",
          "id = {:id}",
          "",
          1,
          0,
          { id: messageId },
        )[0];
        if (existing) {
          if (
            existing.getString("sender") !== e.auth.id ||
            existing.getString("conversation") !== conversationId ||
            existing.getString("content") !== content
          ) {
            throw new BadRequestError("El identificador del mensaje no es válido.");
          }
          createdMessage = existing;
          return;
        }
      }

      const collection = txApp.findCollectionByNameOrId("messages");
      const message = new Record(collection);
      if (messageId) {
        message.set("id", messageId);
      }
      message.set("conversation", conversationId);
      message.set("sender", e.auth.id);
      message.set("content", content);
      txApp.save(message);

      conversation.set("last_activity", lib.pbDateAfter(0));
      conversation.set("last_message", message.id);
      txApp.save(conversation);

      createdMessage = message;
    });

    return e.json(200, {
      id: createdMessage.id,
      conversation_id: conversationId,
      sender: e.auth.id,
      content: content,
      created: createdMessage.getString("created"),
      pinned: createdMessage.getBool("pinned"),
      pinned_at: createdMessage.getString("pinned_at"),
      reactions: lib.normalizeReactions(createdMessage.get("reactions")),
    });
  },
  $apis.requireAuth("users"),
);

// POST /api/seraph/contacts/request (authenticated users)
// "Enviar solicitud": links the authenticated user with another discoverable
// user by creating the contact pair and the direct conversation if they do not
// exist yet. The operation is idempotent and returns the existing or newly
// created conversation so the client can open the chat immediately. Realtime
// subscribers of both participants receive the new conversation/messages.
routerAdd(
  "POST",
  "/api/seraph/contacts/request",
  (e) => {
    const lib = require(`${__hooks}/seraph_lib.js`);
    const body = e.requestInfo().body || {};
    const targetId = String(body.user_id || "").trim();

    if (!targetId) {
      throw new BadRequestError("El usuario no es válido.");
    }
    if (targetId === e.auth.id) {
      throw new BadRequestError(
        "No puedes enviarte una solicitud a ti mismo.",
      );
    }

    let target = null;
    try {
      target = e.app.findRecordById("users", targetId);
    } catch (err) {
      throw new NotFoundError("El perfil solicitado no está disponible.");
    }
    if (!target.getBool("discoverable")) {
      throw new NotFoundError("El perfil solicitado no está disponible.");
    }

    let conversationId = "";
    let created = false;

    e.app.runInTransaction((txApp) => {
      const pair = [e.auth.id, targetId].sort();
      const existingContact = txApp.findRecordsByFilter(
        "contacts",
        "user_a = {:a} && user_b = {:b}",
        "",
        1,
        0,
        { a: pair[0], b: pair[1] },
      );
      if (existingContact.length === 0) {
        const contacts = txApp.findCollectionByNameOrId("contacts");
        const contact = new Record(contacts);
        contact.set("user_a", pair[0]);
        contact.set("user_b", pair[1]);
        txApp.save(contact);
      }

      const existingConversation = lib.findDirectConversation(
        txApp,
        e.auth.id,
        targetId,
      );
      if (existingConversation) {
        conversationId = existingConversation.id;
        return;
      }

      const conversations = txApp.findCollectionByNameOrId("conversations");
      const conversation = new Record(conversations);
      conversation.set("participants", [e.auth.id, targetId]);
      conversation.set("last_activity", lib.pbDateAfter(0));
      txApp.save(conversation);
      conversationId = conversation.id;
      created = true;
    });

    return e.json(200, {
      conversation_id: conversationId,
      peer: lib.toPublicUser(target),
      created: created,
    });
  },
  $apis.requireAuth("users"),
);

// POST /api/seraph/messages/{id}/reactions (authenticated members only)
// Toggles one emoji reaction for the authenticated user. The reaction map is
// stored as { "<emoji>": ["<userId>", ...] } and updates are broadcast to the
// conversation participants through the existing realtime subscription.
routerAdd(
  "POST",
  "/api/seraph/messages/{id}/reactions",
  (e) => {
    const lib = require(`${__hooks}/seraph_lib.js`);
    const messageId = String(e.request.pathValue("id") || "").trim();
    const body = e.requestInfo().body || {};
    const emoji = typeof body.emoji === "string" ? body.emoji.trim() : "";

    if (!messageId) {
      throw new BadRequestError("El mensaje no es válido.");
    }
    if (
      emoji.length < 1 ||
      emoji.length > 32 ||
      /[\s\u0000-\u001f\u007f]/.test(emoji)
    ) {
      throw new BadRequestError("La reacción no es válida.");
    }

    let result = null;
    e.app.runInTransaction((txApp) => {
      const message = lib.findMessageForMember(txApp, messageId, e.auth.id);
      const reactions = lib.normalizeReactions(message.get("reactions"));
      const users = Array.isArray(reactions[emoji])
        ? reactions[emoji].slice()
        : [];
      const index = users.indexOf(e.auth.id);

      if (index === -1) {
        if (
          !reactions[emoji] &&
          Object.keys(reactions).length >= lib.MESSAGE_MAX_REACTIONS
        ) {
          throw new BadRequestError(
            "El mensaje ya tiene demasiadas reacciones distintas.",
          );
        }
        users.push(e.auth.id);
      } else {
        users.splice(index, 1);
      }

      if (users.length === 0) {
        delete reactions[emoji];
      } else {
        reactions[emoji] = users;
      }

      message.set("reactions", reactions);
      txApp.save(message);
      result = { id: message.id, reactions: reactions };
    });

    return e.json(200, result);
  },
  $apis.requireAuth("users"),
);

// POST /api/seraph/messages/{id}/pin (authenticated members only)
// Pins or unpins a message for the whole conversation. The number of pinned
// messages per conversation is capped to keep the pinned summary useful.
routerAdd(
  "POST",
  "/api/seraph/messages/{id}/pin",
  (e) => {
    const lib = require(`${__hooks}/seraph_lib.js`);
    const messageId = String(e.request.pathValue("id") || "").trim();
    const body = e.requestInfo().body || {};

    if (!messageId) {
      throw new BadRequestError("El mensaje no es válido.");
    }
    if (typeof body.pinned !== "boolean") {
      throw new BadRequestError("El estado de fijado no es válido.");
    }

    let result = null;
    e.app.runInTransaction((txApp) => {
      const message = lib.findMessageForMember(txApp, messageId, e.auth.id);

      if (body.pinned && !message.getBool("pinned")) {
        const conversationId = message.getString("conversation");
        const pinnedMessages = txApp.findRecordsByFilter(
          "messages",
          "conversation = {:conversation} && pinned = true",
          "",
          lib.PINNED_MESSAGES_MAX + 1,
          0,
          { conversation: conversationId },
        );
        if (pinnedMessages.length >= lib.PINNED_MESSAGES_MAX) {
          throw new BadRequestError(
            `Puedes fijar hasta ${lib.PINNED_MESSAGES_MAX} mensajes por conversación.`,
          );
        }
      }

      message.set("pinned", body.pinned);
      message.set("pinned_at", body.pinned ? lib.pbDateAfter(0) : "");
      txApp.save(message);
      result = {
        id: message.id,
        pinned: message.getBool("pinned"),
        pinned_at: message.getString("pinned_at"),
      };
    });

    return e.json(200, result);
  },
  $apis.requireAuth("users"),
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
