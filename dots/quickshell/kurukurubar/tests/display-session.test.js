// node tests/display-session.test.js
const assert = require("node:assert/strict");
const M = require("../Data/displaySession.js");

const target = { name: "eDP-1", width: 1920, height: 1080, refreshRate: 144003, scale: 1, transform: "normal", x: 0, y: 0, enabled: true };
const snapshot = { ...target, refreshRate: 60019 };

function run(events, start) {
  return events.reduce((state, [event, payload]) => M.reduce(state, event, payload), start || M.initial());
}

// apply starts the command and keeps the snapshot for rollback
let s = run([["apply", { target, snapshot }]]);
assert.equal(s.phase, M.APPLYING);
assert.equal(s.action, "apply");
assert.equal(s.snapshot, snapshot);

// success opens the 10s confirmation window
s = run([["result", { success: true }]], s);
assert.equal(s.phase, M.CONFIRMING);
assert.equal(s.secondsLeft, 10);

// keep clears everything
let kept = M.reduce(s, "keep");
assert.equal(kept.phase, M.IDLE);
assert.equal(kept.snapshot, null);

// tick counts down then auto-reverts at 0
let ticking = s;
for (let i = 0; i < 9; i++) ticking = M.reduce(ticking, "tick");
assert.equal(ticking.phase, M.CONFIRMING);
assert.equal(ticking.secondsLeft, 1);
ticking = M.reduce(ticking, "tick");
assert.equal(ticking.phase, M.REVERTING);
assert.equal(ticking.action, "revert");
assert.equal(ticking.snapshot, snapshot);

// revert succeeded -> idle, snapshot dropped
let restored = M.reduce(ticking, "result", { success: true });
assert.equal(restored.phase, M.IDLE);
assert.equal(restored.snapshot, null);

// failed apply goes straight to rollback with the error in the status
let failedApply = run([["apply", { target, snapshot }], ["result", { success: false, error: "boom" }]]);
assert.equal(failedApply.phase, M.REVERTING);
assert.equal(failedApply.action, "revert");
assert.match(failedApply.status, /Apply failed: boom/);

// failed rollback stays retryable
let failedRevert = M.reduce(failedApply, "result", { success: false, error: "nope" });
assert.equal(failedRevert.phase, M.FAILED);
assert.match(failedRevert.status, /Could not restore display settings: nope/);
assert.equal(failedRevert.snapshot, snapshot);
assert.equal(M.reduce(failedRevert, "revert").action, "revert");

// rollback that cannot start keeps the original apply error
let cannotStart = M.reduce(failedApply, "revertStartFailed", { error: "no socket" });
assert.equal(cannotStart.phase, M.FAILED);
assert.match(cannotStart.status, /Apply failed: boom\. Rollback could not start: no socket/);
const retry = M.reduce(failedRevert, "revert");
assert.equal(M.reduce(retry, "revertStartFailed", { error: "x" }).status, "Could not start the revert: x.");

// invalid transitions are no-ops (same object, no side effects)
const idle = M.initial();
assert.equal(M.reduce(idle, "tick"), idle);
assert.equal(M.reduce(idle, "result", { success: true }), idle);
assert.equal(M.reduce(run([["apply", { target, snapshot }]]), "keep").phase, M.APPLYING);

console.log("display session machine: all assertions passed");
