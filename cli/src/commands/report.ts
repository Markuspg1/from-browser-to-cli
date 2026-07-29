import { items } from "../api";
import { output } from "../render";

interface Entry extends Record<string, unknown> {
  entry_id: number;
  project_code: string;
  minutes: number;
  description: string | null;
  entry_date: string;
  created_via: string;
}

export async function report(opts: { today?: boolean; json?: boolean }): Promise<void> {
  const day = opts.today ? new Date().toISOString().slice(0, 10) : null;
  const entries = await items<Entry>(`/timesheets${day ? `?day=${day}` : ""}`);
  output(entries, opts.json);

  if (!opts.json && entries.length > 0) {
    const total = entries.reduce((sum, e) => sum + e.minutes, 0);
    console.log(`\nTotal: ${Math.floor(total / 60)}h ${total % 60}m`);
  }
}
