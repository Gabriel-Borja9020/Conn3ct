// Prueba de integración contra un PocketBase TEMPORAL (crea cuentas y mensajes).
// Uso: node backend/test/integration.mjs http://127.0.0.1:8097
import assert from 'node:assert/strict';

const base = process.argv[2];
if (!base) throw new Error('Indica la dirección de un PocketBase temporal.');
if (new URL(base).port === '8090') throw new Error('No uses el servidor real.');

const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
let checks = 0;
const ok = (value, text) => { assert.ok(value, text); checks++; console.log('✓', text); };

async function call(path, { method = 'GET', body, token } = {}) {
  const form = body instanceof FormData;
  const response = await fetch(base + path, {
    method,
    headers: { ...(token && { authorization: token }), ...(body && !form && { 'content-type': 'application/json' }) },
    body: form ? body : body && JSON.stringify(body),
  });
  return { status: response.status, data: await response.json().catch(() => ({})) };
}
async function user(name) {
  const tag = name + Math.random().toString(36).slice(2, 9);
  const { status, data } = await call('/api/seraph/register', { method: 'POST', body: { email: `${tag}@example.com`, password: 'clave-de-prueba', display_name: name, public_id: tag } });
  assert.equal(status, 200, JSON.stringify(data));
  return { id: data.record.id, token: data.token, tag };
}
async function realtime(token, topics) {
  const events = [];
  const abort = new AbortController();
  const response = await fetch(base + '/api/realtime', { signal: abort.signal });
  const reader = response.body.pipeThrough(new TextDecoderStream()).getReader();
  let buffer = '';
  const connected = Promise.withResolvers();
  (async () => {
    try {
      for (;;) {
        const { value, done } = await reader.read();
        if (done) return;
        buffer += value;
        for (let end; (end = buffer.indexOf('\n\n')) >= 0; buffer = buffer.slice(end + 2)) {
          const fields = Object.fromEntries(buffer.slice(0, end).split('\n').map((line) => [line.slice(0, line.indexOf(':')), line.slice(line.indexOf(':') + 1)]));
          if (fields.event === 'PB_CONNECT') connected.resolve(fields.id);
          else events.push({ topic: fields.event, ...JSON.parse(fields.data) });
        }
      }
    } catch { /* cierre voluntario */ }
  })();
  const { status } = await call('/api/realtime', { method: 'POST', token, body: { clientId: await connected.promise, subscriptions: topics } });
  assert.equal(status, 204);
  return { events, close: () => abort.abort() };
}

const [ana, luis, eva] = [await user('ana'), await user('luis'), await user('eva')];
const asked = await call('/api/seraph/contacts/request', { method: 'POST', token: ana.token, body: { user_id: luis.id } });
const conversation = asked.data.conversation_id;
ok(conversation, 'La solicitud crea la conversación');

const topics = ['messages/*', 'conversations/*', 'presence/*'];
const live = await realtime(luis.token, topics);
const outsider = await realtime(eva.token, topics);
const send = (who, content, id) => call('/api/seraph/messages/send', { method: 'POST', token: who.token, body: { conversation_id: conversation, content, ...(id && { id }) } });

const id = 'v5prueba' + Math.random().toString(36).slice(2, 9).padEnd(7, '0');
const first = await send(ana, 'Hola', id);
ok(first.status === 200 && first.data.id === id && first.data.created, 'El mensaje se guarda con fecha');
ok((await send(ana, 'Hola', id)).data.id === id, 'Reenviar el mismo identificador no falla');
ok((await send(luis, 'Hola', id)).status === 400, 'Otra persona no puede reutilizar el identificador');
ok((await send(eva, 'Intrusa')).status === 403, 'Una persona ajena no puede escribir');
ok((await call('/api/collections/messages/records', { method: 'POST', token: ana.token, body: { conversation, sender: luis.id, content: 'x' } })).status >= 400, 'No se puede suplantar al remitente por la API nativa');

const list = async (who, query = '') => (await call(`/api/collections/messages/records?sort=-created,-id&${query}`, { token: who.token })).data.items;
ok((await list(luis)).length === 1, 'El reenvío no duplicó el mensaje');
ok((await list(eva)).length === 0, 'Una persona ajena no lee los mensajes');

