// Node SEA build, cross-platform (macOS / Linux / Windows).
// bundle (done by `npm run build`) -> blob -> inject into a copy of the Node binary.
import { execSync } from 'node:child_process';
import { copyFileSync, mkdirSync } from 'node:fs';
import { platform } from 'node:os';

const run = (cmd) => execSync(cmd, { stdio: 'inherit' });
const os = platform();
const out = os === 'win32' ? 'dist/tempo.exe' : 'dist/tempo';

mkdirSync('dist', { recursive: true });

try {
  run('node --experimental-sea-config sea-config.json');
} catch {
  console.error(
    '\nYour Node build has Single Executable Application support disabled\n' +
    '(package-manager builds like Homebrew often do). Install an official\n' +
    'Node.js 22+ build from nodejs.org (or via nvm/fnm/winget) and rerun\n' +
    'npm run sea.'
  );
  process.exit(1);
}

copyFileSync(process.execPath, out);

if (os === 'darwin') run(`codesign --remove-signature ${out}`);

const machoFlag = os === 'darwin' ? ' --macho-segment-name NODE_SEA' : '';
run(`npx postject ${out} NODE_SEA_BLOB dist/sea-prep.blob --sentinel-fuse NODE_SEA_FUSE_fce680ab2cc467b6e072b8b5df1996b2${machoFlag}`);

if (os === 'darwin') run(`codesign --sign - ${out}`);

console.log(`✓ ${out} — single binary, no Node install required on the target machine`);
