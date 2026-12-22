// Node.js 22.12+ with ESM detection. Read one UTF-8 document, never echo user data.
import { readFileSync } from 'node:fs';
import { check_json } from '../_build/js/debug/build/bridge/bridge.js';

let result;
try {
  const input = new TextDecoder('utf-8', { fatal: true }).decode(readFileSync(0));
  result = JSON.parse(check_json(input));
} catch {
  result = { kind: 'InvalidInput' };
}
console.log(JSON.stringify(result));
process.exitCode = { Clean: 0, InvalidInput: 2, InvalidMask: 2 }[result.kind] ?? 1;
