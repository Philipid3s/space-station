// Lance le serveur MCP Godot. GODOT_PATH, s'il est défini, garde la priorité.
const { spawn } = require("node:child_process");
const os = require("node:os");
const path = require("node:path");

const env = { ...process.env };
if (env.GODOT_PATH === undefined) {
  const user = process.platform === "win32" && env.USERPROFILE ? env.USERPROFILE : os.homedir();
  env.GODOT_PATH = path.join(user, "Tools", "Godot", "Godot_v4.8-stable_win64.exe");
}

const args = ["npx", "-y", ...process.argv.slice(2)];
const child = process.platform === "win32"
  ? spawn("cmd", ["/c", ...args], { stdio: "inherit", env })
  : spawn(args[0], args.slice(1), { stdio: "inherit", env });

child.on("error", (error) => {
  console.error(error.message);
  process.exit(1);
});
child.on("exit", (code, signal) => {
  if (signal) process.kill(process.pid, signal);
  else process.exit(code ?? 1);
});
for (const signal of ["SIGINT", "SIGTERM"]) {
  process.on(signal, () => child.kill(signal));
}
