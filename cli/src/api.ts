import { readToken } from "./config";

// Point this at your ORDS module, e.g. https://host/ords/tempo/api/v1
// Defaults to the live UTOUG demo backend so a fresh clone works out of the box.
const BASE = (
  process.env.TEMPO_API_BASE ||
  "https://gc91c1b2b46eea1-tempodb2.adb.us-chicago-1.oraclecloudapps.com/ords/tempo/api/v1"
).replace(/\/+$/, "");

// ORDS collection feeds wrap rows in { items: [...] } and paginate (25/page here)
interface Feed<T> {
  items: T[];
  hasMore?: boolean;
  links?: { rel: string; href: string }[];
}

async function request<T>(url: string, init: RequestInit = {}): Promise<T> {
  const token = await readToken();
  let res: Response;
  try {
    res = await fetch(url, {
      ...init,
      headers: {
        "content-type": "application/json",
        ...(token ? { authorization: `Bearer ${token}` } : {}),
        ...(init.headers ?? {}),
      },
    });
  } catch (err) {
    // fetch hides the real reason (DNS, TLS, refused) in err.cause — and an
    // AggregateError cause (dual-stack ECONNREFUSED) has an empty message,
    // so fall through to its code, then the outer message.
    const cause = err instanceof Error && err.cause instanceof Error ? err.cause : null;
    const code = (cause as { code?: string } | null)?.code;
    const reason =
      cause?.message || code || (err instanceof Error ? err.message : String(err));
    throw new Error(
      `${reason}\n  while requesting ${url}\n  Is TEMPO_API_BASE pointing at your ORDS module? (current base: ${BASE})`
    );
  }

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

export async function api<T>(path: string, init: RequestInit = {}): Promise<T> {
  return request<T>(`${BASE}${path}`, init);
}

// Follow links[rel=next] until hasMore is false so callers always get the
// whole collection, not just the first page.
export async function items<T>(path: string): Promise<T[]> {
  const rows: T[] = [];
  let url: string | undefined = `${BASE}${path}`;
  while (url) {
    const feed: Feed<T> = await request<Feed<T>>(url);
    rows.push(...feed.items);
    const next = feed.hasMore ? feed.links?.find((l) => l.rel === "next")?.href : undefined;
    if (feed.hasMore && !next) {
      throw new Error(`Server reported more rows but no next link (${url})`);
    }
    if (next === url) {
      throw new Error(`Pagination is not advancing — next link repeats (${url})`);
    }
    // never send the auth token anywhere the base URL doesn't point
    if (next && new URL(next).origin !== new URL(BASE).origin) {
      throw new Error(`Refusing cross-origin next link: ${next}`);
    }
    url = next;
  }
  return rows;
}
