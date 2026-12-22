import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import assert from 'node:assert/strict';
import test from 'node:test';

const file = name => new URL(name, import.meta.url);
const cli = fileURLToPath(file('check.mjs'));
function expect(input, status, report) {
  const run = spawnSync(process.execPath, [cli], { input, encoding: 'utf8' });
  assert.equal(run.status, status);
  assert.equal(run.stderr, '');
  assert.deepEqual(JSON.parse(run.stdout), report);
}

test('clean export', () => expect(readFileSync(file('ok.json')), 0, { kind: 'Clean' }));
test('original value incorrectly retained', () =>
  expect(readFileSync(file('mismatch.json')), 1, { kind: 'ChangedText', row: 2, column: 2 }));
test('no decoded input appears in diagnostics', () => {
  for (const data of ['{"private":"never echo"}', '{', Buffer.from([0xff])]) {
    expect(data, 2, { kind: 'InvalidInput' });
  }
});
test('reject a bad mask before comparing rows', () => {
  const req = JSON.parse(readFileSync(file('ok.json'), 'utf8'));
  req.skip_cells[1].pop();
  req.output = [];
  expect(JSON.stringify(req), 2, { kind: 'InvalidMask', row: 2 });
});
