// The two-line convention that makes the AI's life easy:
// humans get a table, --json gets the raw rows. Every read command uses this.
export function output<T extends Record<string, unknown>>(
  rows: T[],
  json: boolean | undefined
): void {
  if (json) {
    console.log(JSON.stringify(rows, null, 2));
    return;
  }
  renderTable(rows);
}

export function renderTable<T extends Record<string, unknown>>(rows: T[]): void {
  if (rows.length === 0) {
    console.log("(no rows)");
    return;
  }
  const cols = Object.keys(rows[0]);
  const widths = cols.map((c) =>
    Math.max(c.length, ...rows.map((r) => String(r[c] ?? "").length))
  );
  const line = (vals: string[]) =>
    vals.map((v, i) => v.padEnd(widths[i])).join("  ");
  console.log(line(cols.map((c) => c.toUpperCase())));
  console.log(line(widths.map((w) => "-".repeat(w))));
  for (const r of rows) {
    console.log(line(cols.map((c) => String(r[c] ?? ""))));
  }
}
