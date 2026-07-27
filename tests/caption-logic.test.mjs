import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";

const testDirectory = path.dirname(fileURLToPath(import.meta.url));
const logicPath = path.join(testDirectory, "../Extension/Resources/caption-logic.js");
const context = vm.createContext({});
vm.runInContext(fs.readFileSync(logicPath, "utf8"), context);
const logic = context.BiliCaptionLogic;

assert.deepEqual(
  { ...logic.normalizeSnapshot(null) },
  {
    ok: false,
    text: "",
    isFinal: false,
    sequence: 0,
    updatedAt: 0,
    status: "idle",
    language: "zh-CN",
    error: ""
  }
);

const now = 1_000_000;
const live = logic.normalizeSnapshot({
  ok: true,
  text: "  测试字幕  ",
  status: "running",
  updatedAt: now,
  sequence: "7"
});
assert.equal(live.text, "测试字幕");
assert.equal(live.sequence, 7);
assert.equal(logic.shouldShow(live, now), true);
assert.equal(logic.shouldShow(live, now + 15_001), false);
assert.equal(logic.shouldShow({ ...live, status: "idle" }, now), false);
assert.equal(logic.clampFontSize(12), 20);
assert.equal(logic.clampFontSize(99), 52);
assert.equal(logic.clampFontSize("34"), 34);
assert.equal(logic.clampFontSize("bad"), 32);

console.log("caption-logic: all tests passed");

