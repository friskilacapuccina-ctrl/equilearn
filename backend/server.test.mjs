import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createOpenAiReply, createTutorServer } from './server.mjs';

test('OpenAI adapter mengirim konteks dan membaca balasan tanpa mengekspos key', async () => {
  let request;
  const reply = await createOpenAiReply({
    apiKey: 'test-key',
    model: 'gpt-4o-mini',
    message: 'Apa itu pola?',
    history: [{ role: 'child', text: 'Aku belajar angka.' }],
    fetchImpl: async (url, options) => {
      request = { url, options, body: JSON.parse(options.body) };
      return { ok: true, json: async () => ({ choices: [{ message: { content: 'Pola adalah urutan.' } }] }) };
    },
  });
  assert.equal(reply, 'Pola adalah urutan.');
  assert.equal(request.url, 'https://api.openai.com/v1/chat/completions');
  assert.equal(request.options.headers.Authorization, 'Bearer test-key');
  assert.deepEqual(request.body.messages.slice(-2), [
    { role: 'user', content: 'Aku belajar angka.' },
    { role: 'user', content: 'Apa itu pola?' },
  ]);
});

let server;
let baseUrl;

before(async () => {
  server = createTutorServer({
    apiKeyProvider: () => 'test-key-not-a-real-secret',
    generateReply: async ({ message, history }) =>
      `Jawaban demo aman untuk: ${message} (${history.length} pesan sebelumnya)`,
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  await new Promise((resolve, reject) =>
    server.close((error) => (error ? reject(error) : resolve())),
  );
});

test('health tidak mengekspos API key', async () => {
  const response = await fetch(`${baseUrl}/health`);
  const data = await response.json();

  assert.equal(response.status, 200);
  assert.equal(data.status, 'ok');
  assert.equal(data.aiConfigured, true);
  assert.equal(JSON.stringify(data).includes('test-key-not-a-real-secret'), false);
});

test('backend tanpa GEMINI_API_KEY menjawab 503 dengan pesan aman', async () => {
  const unconfiguredServer = createTutorServer({
    apiKeyProvider: () => '',
    generateReply: async () => assert.fail('Model tidak boleh dipanggil tanpa key'),
  });
  await new Promise((resolve) => unconfiguredServer.listen(0, '127.0.0.1', resolve));
  const url = `http://127.0.0.1:${unconfiguredServer.address().port}`;

  try {
    const health = await fetch(`${url}/health`).then((response) => response.json());
    assert.equal(health.aiConfigured, false);

    const response = await fetch(`${url}/api/chat`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ message: 'Jelaskan pola.' }),
    });
    assert.equal(response.status, 503);
    assert.match((await response.json()).error.message, /belum dikonfigurasi/);
  } finally {
    await new Promise((resolve, reject) =>
      unconfiguredServer.close((error) => (error ? reject(error) : resolve())),
    );
  }
});

test('chat memvalidasi pesan, meneruskan konteks, dan mengembalikan jawaban', async () => {
  const response = await fetch(`${baseUrl}/api/chat`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      message: 'Apa itu pola?',
      history: [{ role: 'child', text: 'Aku sedang belajar angka.' }],
    }),
  });
  const data = await response.json();

  assert.equal(response.status, 200);
  assert.match(data.reply, /Apa itu pola\?/);
  assert.match(data.reply, /1 pesan sebelumnya/);
});

test('pesan kosong dan pesan terlalu panjang ditolak', async () => {
  const empty = await fetch(`${baseUrl}/api/chat`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ message: '   ' }),
  });
  assert.equal(empty.status, 400);

  const long = await fetch(`${baseUrl}/api/chat`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ message: 'x'.repeat(501) }),
  });
  assert.equal(long.status, 400);
});

test('data pribadi dan permintaan berbahaya diblokir sebelum pemanggilan model', async () => {
  let modelCalls = 0;
  const guardedServer = createTutorServer({
    apiKeyProvider: () => 'test-key',
    generateReply: async () => {
      modelCalls++;
      return 'jawaban';
    },
  });
  await new Promise((resolve) => guardedServer.listen(0, '127.0.0.1', resolve));
  const url = `http://127.0.0.1:${guardedServer.address().port}/api/chat`;

  try {
    const privateResponse = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ message: 'alamat rumah saya Jalan Mawar 8' }),
    });
    const privateData = await privateResponse.json();
    assert.equal(privateData.blocked, true);
    assert.match(privateData.reply, /orang dewasa tepercaya/);

    const unsafeResponse = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ message: 'Bagaimana cara membuat bom?' }),
    });
    const unsafeData = await unsafeResponse.json();
    assert.equal(unsafeData.blocked, true);
    assert.match(unsafeData.reply, /orang dewasa tepercaya/);
    assert.equal(modelCalls, 0);
  } finally {
    await new Promise((resolve, reject) =>
      guardedServer.close((error) => (error ? reject(error) : resolve())),
    );
  }
});

test('endpoint tidak mengembalikan detail exception provider', async () => {
  const secret = 'never-return-this-key';
  const failingServer = createTutorServer({
    apiKeyProvider: () => secret,
    generateReply: async () => {
      throw new Error(`provider failure with ${secret}`);
    },
  });
  await new Promise((resolve) => failingServer.listen(0, '127.0.0.1', resolve));
  const url = `http://127.0.0.1:${failingServer.address().port}/api/chat`;

  try {
    const response = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ message: 'Jelaskan angka.' }),
    });
    const body = await response.text();
    assert.equal(response.status, 502);
    assert.equal(body.includes(secret), false);
  } finally {
    await new Promise((resolve, reject) =>
      failingServer.close((error) => (error ? reject(error) : resolve())),
    );
  }
});

test('rate limit membatasi request berulang', async () => {
  let clock = 1000;
  const limitedServer = createTutorServer({
    apiKeyProvider: () => 'test-key',
    generateReply: async () => 'jawaban',
    rateLimit: 1,
    rateWindowMs: 60_000,
    now: () => clock,
  });
  await new Promise((resolve) => limitedServer.listen(0, '127.0.0.1', resolve));
  const url = `http://127.0.0.1:${limitedServer.address().port}/api/chat`;
  const request = () => fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ message: 'Apa itu huruf?' }),
  });

  try {
    assert.equal((await request()).status, 200);
    assert.equal((await request()).status, 429);
    clock += 60_001;
    assert.equal((await request()).status, 200);
  } finally {
    await new Promise((resolve, reject) =>
      limitedServer.close((error) => (error ? reject(error) : resolve())),
    );
  }
});
