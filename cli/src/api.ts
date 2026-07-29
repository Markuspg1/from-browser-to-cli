import { readToken } from "./config";

// Point this at your ORDS module, e.g. https://host/ords/tempo/api/v1
const BASE = process.env.TEMPO_API_BASE ?? "https://api.markuspg.com/ords/tempo/api/v1";

export async function api<T>(path: string, init: RequestInit = {}): Promise<T> {
  const token = await readToken();
  const res = await fetch(`${BASE}${path}`, {
    ...init,
    headers: {
      "content-type": "application/json",
      ...(token ? { authorization: `Bearer ${token}` } : {}),
      ...(init.headers ?? {}),
    },
  });

  if (res.status === 401) {
    throw new Error("Not signed in. Run `tempo login`.");
  }
  if (!res.ok) {
    let detail = await res.text();
    try {
      detail = (JSON.parse(detail) as { error?: string }).error ?? detail;
    } catch {
      /* plain-text error body */
    }
    throw new Error(`API error ${res.status}: ${detail}`);
  }
  return res.json() as Promise<T>;
}

// ORDS collection feeds wrap rows in { items: [...] }
export async function items<T>(path: string): Promise<T[]> {
  const feed = await api<{ items: T[] }>(path);
  return feed.items;
}
