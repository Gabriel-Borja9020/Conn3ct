/// <reference path="../pb_data/types.d.ts" />

// Shared helpers for the Seraph Conn3ct server hooks.
//
// PocketBase executes each hook callback in an isolated JS runtime, so
// top-level declarations in seraph.pb.js are not visible inside callbacks.
// Handlers load this module with require(`${__hooks}/seraph_lib.js`).

const INVITATION_CODE_LENGTH = 9;
const INVITATION_TTL_MS = 24 * 60 * 60 * 1000;
const REGISTER_WINDOW_MS = 15 * 60 * 1000;
const REGISTER_MAX_ATTEMPTS = 30;
const GENERIC_INVITATION_ERROR = "La invitación no es válida o ya no está disponible.";
const RATE_LIMIT_TABLE = "seraph_rate_limits";
const USER_SEARCH_PER_PAGE = 5;
const INVITATION_CREATE_WINDOW_MS = 60 * 60 * 1000;
const INVITATION_CREATE_MAX_ATTEMPTS = 10;
const CONVERSATIONS_PER_PAGE = 20;
const MESSAGE_MAX_LENGTH = 2000;
const MESSAGE_MAX_REACTIONS = 8;
const PINNED_MESSAGES_MAX = 20;

function getInvitationPepper() {
  const pepper = $os.getenv("SERAPH_INVITATION_PEPPER");
  if (!pepper || pepper.length < 32) {
    $app.logger().error("SERAPH_INVITATION_PEPPER is missing or shorter than 32 characters");
    throw new InternalServerError("El servicio no está configurado correctamente.");
  }
  return pepper;
}

function hashInvitationCode(code) {
  return $security.hs256(code, getInvitationPepper());
}

function pbDateAfter(ms) {
  // PocketBase default date layout: YYYY-MM-DD HH:mm:ss.SSSZ (UTC).
  return new Date(Date.now() + ms).toISOString().replace("T", " ");
}

function normalizeInvitationCode(raw) {
  if (typeof raw !== "string") {
    return "";
  }
  return raw.replace(/\s+/g, "");
}

// Public projection of a user record. Never include email, auth fields,
// verification flags or administrative data (PROJECT_SPEC.md §3.3).
function toPublicUser(record) {
  return {
    id: record.id,
    public_id: record.getString("public_id"),
    display_name: record.getString("display_name"),
    bio: record.getString("bio"),
    avatar: record.getString("avatar"),
  };
}

// Finds a direct conversation that contains both users. PocketBase does not
// evaluate two `?=` conditions over the same multi-relation in one filter, so
// we query by one participant and verify the second one in code.
function findDirectConversation(app, userA, userB) {
  const records = app.findRecordsByFilter(
    "conversations",
    "participants.id ?= {:uid}",
    "-last_activity,-id",
    500,
    0,
    { uid: userA },
  );
  for (let i = 0; i < records.length; i++) {
    const participants = records[i].getStringSlice("participants");
    if (
      participants.indexOf(userA) !== -1 &&
      participants.indexOf(userB) !== -1
    ) {
      return records[i];
    }
  }
  return null;
}

function isValidInvitationCode(code) {
  return /^[0-9]{9}$/.test(code);
}

// Normalizes the JSON value stored in `messages.reactions`. The map shape is
// { "<emoji>": ["<userId>", ...] }; invalid or empty entries are discarded so a
// malformed value can never break the chat.
// PocketBase returns JSON fields from record.get() as the raw UTF-8 bytes of
// the stored JSON (a JS array of byte values). This decodes them into a plain
// JS value before normalizing.
function parseJsonField(raw) {
  if (raw && typeof raw === "object" && !Array.isArray(raw)) {
    return raw;
  }
  let text = "";
  if (typeof raw === "string") {
    text = raw;
  } else if (Array.isArray(raw)) {
    let binary = "";
    for (let i = 0; i < raw.length; i++) {
      binary += String.fromCharCode(raw[i] & 0xff);
    }
    try {
      text = decodeURIComponent(escape(binary));
    } catch (err) {
      text = binary;
    }
  }
  if (!text) {
    return null;
  }
  try {
    return JSON.parse(text);
  } catch (err) {
    return null;
  }
}

function normalizeReactions(raw) {
  const result = {};
  const value = parseJsonField(raw);
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    return result;
  }
  Object.keys(value).forEach((emoji) => {
    const usersRaw = value[emoji];
    if (!Array.isArray(usersRaw)) {
      return;
    }
    const users = [];
    usersRaw.forEach((userId) => {
      const id = String(userId || "").trim();
      if (id && users.indexOf(id) === -1) {
        users.push(id);
      }
    });
    if (users.length > 0) {
      result[emoji] = users;
    }
  });
  return result;
}

