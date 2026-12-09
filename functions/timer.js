const { onCall, HttpsError } =
  require("firebase-functions/v2/https");

const { getFirestore, Timestamp, FieldValue } =
  require("firebase-admin/firestore");

exports.controlStudyTimer = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please sign in first."
    );
  }

  const data = request.data || {};
  const { groupId, action } = data;
  const userId = request.auth.uid;

  if (
    typeof groupId !== "string" ||
    !groupId ||
    groupId.includes("/") ||
    groupId === "." ||
    groupId === ".."
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid group ID."
    );
  }

  const actions = [
    "configure",
    "start",
    "pause",
    "resume",
    "reset",
    "switchPhase",
    "sync"
  ];

  if (!actions.includes(action)) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid timer action."
    );
  }

  const db = getFirestore();

  const groupRef = db
    .collection("study_groups")
    .doc(groupId);

  const timerRef = groupRef
    .collection("timers")
    .doc("shared");

  return db.runTransaction(async (transaction) => {
    const groupDoc = await transaction.get(groupRef);
    const timerDoc = await transaction.get(timerRef);

    const group = groupDoc.data();

    if (!group || group.isActive !== true) {
      throw new HttpsError(
        "failed-precondition",
        "Study group is unavailable."
      );
    }

    if (
      !Array.isArray(group.memberIds) ||
      !group.memberIds.includes(userId)
    ) {
      throw new HttpsError(
        "permission-denied",
        "You are not a group member."
      );
    }

    const now = Date.now();

    if (action === "sync") {
      return {
        success: true,
        serverTime: now
      };
    }

    if (group.ownerId !== userId) {
      throw new HttpsError(
        "permission-denied",
        "Only the group owner can control the timer."
      );
    }

    const timer = timerDoc.data() || {
      status: "idle",
      phase: "study",
      studyMinutes: 25,
      breakMinutes: 5,
      remainingSeconds: 1500,
      endsAt: null,
      revision: 0
    };

    const totalSeconds = () =>
      (timer.phase === "study"
        ? timer.studyMinutes
        : timer.breakMinutes) * 60;

    const remaining = () => {
      if (timer.status === "running" && timer.endsAt) {
        return Math.max(
          0,
          Math.min(
            totalSeconds(),
            Math.ceil(
              (timer.endsAt.toMillis() - now) / 1000
            )
          )
        );
      }

      return timer.remainingSeconds;
    };

    // Treat expired timers as completed.
    if (
      timer.status === "running" &&
      remaining() === 0
    ) {
      timer.status = "completed";
      timer.remainingSeconds = 0;
      timer.endsAt = null;
    }

    switch (action) {
      case "configure": {
        if (timer.status === "running") {
          throw new HttpsError(
            "failed-precondition",
            "Pause or reset the timer first."
          );
        }

        const study = data.studyMinutes;
        const rest = data.breakMinutes;

        if (
          !Number.isInteger(study) ||
          study < 1 ||
          study > 120 ||
          !Number.isInteger(rest) ||
          rest < 1 ||
          rest > 30
        ) {
          throw new HttpsError(
            "invalid-argument",
            "Invalid timer duration."
          );
        }

        timer.studyMinutes = study;
        timer.breakMinutes = rest;
        timer.status = "idle";
        timer.phase = "study";
        timer.remainingSeconds = study * 60;
        timer.endsAt = null;
        break;
      }

      case "start": {
        if (
          !["idle", "completed"].includes(timer.status)
        ) {
          throw new HttpsError(
            "failed-precondition",
            "Timer cannot be started."
          );
        }

        timer.remainingSeconds = totalSeconds();

        timer.endsAt = Timestamp.fromMillis(
          now + timer.remainingSeconds * 1000
        );

        timer.status = "running";
        break;
      }

      case "pause": {
        if (timer.status !== "running") {
          throw new HttpsError(
            "failed-precondition",
            "Timer is not running."
          );
        }

        timer.remainingSeconds = remaining();
        timer.status = "paused";
        timer.endsAt = null;
        break;
      }

      case "resume": {
        if (
          timer.status !== "paused" ||
          timer.remainingSeconds <= 0
        ) {
          throw new HttpsError(
            "failed-precondition",
            "Timer cannot be resumed."
          );
        }

        timer.endsAt = Timestamp.fromMillis(
          now + timer.remainingSeconds * 1000
        );

        timer.status = "running";
        break;
      }

      case "reset": {
        timer.status = "idle";
        timer.remainingSeconds = totalSeconds();
        timer.endsAt = null;
        break;
      }

      case "switchPhase": {
        if (timer.status === "running") {
          throw new HttpsError(
            "failed-precondition",
            "Pause or finish the current timer first."
          );
        }

        timer.phase =
          timer.phase === "study" ? "break" : "study";

        timer.status = "idle";
        timer.remainingSeconds = totalSeconds();
        timer.endsAt = null;
        break;
      }
    }

    transaction.set(timerRef, {
      ...timer,
      revision: (timer.revision || 0) + 1,
      updatedBy: userId,
      updatedAt: FieldValue.serverTimestamp()
    });

    return {
      success: true,
      status: timer.status,
      phase: timer.phase,
      serverTime: now
    };
  });
});