#!/usr/bin/env node
import { Command } from "commander";
import { login, logout, whoami } from "./commands/auth";
import { listProjects } from "./commands/projects";
import { logTime } from "./commands/time";
import { report } from "./commands/report";

const program = new Command();

program
  .name("tempo")
  .description(
    "Time tracking for the Tempo APEX app.\n" +
      "Humans get tables; pass --json anywhere for machine-readable output."
  )
  .version("0.1.0");

program.command("login").description("Sign in (device-code flow)").action(login);
program.command("logout").description("Sign out and forget the token").action(logout);

program
  .command("whoami")
  .description("Show the signed-in user")
  .option("--json", "machine-readable output")
  .action(whoami);

program
  .command("projects")
  .description("List active projects")
  .option("--json", "machine-readable output")
  .action(listProjects);

program
  .command("log")
  .description('Log time, e.g.: tempo log 1h UTOUG-LIVE "prepping the demo"')
  .argument("<duration>", "1h, 30m, 1h30m, or plain minutes")
  .argument("<project-code>", "project code (see: tempo projects)")
  .argument("[description...]", "what you did")
  .option("--json", "machine-readable output")
  .action(logTime);

program
  .command("report")
  .description("Show logged time")
  .option("--today", "only today's entries")
  .option("--json", "machine-readable output")
  .action(report);

program.parseAsync(process.argv).catch((err: Error) => {
  console.error(`✗ ${err.message}`);
  process.exit(1);
});
