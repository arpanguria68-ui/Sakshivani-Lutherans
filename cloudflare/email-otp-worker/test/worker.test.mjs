import assert from 'node:assert/strict';
import test from 'node:test';

import worker from '../src/index.ts';

function createMemoryKv() {
  const store = new Map();
  return {
    store,
    async get(key) {
      return store.has(key) ? store.get(key) : null;
    },
    async put(key, value) {
      store.set(key, String(value));
    },
    async delete(key) {
      store.delete(key);
    },
  };
}

function makeEnv(kv) {
  return {
    OTP_KV: kv,
    RESEND_API_KEY: 'test-key-never-real',
    RESEND_FROM: 'noreply@example.com',
    FIREBASE_CLIENT_EMAIL: 'svc@example.iam.gserviceaccount.com',
    FIREBASE_PRIVATE_KEY: '',
  };
}

function post(path, body, headers = {}) {
  return new Request(`https://worker.example${path}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', ...headers },
    body: typeof body === 'string' ? body : JSON.stringify(body),
  });
}

test('rejects oversized body on /send-code with 413', async () => {
  const kv = createMemoryKv();
  const huge = JSON.stringify({ email: `${'a'.repeat(1200)}@example.com` });
  const res = await worker.fetch(post('/send-code', huge), makeEnv(kv));
  assert.equal(res.status, 413);
  assert.equal(res.headers.get('Cache-Control'), 'no-store');
  assert.equal(res.headers.get('X-Content-Type-Options'), 'nosniff');
  assert.deepEqual(await res.json(), { error: 'payload-too-large' });
  assert.equal(kv.store.size, 0);
});

test('rejects malformed JSON and non-object JSON with 400', async () => {
  const kv = createMemoryKv();
  const r1 = await worker.fetch(post('/send-code', '{bad'), makeEnv(kv));
  assert.equal(r1.status, 400);
  assert.deepEqual(await r1.json(), { error: 'invalid-json' });

  const r2 = await worker.fetch(post('/send-code', JSON.stringify(['a@b.com'])), makeEnv(kv));
  assert.equal(r2.status, 400);
  assert.deepEqual(await r2.json(), { error: 'invalid-request' });
});

test('rejects invalid types and overlong emails on /send-code', async () => {
  const kv = createMemoryKv();
  const r1 = await worker.fetch(post('/send-code', { email: 12345 }), makeEnv(kv));
  assert.equal(r1.status, 400);
  assert.deepEqual(await r1.json(), { error: 'invalid-email' });

  const overlong = `${'a'.repeat(250)}@b.com`;
  const r2 = await worker.fetch(post('/send-code', { email: overlong }), makeEnv(kv));
  assert.equal(r2.status, 400);
  assert.deepEqual(await r2.json(), { error: 'invalid-email' });
});

test('rejects non-6-digit OTP codes without burning verify attempts', async () => {
  const kv = createMemoryKv();
  await kv.put('otp:user@example.com', '123456');

  const r1 = await worker.fetch(
    post('/verify-code', { email: 'user@example.com', code: '12345' }),
    makeEnv(kv),
  );
  assert.equal(r1.status, 400);
  assert.deepEqual(await r1.json(), { error: 'invalid-code-format' });
  assert.equal(await kv.get('verify-attempts:user@example.com'), null);

  const r2 = await worker.fetch(
    post('/verify-code', { email: 'user@example.com', code: '12ab56' }),
    makeEnv(kv),
  );
  assert.equal(r2.status, 400);
  assert.deepEqual(await r2.json(), { error: 'invalid-code-format' });
  assert.equal(await kv.get('verify-attempts:user@example.com'), null);
});

test('sanitizes Resend error body on 502 instead of leaking internal details', async () => {
  const origFetch = globalThis.fetch;
  globalThis.fetch = async () =>
    new Response('secret internal upstream trace', { status: 500 });
  try {
    const kv = createMemoryKv();
    const res = await worker.fetch(
      post('/send-code', { email: 'user@example.com' }),
      makeEnv(kv),
    );
    assert.equal(res.status, 502);
    const body = await res.json();
    assert.deepEqual(body, { error: 'send-failed' });
    assert.equal('message' in body, false);
  } finally {
    globalThis.fetch = origFetch;
  }
});

test('locks out after 5 wrong 6-digit attempts and keeps headers non-cacheable', async () => {
  const kv = createMemoryKv();
  await kv.put('otp:user@example.com', '654321');
  const env = makeEnv(kv);

  for (let i = 0; i < 5; i++) {
    const res = await worker.fetch(
      post('/verify-code', { email: 'user@example.com', code: '000000' }),
      env,
    );
    assert.equal(res.status, 401);
    assert.equal(res.headers.get('Cache-Control'), 'no-store');
  }
  const locked = await worker.fetch(
    post('/verify-code', { email: 'user@example.com', code: '654321' }),
    env,
  );
  assert.equal(locked.status, 429);
  assert.equal(locked.headers.get('Retry-After'), '900');
  assert.ok(locked.headers.get('X-Request-Id'));
  assert.deepEqual(await locked.json(), { error: 'too-many-attempts' });
});

test('GET /health returns ok with request id header', async () => {
  const kv = createMemoryKv();
  const res = await worker.fetch(
    new Request('https://worker.example/health', { method: 'GET' }),
    makeEnv(kv),
  );
  assert.equal(res.status, 200);
  assert.ok(res.headers.get('X-Request-Id'));
  assert.deepEqual(await res.json(), { ok: true, service: 'sakshivani-email-otp' });
});

test('rate-limited /send-code returns 429 with Retry-After header', async () => {
  const kv = createMemoryKv();
  await kv.put('rate:send:email:user@example.com', '3');
  const res = await worker.fetch(
    post('/send-code', { email: 'user@example.com' }),
    makeEnv(kv),
  );
  assert.equal(res.status, 429);
  assert.equal(res.headers.get('Retry-After'), '3600');
  assert.deepEqual(await res.json(), { error: 'rate-limited' });
});
