import { promises as fs } from "fs";
import os from "os";
import path from "path";

const CONFIG_DIR =
  process.platform === "win32"
    ? path.join(process.env.APPDATA ?? os.homedir(), "tempo")
    : path.join(os.homedir(), ".config", "tempo");

const TOKEN_FILE = path.join(CONFIG_DIR, "token");

export async function readToken(): Promise<string | null> {
  try {
    return (await fs.readFile(TOKEN_FILE, "utf8")).trim() || null;
  } catch {
    return null;
  }
}

export async function writeToken(token: string): Promise<void> {
  await fs.mkdir(CONFIG_DIR, { recursive: true });
  await fs.writeFile(TOKEN_FILE, token, { mode: 0o600 });
}

export async function clearToken(): Promise<void> {
  await fs.rm(TOKEN_FILE, { force: true });
}