const react = (who) => call(`/api/seraph/messages/${id}/reactions`, { method: 'POST', token: who.token, body: { emoji: '👍' } });
await react(ana);
ok((await react(luis)).data.reactions['👍'].length === 2, 'Las reacciones de dos personas se acumulan');
ok(!(await react(ana)).data.reactions['👍'].includes(ana.id), 'Quitar una reacción conserva la ajena');
ok((await react(eva)).status === 403, 'Una persona ajena no puede reaccionar');
ok((await call(`/api/seraph/messages/${id}/pin`, { method: 'POST', token: luis.token, body: { pinned: true } })).data.pinned, 'Fijar funciona');
const stored = (await list(ana))[0];
ok(stored.pinned && stored.pinned_at && stored.reactions['👍'][0] === luis.id, 'Reacciones y fijado persisten');
await call(`/api/seraph/messages/${id}/pin`, { method: 'POST', token: ana.token, body: { pinned: false } });
ok(!(await list(ana))[0].pinned, 'Dejar de fijar funciona');

const beat = (who, active) => call('/api/seraph/presence', { method: 'POST', token: who?.token, body: { active } });
ok((await beat(null, true)).status === 401, 'La presencia exige sesión');
ok((await beat(ana, 'sí')).status === 400, 'La presencia valida el estado');
await beat(ana, true);
const presence = async (who) => (await call(`/api/collections/presence/records?filter=${encodeURIComponent(`user="${ana.id}"`)}`, { token: who.token })).data.items;
const before = (await presence(luis))[0];
ok(before.last_seen_at && before.last_active_at, 'Un contacto ve la presencia');
ok((await presence(eva)).length === 0, 'Quien no es contacto no ve la presencia');
await wait(20);
await beat(ana, false);
const after = (await presence(luis))[0];
ok(after.last_seen_at > before.last_seen_at && after.last_active_at === before.last_active_at, 'Un latido inactivo no cambia la última actividad');
ok((await call(`/api/collections/presence/records/${after.id}`, { method: 'PATCH', token: ana.token, body: { last_active_at: '2030-01-01 00:00:00Z' } })).status >= 400, 'La presencia no se puede falsear');

const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64');
const upload = (who, target, bytes, type, name) => { const form = new FormData(); form.append('avatar', new Blob([bytes], { type }), name); return call(`/api/collections/users/records/${target}`, { method: 'PATCH', token: who.token, body: form }); };
const photo = await upload(ana, ana.id, png, 'image/png', 'a.png');
ok(photo.status === 200 && photo.data.avatar, 'La foto de perfil se guarda');
ok((await upload(luis, ana.id, png, 'image/png', 'a.png')).status === 404, 'Nadie cambia la foto de otra persona');
ok((await upload(ana, ana.id, Buffer.from('texto'), 'image/png', 'a.png')).status === 400, 'Se rechaza un archivo que no es imagen');
ok((await upload(ana, ana.id, Buffer.concat([png, Buffer.alloc(6 * 1024 * 1024)]), 'image/png', 'a.png')).status === 400, 'Se rechaza una imagen de más de 5 MB');
ok((await fetch(`${base}/api/files/users/${ana.id}/${photo.data.avatar}?thumb=200x200`)).status === 200, 'La miniatura se descarga');
const peer = (await call('/api/seraph/conversations', { token: luis.token })).data.items[0].peer;
ok(peer.avatar === photo.data.avatar && !('email' in peer), 'La otra persona recibe la foto y no el correo');

for (let i = 0; i < 7; i++) await send(i % 2 ? ana : luis, `Mensaje ${i}`);
const all = await list(ana, 'perPage=50');
const paged = [];
for (let last; ;) {
  const filter = last ? `conversation="${conversation}" && (created < "${last.created}" || (created = "${last.created}" && id < "${last.id}"))` : `conversation="${conversation}"`;
  const page = await list(ana, `perPage=3&filter=${encodeURIComponent(filter)}`);
  if (!page.length) break;
  paged.push(...page);
  last = page.at(-1);
}
assert.deepEqual(paged.map((m) => m.id), all.map((m) => m.id));
ok(paged.length === 8, 'La paginación por cursor no repite ni omite mensajes');

await wait(300);
const seen = (topic, action) => live.events.filter((event) => event.topic === topic && event.action === action).length;
ok(seen('messages/*', 'create') === 8 && seen('messages/*', 'update') >= 5, 'Mensajes, reacciones y fijados llegan en tiempo real');
ok(seen('presence/*', 'create') + seen('presence/*', 'update') >= 2, 'La presencia llega en tiempo real');
ok(outsider.events.length === 0, 'Una persona ajena no recibe ningún evento');
live.close();
outsider.close();
console.log(`${checks} comprobaciones correctas`);
