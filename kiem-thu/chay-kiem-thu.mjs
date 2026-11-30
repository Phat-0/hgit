import { spawnSync } from "node:child_process";
import { readdirSync } from "node:fs";
import { fileURLToPath } from "node:url";

const folder = new URL("./", import.meta.url);
const unitTests = readdirSync(folder)
  .filter((name) => name.endsWith(".test.mjs"))
  .sort();
const suites = {
  logic: [...unitTests, "lich-dat-tu-chat.mjs"],
  "co-so-du-lieu": ["schema.integration.mjs", "trang-khach-chat.integration.mjs"],
  "giao-dien": ["chay-chat-ui.mjs"],
};
const group = process.argv[2] ?? "tat-ca";
const selected = group === "tat-ca" ? Object.values(suites).flat() : suites[group];
if (!selected) {
  console.error(`Nhóm hợp lệ: tat-ca, ${Object.keys(suites).join(", ")}`);
  process.exit(2);
}

let failures = 0;
for (const name of selected) {
  console.log(`\n--- ${name} ---`);
  const result = spawnSync(process.execPath, [fileURLToPath(new URL(name, folder))], {
    cwd: fileURLToPath(new URL("../", folder)),
    stdio: "inherit",
  });
  if (result.error) console.error(result.error.message);
  if (result.status !== 0) failures++;
}
console.log(`\nĐạt ${selected.length - failures}/${selected.length} tệp kiểm thử.`);
process.exitCode = failures ? 1 : 0;
