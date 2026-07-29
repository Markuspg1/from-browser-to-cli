import { items } from "../api";
import { writeToken, clearToken, readToken } from "../config";
import { output } from "../render";

interface Me extends Record<string, unknown> {
  user_id: number;
  display_name: string;
  email: string;
}

// Demo stub: stores whatever token you paste. In production this is the OIDC
// device-code flow against your IdP (Entra ID, Auth0, Okta) — the CLI opens
// the verification URL, polls for the token, and stores the refresh token.
export async function login(): Promise<void> {
  const existing = await readToken();
  if (existing) {
    console.log("Already signed in. Run `tempo logout` first to switch users.");
    return;
  }
  const token = process.env.TEMPO_TOKEN;
  if (!token) {
    console.log("Demo mode: set TEMPO_TOKEN to a bearer JWT from your IdP, then rerun.");
    console.log("Production build runs the OIDC device-code flow here.");
    process.exitCode = 1;
    return;
  }
  await writeToken(token);
  console.log("✓ Signed in. Token stored in ~/.config/tempo/token");
}

export async function logout(): Promise<void> {
  await clearToken();
  console.log("✓ Signed out.");
}

export async function whoami(opts: { json?: boolean }): Promise<void> {
  const me = await items<Me>("/me");
  output(me, opts.json);
}
