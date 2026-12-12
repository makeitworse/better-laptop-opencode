#!/usr/bin/env node
const fs = require('fs');
const path = process.argv[2] || 'opencode.jsonc';
const raw = fs.readFileSync(path, 'utf8');
const withoutComments = raw
  .replace(/\/\/.*$/gm, '')
  .replace(/\/\*[\s\S]*?\*\//g, '');
try {
  JSON.parse(withoutComments);
  console.log(`${path}: valid JSONC`);
} catch (error) {
  console.error(`${path}: invalid JSONC`);
  console.error(error.message);
  process.exit(1);
}
