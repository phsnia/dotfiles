// Apply/rollback lifecycle for the monitors dialog.
// Pure JS (no Qt imports) so tests/display-session.test.js can run it under node.

var IDLE = "idle";
var APPLYING = "applying";
var CONFIRMING = "confirming";
var REVERTING = "reverting";
var FAILED = "failed";
var COUNTDOWN_SECONDS = 10;

function initial() {
  return {
    phase: IDLE,
    snapshot: null,
    target: null,
    secondsLeft: 0,
    status: "",
    action: "",
    error: ""
  };
}

function next(state, fields) {
  return Object.assign({}, state, { action: "" }, fields);
}

// Ignored events return the same object so the QML layer can skip updates.
function reduce(state, event, payload) {
  payload = payload || {};

  switch (state.phase) {
    case IDLE:
      if (event === "apply") {
        return next(state, {
          phase: APPLYING,
          target: payload.target,
          snapshot: payload.snapshot,
          status: "",
          error: "",
          action: "apply"
        });
      }
      return state;

    case APPLYING:
      if (event === "rejected") {
        return next(state, { phase: IDLE, target: null, snapshot: null, error: payload.error || "" });
      }
      if (event !== "result") {
        return state;
      }
      if (payload.success) {
        return next(state, { phase: CONFIRMING, secondsLeft: COUNTDOWN_SECONDS, status: "" });
      }
      return next(state, {
        phase: REVERTING,
        secondsLeft: 0,
        error: payload.error || "",
        status: `Apply failed: ${payload.error || "Sway could not apply the display settings."}. Restoring previous settings…`,
        action: "revert"
      });

    case CONFIRMING:
      if (event === "keep") {
        return next(state, { phase: IDLE, secondsLeft: 0, snapshot: null, target: null, status: "", error: "" });
      }
      if (event === "revert") {
        return next(state, { phase: REVERTING, secondsLeft: 0, status: "Reverting display settings…", action: "revert" });
      }
      if (event === "tick") {
        const left = state.secondsLeft - 1;
        if (left > 0) {
          return next(state, { secondsLeft: left });
        }
        return next(state, { phase: REVERTING, secondsLeft: 0, status: "Reverting display settings…", action: "revert" });
      }
      return state;

    case REVERTING:
      if (event === "revertStartFailed") {
        return next(state, {
          phase: FAILED,
          status: state.error
            ? `Apply failed: ${state.error}. Rollback could not start: ${payload.error || "unknown error"}.`
            : `Could not start the revert: ${payload.error || "unknown error"}.`
        });
      }
      if (event !== "result") {
        return state;
      }
      if (payload.success) {
        return next(state, { phase: IDLE, snapshot: null, target: null, status: "", error: "" });
      }
      return next(state, { phase: FAILED, status: `Could not restore display settings: ${payload.error || "unknown error"}.` });

    case FAILED:
      if (event === "revert") {
        // Manual retry: the earlier apply error no longer prefixes the status.
        return next(state, { phase: REVERTING, status: "Reverting display settings…", action: "revert", error: "" });
      }
      if (event === "keep") {
        return next(state, { phase: IDLE, snapshot: null, target: null, status: "", error: "" });
      }
      return state;
  }

  return state;
}

if (typeof module !== "undefined") {
  module.exports = { IDLE, APPLYING, CONFIRMING, REVERTING, FAILED, COUNTDOWN_SECONDS, initial, reduce };
}