// Loads a message and verifies that the authenticated user belongs to its
// conversation. Used by the reaction and pin routes.
function findMessageForMember(app, messageId, userId) {
  let message = null;
  try {
    message = app.findRecordById("messages", messageId);
  } catch (err) {
    throw new NotFoundError("El mensaje no está disponible.");
  }

  let conversation = null;
  try {
    conversation = app.findRecordById(
      "conversations",
      message.getString("conversation"),
    );
  } catch (err) {
    throw new NotFoundError("El mensaje no está disponible.");
  }

  const participants = conversation.getStringSlice("participants");
  if (participants.indexOf(userId) === -1) {
    throw new ForbiddenError(
      "No tienes permiso para modificar este mensaje.",
    );
  }
  return message;
}

function generateInvitationCode() {
  const firstDigit = $security.randomStringWithAlphabet(1, "123456789");
  const rest = $security.randomStringWithAlphabet(
    INVITATION_CODE_LENGTH - 1,
    "0123456789",
  );
  return firstDigit + rest;
}

// Rate limiting is persisted in the auxiliary database so that it is shared
// across all JSVM runtimes and survives restarts.
function checkRegisterRateLimit(app, ip) {
  const now = Date.now();
  const cutoff = now - REGISTER_WINDOW_MS;
  const key = String(ip || "unknown").slice(0, 128);

  app.auxRunInTransaction((txApp) => {
    txApp
      .auxDB()
      .newQuery(`DELETE FROM ${RATE_LIMIT_TABLE} WHERE attempt_at < {:cutoff}`)
      .bind({ cutoff: cutoff })
      .execute();

    const row = new DynamicModel({ count: 0 });
    txApp
      .auxDB()
      .newQuery(
        `SELECT COUNT(*) AS count FROM ${RATE_LIMIT_TABLE} WHERE limit_key = {:key} AND attempt_at >= {:cutoff}`,
      )
      .bind({ key: key, cutoff: cutoff })
      .one(row);

    if (Number(row.count) >= REGISTER_MAX_ATTEMPTS) {
      throw new TooManyRequestsError(
        "Demasiados intentos. Espera unos minutos antes de intentarlo de nuevo.",
      );
    }

    txApp
      .auxDB()
      .newQuery(
        `INSERT INTO ${RATE_LIMIT_TABLE} (limit_key, attempt_at) VALUES ({:key}, {:now})`,
      )
      .bind({ key: key, now: now })
      .execute();
  });
}

// Personal invitation codes can be issued by authenticated users via
// `/api/seraph/invitations/create`. Limit abuse per account using the same
// persistent auxiliary rate-limit table as registration.
function checkInvitationRateLimit(app, userId) {
  const now = Date.now();
  const cutoff = now - INVITATION_CREATE_WINDOW_MS;
  const key = "invite:" + String(userId || "unknown").slice(0, 121);

  app.auxRunInTransaction((txApp) => {
    txApp
      .auxDB()
      .newQuery(`DELETE FROM ${RATE_LIMIT_TABLE} WHERE attempt_at < {:cutoff}`)
      .bind({ cutoff: cutoff })
      .execute();

    const row = new DynamicModel({ count: 0 });
    txApp
      .auxDB()
      .newQuery(
        `SELECT COUNT(*) AS count FROM ${RATE_LIMIT_TABLE} WHERE limit_key = {:key} AND attempt_at >= {:cutoff}`,
      )
      .bind({ key: key, cutoff: cutoff })
      .one(row);

    if (Number(row.count) >= INVITATION_CREATE_MAX_ATTEMPTS) {
      throw new TooManyRequestsError(
        "Has generado demasiadas invitaciones. Espera antes de intentarlo de nuevo.",
      );
    }

    txApp
      .auxDB()
      .newQuery(
        `INSERT INTO ${RATE_LIMIT_TABLE} (limit_key, attempt_at) VALUES ({:key}, {:now})`,
      )
      .bind({ key: key, now: now })
      .execute();
  });
}

module.exports = {
  INVITATION_TTL_MS,
  GENERIC_INVITATION_ERROR,
  RATE_LIMIT_TABLE,
  USER_SEARCH_PER_PAGE,
  INVITATION_CREATE_MAX_ATTEMPTS,
  CONVERSATIONS_PER_PAGE,
  MESSAGE_MAX_LENGTH,
  MESSAGE_MAX_REACTIONS,
  PINNED_MESSAGES_MAX,
  getInvitationPepper,
  hashInvitationCode,
  pbDateAfter,
  normalizeInvitationCode,
  isValidInvitationCode,
  normalizeReactions,
  findMessageForMember,
  toPublicUser,
  findDirectConversation,
  generateInvitationCode,
  checkRegisterRateLimit,
  checkInvitationRateLimit,
};
