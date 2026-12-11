
const { setGlobalOptions } = require("firebase-functions/v2");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");

const {
  getFirestore,
  FieldValue,
} = require("firebase-admin/firestore");

const {
  validateSessionInput,
  validateMembership,
  checkScheduleConflict,
  updateScheduleLock,
} = require("./scheduling");

initializeApp();

const db = getFirestore();

setGlobalOptions({
  maxInstances: 10,
  region: "us-central1",
});

// Verify authentication and backend connectivity.
exports.checkBackendConnection = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please sign in first."
    );
  }

  const userId = request.auth.uid;

  const profile = await db
    .collection("users")
    .doc(userId)
    .get();

  return {
    success: true,
    message: "FocusNFlow backend is connected.",
    userId,
    profileExists: profile.exists,
  };
});

// Create a study session using a Firestore transaction.
exports.createStudySession = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please sign in first."
    );
  }

  const userId = request.auth.uid;
  const data = request.data || {};
  const groupId = data.groupId;

  if (
    typeof groupId !== "string" ||
    !groupId.trim() ||
    groupId.includes("/") ||
    groupId === "." ||
    groupId === ".."
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid study group ID."
    );
  }

  const input = validateSessionInput(data);

  const groupRef = db
    .collection("study_groups")
    .doc(groupId);

  const sessionRef = groupRef
    .collection("sessions")
    .doc();

  await db.runTransaction(async (transaction) => {
    // Read and validate group membership.
    const groupSnapshot = await transaction.get(groupRef);

    const members = validateMembership(
      groupSnapshot.data(),
      userId
    );

    if (
      members.length < 1 ||
      members.length > 20 ||
      new Set(members).size !== members.length ||
      !members.every(
        (id) => typeof id === "string" && id.length > 0
      )
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid group membership."
      );
    }

    // Read the scheduling lock and check existing commitments.
    const lockRef = await checkScheduleConflict({
      db,
      transaction,
      userId,
      startTime: input.startTime,
      endTime: input.endTime,
    });

    // Recheck time after transaction reads.
    if (input.startTime.toMillis() <= Date.now()) {
      throw new HttpsError(
        "failed-precondition",
        "Session must start in the future."
      );
    }

    // All transaction reads are complete.
    // Create the session and update the lock atomically.
    transaction.set(sessionRef, {
      groupId,
      title: input.title,
      description: input.description,
      location: input.location,
      organizerId: userId,
      startTime: input.startTime,
      endTime: input.endTime,
      participantIds: members,
      acceptedIds: [userId],
      declinedIds: [],
      status: members.length === 1
        ? "confirmed"
        : "proposed",
      revision: 1,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });

    updateScheduleLock(transaction, lockRef);
  });

  return {
    success: true,
    sessionId: sessionRef.id,
    message: "Study session created successfully.",
  };
});

exports.respondToStudySession = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please sign in first."
    );
  }

  const userId = request.auth.uid;
  const data = request.data || {};

  const {
    groupId,
    sessionId,
    accept,
    expectedRevision,
  } = data;

  const validId = (id) =>
    typeof id === "string" &&
    id.trim().length > 0 &&
    !id.includes("/") &&
    id !== "." &&
    id !== "..";

  if (
    !validId(groupId) ||
    !validId(sessionId) ||
    typeof accept !== "boolean" ||
    !Number.isSafeInteger(expectedRevision) ||
    expectedRevision < 1
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid session response."
    );
  }

  const groupRef = db
    .collection("study_groups")
    .doc(groupId);

  const sessionRef = groupRef
    .collection("sessions")
    .doc(sessionId);

  let finalStatus;

  await db.runTransaction(async (transaction) => {
    const groupSnapshot = await transaction.get(groupRef);

    validateMembership(
      groupSnapshot.data(),
      userId
    );

    const sessionSnapshot =
      await transaction.get(sessionRef);

    if (!sessionSnapshot.exists) {
      throw new HttpsError(
        "not-found",
        "Study session not found."
      );
    }

    const session = sessionSnapshot.data();

    if (
      !["proposed", "confirmed"].includes(session.status) ||
      session.startTime.toMillis() <= Date.now()
    ) {
      throw new HttpsError(
        "failed-precondition",
        "This session is no longer available."
      );
    }

    if (session.revision !== expectedRevision) {
      throw new HttpsError(
        "failed-precondition",
        "The session was revised. Review the updated schedule."
      );
    }

    if (!session.participantIds.includes(userId)) {
      throw new HttpsError(
        "permission-denied",
        "You were not invited to this session."
      );
    }

    if (session.organizerId === userId) {
      throw new HttpsError(
        "failed-precondition",
        "Organizers must revise or cancel their session."
      );
    }

    let lockRef;

    if (accept) {
      // Check all accepted commitments atomically.
      lockRef = await checkScheduleConflict({
        db,
        transaction,
        userId,
        startTime: session.startTime,
        endTime: session.endTime,
        excludedSessionPath: sessionRef.path,
      });
    } else {
      lockRef = db
        .collection("schedule_locks")
        .doc(userId);

      await transaction.get(lockRef);
    }

    if (session.startTime.toMillis() <= Date.now()) {
      throw new HttpsError(
        "failed-precondition",
        "This session has already started."
      );
    }

    const accepted = new Set(session.acceptedIds);
    const declined = new Set(session.declinedIds);

    if (accept) {
      accepted.add(userId);
      declined.delete(userId);
    } else {
      declined.add(userId);
      accepted.delete(userId);
    }

    const allAccepted = session.participantIds.every(
      (id) => accepted.has(id)
    );

    finalStatus = allAccepted
      ? "confirmed"
      : "proposed";

    transaction.update(sessionRef, {
      acceptedIds: Array.from(accepted),
      declinedIds: Array.from(declined),
      status: finalStatus,
      updatedAt: FieldValue.serverTimestamp(),
    });

    updateScheduleLock(transaction, lockRef);
  });

  return {
    success: true,
    sessionId,
    status: finalStatus,
    message: accept
      ? "Session accepted successfully."
      : "Session declined successfully.",
  };
});

