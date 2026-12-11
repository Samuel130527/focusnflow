const {
    onDocumentCreated,
    onDocumentUpdated,
  } = require("firebase-functions/v2/firestore");
  
  const {
    getFirestore,
    FieldValue,
  } = require("firebase-admin/firestore");
  
  const { createHash } = require("node:crypto");
  
  const sessionPath =
    "study_groups/{groupId}/sessions/{sessionId}";
  
  // Store private notifications using deterministic IDs.
  // This prevents duplicate notifications on event retries.
  async function notifyMembers({
    event,
    session,
    type,
    title,
    message,
    excludeIds = [],
  }) {
    const db = getFirestore();
  
    const { groupId, sessionId } = event.params;
  
    const group = await db
      .collection("study_groups")
      .doc(groupId)
      .get();
  
    if (!group.exists || !group.data().isActive) {
      return;
    }
  
    const groupData = group.data();
  
    const members = Array.isArray(groupData.memberIds)
      ? groupData.memberIds
      : [];
  
    const participants = Array.isArray(
      session.participantIds
    )
      ? session.participantIds
      : [];
  
    const recipients = [...new Set(participants)]
      .filter(
        (uid) =>
          typeof uid === "string" &&
          members.includes(uid) &&
          !excludeIds.includes(uid)
      );
  
    await Promise.all(
      recipients.map(async (uid) => {
        const notificationId = createHash("sha256")
          .update(`${event.id}:${uid}:${type}`)
          .digest("hex");
  
        const reference = db
          .collection("users")
          .doc(uid)
          .collection("notifications")
          .doc(notificationId);
  
        try {
          await reference.create({
            type,
            title,
            message,
            groupId,
            groupName: groupData.name || "Study Group",
            sessionId,
            sessionTitle: session.title || "Study Session",
            revision: session.revision || 1,
            isRead: false,
            createdAt: FieldValue.serverTimestamp(),
          });
        } catch (error) {
          // An existing document means this event
          // has already generated its notification.
          if (
            error.code !== 6 &&
            error.code !== "already-exists"
          ) {
            throw error;
          }
        }
      })
    );
  
    console.log(
      `${type}: processed ${recipients.length} recipients`
    );
  }
  
  // Trigger 1: Notify invited members about a new session.
  exports.onStudySessionCreated = onDocumentCreated(
    {
      document: sessionPath,
      retry: true,
    },
    async (event) => {
      const session = event.data?.data();
  
      if (!session || session.status === "cancelled") {
        return;
      }
  
      await notifyMembers({
        event,
        session,
        type: "session_invitation",
        title: "New Study Session",
        message:
          `You have been invited to "${session.title}".`,
        excludeIds: [session.organizerId],
      });
    }
  );
  
  // Trigger 2: Notify members about important changes.
  exports.onStudySessionUpdated = onDocumentUpdated(
    {
      document: sessionPath,
      retry: true,
    },
    async (event) => {
      const before = event.data?.before.data();
      const after = event.data?.after.data();
  
      if (!before || !after) return;
  
      let type;
      let title;
      let message;
  
      if (
        before.status !== "cancelled" &&
        after.status === "cancelled"
      ) {
        type = "session_cancelled";
        title = "Study Session Cancelled";
        message =
          `"${after.title}" has been cancelled.`;
      } else if (
        before.revision !== after.revision
      ) {
        type = "session_revised";
        title = "Study Session Updated";
        message =
          `"${after.title}" has changed. ` +
          "Please review your invitation.";
      } else if (
        before.status !== "confirmed" &&
        after.status === "confirmed"
      ) {
        type = "session_confirmed";
        title = "Study Session Confirmed";
        message =
          `"${after.title}" is now confirmed.`;
      } else {
        // Ignore changes that do not require notifications.
        return;
      }
  
      await notifyMembers({
        event,
        session: after,
        type,
        title,
        message,
        excludeIds:
          type === "session_confirmed"
            ? []
            : [after.organizerId],
      });
    }
  );