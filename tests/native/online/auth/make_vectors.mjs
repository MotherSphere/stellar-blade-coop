// Run from the repository root: node tests/native/online/auth/make_vectors.mjs > tests/native/online/auth/vectors.h
// Its output is committed; jwt_test.cpp reads it. Run it again only to change a vector.
// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Makes the ES256 test vectors of online/auth/jwt.h with Node's built-in crypto. The P-256 key is made for this run
// and stays in memory: only its public half is printed. Each signed vector is checked with crypto.verify first.
import { generateKeyPairSync, sign, verify } from 'node:crypto';

const { privateKey, publicKey } = generateKeyPairSync('ec', { namedCurve: 'P-256' });
const pub = publicKey.export({ format: 'jwk' });
const other = generateKeyPairSync('ec', { namedCurve: 'P-384' }).publicKey.export({ format: 'jwk' });

const b64 = (text) => Buffer.from(text).toString('base64url');
const header = (fields = '"alg":"ES256","kid":"test-1","typ":"JWT"') => `{${fields}}`;
// JSON written by hand: the sub 76561198000000009 does not fit a JavaScript number.
const payload = ({ iss = '"https://auth.stellarbladeonline.com"', aud = '"sbo-peer"', sub = '"76561198000000009"',
                   iat = 1795046400, exp = 1795089600 } = {}) =>
  `{"iss":${iss},"aud":${aud},"sub":${sub},"iat":${iat},"exp":${exp}}`;

function jwt(head, body) {
  const input = `${b64(head)}.${b64(body)}`;
  const signature = sign('sha256', Buffer.from(input), { key: privateKey, dsaEncoding: 'ieee-p1363' });
  if (signature.length !== 64 ||
      !verify('sha256', Buffer.from(input), { key: publicKey, dsaEncoding: 'ieee-p1363' }, signature)) {
    console.error('make_vectors: a signature did not verify');
    process.exit(1);
  }
  return { text: `${input}.${signature.toString('base64url')}`, input, signature };
}

const good = jwt(header(), payload());
const apiToken = jwt(header(), payload({ aud: '"sbo-api"' })).text;
const testKey = { kty: 'EC', crv: 'P-256', kid: 'test-1', x: pub.x, y: pub.y, use: 'sig', alg: 'ES256',
                  key_ops: ['verify'], ext: true };
const out = {
  kTestKid: 'test-1',
  kTestX: pub.x,
  kTestY: pub.y,
  kGood: good.text,
  kGoodSigningInput: good.input,
  kGoodSignatureHex: good.signature.toString('hex'),
  kWrongAud: jwt(header(), payload({ aud: '"sbo-api"' })).text,
  kWrongIss: jwt(header(), payload({ iss: '"https://example.com"' })).text,
  kAudArray: jwt(header(), payload({ aud: '["sbo-peer"]' })).text,
  kSubNumber: jwt(header(), payload({ sub: '76561198000000009' })).text,
  kAlgHs256: jwt(header('"alg":"HS256","kid":"test-1","typ":"JWT"'), payload()).text,
  kNoKid: jwt(header('"alg":"ES256","typ":"JWT"'), payload()).text,
  kLongLife: jwt(header(), payload({ exp: 1795046400 + 46801 })).text,
  kApiToken: apiToken,
  kLoginOk: `{"token":"${apiToken}","proof":"${good.text}","expires_at":1795089600}`,
  kJwks: JSON.stringify({ keys: [testKey, { kty: 'RSA', kid: 'r', n: 'AQAB', e: 'AQAB' },
                                 { kty: 'EC', crv: 'P-384', kid: 'p384', x: other.x, y: other.y }] }),
};

const lines = [
  '// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors',
  '// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later',
  '// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.',
  '// Made by tests/native/online/auth/make_vectors.mjs with a throwaway P-256 key; edit that script, not this file.',
  '// Test data only: no server ever signed these.',
  '#pragma once',
  '',
  'namespace vectors {',
  '',
];
for (const [name, value] of Object.entries(out))
  lines.push(`constexpr char ${name}[] = R"vec(${value})vec";`);
lines.push('', '} // namespace vectors', '');
process.stdout.write(lines.join('\n'));