exports.reviseStudySession = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please sign in first."
    );
  }

  const userId = request.auth.uid;
  const data = request.data || {};

  const {
    groupId,
    sessionId,
    expectedRevision,
  } = data;

  const validId = (id) =>
    typeof id === "string" &&
    id.trim().length > 0 &&
    !id.includes("/") &&
    id !== "." &&
    id !== "..";

  if (
    !validId(groupId) ||
    !validId(sessionId) ||
    !Number.isSafeInteger(expectedRevision) ||
    expectedRevision < 1
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid session revision request."
    );
  }

  const input = validateSessionInput(data);

  const groupRef = db
    .collection("study_groups")
    .doc(groupId);

  const sessionRef = groupRef
    .collection("sessions")
    .doc(sessionId);

  let newRevision;
  let newStatus;

  await db.runTransaction(async (transaction) => {
    const groupSnapshot =
      await transaction.get(groupRef);

    const members = validateMembership(
      groupSnapshot.data(),
      userId
    );

    if (
      members.length < 1 ||
      members.length > 20 ||
      new Set(members).size !== members.length ||
      !members.every(
        (id) => typeof id === "string" && id.length > 0
      )
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid group membership."
      );
    }

    const sessionSnapshot =
      await transaction.get(sessionRef);

    if (!sessionSnapshot.exists) {
      throw new HttpsError(
        "not-found",
        "Study session not found."
      );
    }

    const session = sessionSnapshot.data();

    if (session.organizerId !== userId) {
      throw new HttpsError(
        "permission-denied",
        "Only the organizer can revise this session."
      );
    }

    if (
      !["proposed", "confirmed"].includes(session.status) ||
      session.startTime.toMillis() <= Date.now()
    ) {
      throw new HttpsError(
        "failed-precondition",
        "This session cannot be revised."
      );
    }

    if (session.revision !== expectedRevision) {
      throw new HttpsError(
        "failed-precondition",
        "The session has already been revised."
      );
    }

    const lockRef = await checkScheduleConflict({
      db,
      transaction,
      userId,
      startTime: input.startTime,
      endTime: input.endTime,
      excludedSessionPath: sessionRef.path,
    });

    if (
      input.startTime.toMillis() <= Date.now() ||
      session.startTime.toMillis() <= Date.now()
    ) {
      throw new HttpsError(
        "failed-precondition",
        "The session must start in the future."
      );
    }

    newRevision = session.revision + 1;

    newStatus = members.length === 1
      ? "confirmed"
      : "proposed";

    transaction.update(sessionRef, {
      title: input.title,
      description: input.description,
      location: input.location,
      startTime: input.startTime,
      endTime: input.endTime,
      participantIds: members,
      acceptedIds: [userId],
      declinedIds: [],
      status: newStatus,
      revision: newRevision,
      updatedAt: FieldValue.serverTimestamp(),
    });

    updateScheduleLock(transaction, lockRef);
  });

  return {
    success: true,
    sessionId,
    revision: newRevision,
    status: newStatus,
    message: "Study session revised successfully.",
  };
});

exports.cancelStudySession = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please sign in first."
    );
  }

  const userId = request.auth.uid;
  const data = request.data || {};

  const { groupId, sessionId } = data;

  const validId = (id) =>
    typeof id === "string" &&
    id.trim().length > 0 &&
    !id.includes("/") &&
    id !== "." &&
    id !== "..";

  if (!validId(groupId) || !validId(sessionId)) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid cancellation request."
    );
  }

  const groupRef = db
    .collection("study_groups")
    .doc(groupId);

  const sessionRef = groupRef
    .collection("sessions")
    .doc(sessionId);

  await db.runTransaction(async (transaction) => {
    const groupSnapshot =
      await transaction.get(groupRef);

    validateMembership(
      groupSnapshot.data(),
      userId
    );

    const sessionSnapshot =
      await transaction.get(sessionRef);

    if (!sessionSnapshot.exists) {
      throw new HttpsError(
        "not-found",
        "Study session not found."
      );
    }

    const session = sessionSnapshot.data();

    if (session.organizerId !== userId) {
      throw new HttpsError(
        "permission-denied",
        "Only the organizer can cancel this session."
      );
    }

    if (session.status === "cancelled") {
      throw new HttpsError(
        "failed-precondition",
        "This session is already cancelled."
      );
    }

    if (
      !["proposed", "confirmed"].includes(session.status) ||
      session.startTime.toMillis() <= Date.now()
    ) {
      throw new HttpsError(
        "failed-precondition",
        "This session cannot be cancelled."
      );
    }

    const lockRef = db
      .collection("schedule_locks")
      .doc(userId);

    await transaction.get(lockRef);

    if (session.startTime.toMillis() <= Date.now()) {
      throw new HttpsError(
        "failed-precondition",
        "This session has already started."
      );
    }

    transaction.update(sessionRef, {
      status: "cancelled",
      updatedAt: FieldValue.serverTimestamp(),
    });

    updateScheduleLock(transaction, lockRef);
  });

  return {
    success: true,
    sessionId,
    status: "cancelled",
    message: "Study session cancelled successfully.",
  };
});

exports.controlStudyTimer = require('./timer').controlStudyTimer;
exports.onStudySessionCreated =
  require("./notifications").onStudySessionCreated;

exports.onStudySessionUpdated =
  require("./notifications").onStudySessionUpdated;