import { items } from "../api";
import { output } from "../render";

interface Project extends Record<string, unknown> {
  code: string;
  name: string;
}

export async function listProjects(opts: { json?: boolean }): Promise<void> {
  const projects = await items<Project>("/projects");
  output(projects, opts.json);
}
