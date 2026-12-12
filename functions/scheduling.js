
const { HttpsError } = require("firebase-functions/v2/https");

const {
  Timestamp,
  FieldValue,
} = require("firebase-admin/firestore");

function isActiveSession(session) {
  return ["proposed", "confirmed"].includes(session.status);
}

function overlaps(startA, endA, startB, endB) {
  return startA < endB && endA > startB;
}

function validateSessionInput(data) {
  const title =
    typeof data.title === "string" ? data.title.trim() : "";

  const description =
    typeof data.description === "string"
      ? data.description.trim()
      : "";

  const location =
    typeof data.location === "string"
      ? data.location.trim()
      : "";

  if (!title || title.length > 100) {
    throw new HttpsError(
      "invalid-argument",
      "Enter a valid session title."
    );
  }

  if (description.length > 500) {
    throw new HttpsError(
      "invalid-argument",
      "Description is too long."
    );
  }

  if (!location || location.length > 150) {
    throw new HttpsError(
      "invalid-argument",
      "Enter a valid session location."
    );
  }

  if (
    !Number.isSafeInteger(data.startTime) ||
    !Number.isSafeInteger(data.endTime)
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid session timestamps."
    );
  }

  const start = new Date(data.startTime);
  const end = new Date(data.endTime);

  if (
    !Number.isFinite(start.getTime()) ||
    !Number.isFinite(end.getTime()) ||
    start.getTime() <= Date.now()
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Session must start in the future."
    );
  }

  const duration = end.getTime() - start.getTime();

  if (duration < 15 * 60000 || duration > 240 * 60000) {
    throw new HttpsError(
      "invalid-argument",
      "Session duration must be between 15 minutes and 4 hours."
    );
  }

  return {
    title,
    description,
    location,
    startTime: Timestamp.fromDate(start),
    endTime: Timestamp.fromDate(end),
  };
}

function validateMembership(group, userId) {
  if (!group || group.isActive !== true) {
    throw new HttpsError(
      "failed-precondition",
      "This study group is unavailable."
    );
  }

  if (
    !Array.isArray(group.memberIds) ||
    !group.memberIds.includes(userId)
  ) {
    throw new HttpsError(
      "permission-denied",
      "You are not a member of this group."
    );
  }

  return group.memberIds;
}

async function checkScheduleConflict({
  db,
  transaction,
  userId,
  startTime,
  endTime,
  excludedSessionPath = null,
}) {
  const lockRef = db
    .collection("schedule_locks")
    .doc(userId);

  await transaction.get(lockRef);

  const groups = await transaction.get(
    db.collection("study_groups")
      .where("memberIds", "array-contains", userId)
      .where("isActive", "==", true)
  );

  for (const groupDoc of groups.docs) {
    if (groupDoc.data().isActive !== true) {
      continue;
    }

    const sessions = await transaction.get(
      groupDoc.ref.collection("sessions")
        .where("acceptedIds", "array-contains", userId)
        .where("startTime", "<", endTime)
    );

    for (const sessionDoc of sessions.docs) {
      if (sessionDoc.ref.path === excludedSessionPath) {
        continue;
      }

      const session = sessionDoc.data();

      if (!isActiveSession(session)) {
        continue;
      }

      if (!session.acceptedIds.includes(userId)) {
        continue;
      }

      if (
        overlaps(
          session.startTime.toMillis(),
          session.endTime.toMillis(),
          startTime.toMillis(),
          endTime.toMillis()
        )
      ) {
        throw new HttpsError(
          "failed-precondition",
          `Schedule conflict: You have already accepted "${session.title}" during this time.`
        );
      }
    }
  }

  return lockRef;
}

function updateScheduleLock(transaction, lockRef) {
  transaction.set(
    lockRef,
    {
      revision: FieldValue.increment(1),
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true }
  );
}

module.exports = {
  isActiveSession,
  overlaps,
  validateSessionInput,
  validateMembership,
  checkScheduleConflict,
  updateScheduleLock,
};
