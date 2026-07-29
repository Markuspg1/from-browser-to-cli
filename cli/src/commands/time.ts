import { api } from "../api";

interface LogResult {
  id: number;
  minutes: number;
  error?: string;
}

export async function logTime(
  duration: string,
  projectCode: string,
  description: string[],
  opts: { json?: boolean }
): Promise<void> {
  const result = await api<LogResult>("/timesheets", {
    method: "POST",
    body: JSON.stringify({
      duration,
      project_code: projectCode,
      description: description.join(" ") || null,
    }),
  });

  if (opts.json) {
    console.log(JSON.stringify(result, null, 2));
    return;
  }
  console.log(`✓ Logged ${result.minutes} minutes to ${projectCode.toUpperCase()} (id: ${result.id})`);
}
