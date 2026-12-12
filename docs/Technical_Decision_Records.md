
# FocusNFlow - Technical Decision Records

**Student:** Samuel Raju Parisa

**University:** Georgia State University

**Course:** CSC6222

**Project:** FocusNFlow - Campus Study Organizer

**Project Type:** Individual Graduate Project

**Date:** December 12, 2026

---

## 1. Purpose

This document describes the technical approaches,
alternatives, implementation decisions, acceptance
criteria, verification evidence and limitations of
the core FocusNFlow technical challenges.

## 2. TDR-01: Real-Time Study Room Occupancy

### Problem

Multiple students need accurate information about
study room availability while authorized operators
update occupancy.

### Alternatives Considered

Approach A: Periodic database polling.

- Simple implementation.
- Repeated database requests.
- Delayed visibility of occupancy changes.

Approach B: Firestore snapshot listeners and transactions.

- Real-time database updates.
- Transactional occupancy changes.
- Additional security and state management requirements.

### Selected Approach

Firestore snapshot listeners and transactional
occupancy updates.

The application calculates available seats from
capacity and current occupancy. Operator permissions
restrict occupancy modifications.

### Acceptance Criteria

- Occupancy must remain between zero and room capacity.
- Available seats must equal capacity minus occupancy.
- Unauthorized students must not modify occupancy.
- Room information older than 15 minutes must be
  identified as stale.
- Invalid occupancy information must not be presented
  as reliable availability.

### Verification

| Scenario | Result |
|---|---|
| Normal occupancy update | Passed |
| Full room boundary | Passed |
| Empty room boundary | Passed |
| Stale room detection | Passed |
| Unauthorized modification | Rejected |
| Simultaneous operator transactions | Further testing required |
| Automated model tests | 12/12 passed |

### Implementation References

- [Study Room Model](../lib/models/study_room.dart)
- [Room Service](../lib/services/room_service.dart)
- [Occupancy Service](../lib/services/occupancy_service.dart)
- [Automated Tests](../test/study_room_test.dart)
- [Firestore Rules](../firestore.rules)

### Evidence

- [Full Room](screenshots/full_room_boundary.png)
- [Empty Room](screenshots/empty_room_boundary.png)
- [Operator Security](screenshots/operator_security_rules.png)
- [Unauthorized Write](screenshots/unauthorized_write_denied.png)

### Git Commit

[c0081fb](https://github.com/Samuel130527/focusnflow/commit/c0081fb)

### Limitations

Comprehensive concurrent occupancy testing remains
outstanding. Room freshness also depends partly on
client-side time calculations.

---

## 3. TDR-02: Course-Centric Collaboration

### Problem

Students need to discover course-related study groups,
manage membership and communicate securely.

### Alternatives Considered

Approach A: Independent membership documents.

- Suitable for large groups.
- Supports individual membership records.
- Requires additional queries and coordination.

Approach B: Embedded member identifiers with
transactional membership management.

- Simplifies membership queries for small groups.
- Allows capacity and membership changes within
  one group document transaction.
- Less suitable for very large groups.

### Selected Approach

Embedded membership identifiers with Firestore
transactions and course-code-based group discovery.

Messages and other group activities are stored
in dedicated subcollections.

### Acceptance Criteria

- Group capacity must remain between 2 and 20 members.
- Duplicate membership must not be allowed.
- Member count must match the membership list.
- Joining a full group must be rejected.
- Group owners must not be removed through ordinary
  membership operations.
- Group messages must be restricted to active members.
- Course codes must support group discovery.

### Verification

| Scenario | Result |
|---|---|
| Group creation | Passed |
| Join and leave | Passed |
| Rejoin group | Passed |
| Owner removes member | Passed |
| Full group joining | Rejected |
| Duplicate membership validation | Passed |
| Member-only messaging | Manually checked |
| Membership revocation | Manually checked |
| Simultaneous final-slot joining | Further verification required |
| Study Group model tests | 16/16 passed |
| Group Message model tests | 17/17 passed |

### Implementation References

- [Study Group Model](../lib/models/study_group.dart)
- [Group Service](../lib/services/group_service.dart)
- [Message Service](../lib/services/message_service.dart)
- [Group Tests](../test/study_group_test.dart)
- [Message Tests](../test/group_message_test.dart)
- [Firestore Rules](../firestore.rules)

### Evidence

- [Group Capacity](screenshots/group_capacity_full.png)
- [Blocked Joining](screenshots/group_capacity_join_blocked.png)
- [Owner Removal](screenshots/group_owner_remove_member.png)
- [Messaging Security](screenshots/group_messaging_security_rules.png)

### Git Commits

- [fd1afa8](https://github.com/Samuel130527/focusnflow/commit/fd1afa8)
- [3081a9e](https://github.com/Samuel130527/focusnflow/commit/3081a9e)

### Limitations

Course codes organize collaboration but do not
independently verify university enrollment.

Offline message queuing and comprehensive concurrent
membership verification remain incomplete.

---

## 4. TDR-03: Group Schedule Coordination

### Problem

Students may belong to multiple study groups.
Independent session scheduling can create overlapping
academic commitments.

### Alternatives Considered

Approach A: Client-side conflict detection.

- Straightforward implementation.
- Compatible with the production Spark configuration.
- Vulnerable to simultaneous requests and client bypass.

Approach B: Server-side transactional scheduling
with per-user scheduling locks.

- Centralized validation.
- Coordinates competing scheduling requests.
- Requires a Cloud Functions backend.

### Selected Approach

Server-authoritative scheduling using callable Cloud
Functions, Firestore transactions and per-user
scheduling locks.

The production Spark application retains a client-side
fallback. The stronger backend implementation is
demonstrated using Firebase Emulator Suite.

### Conflict Definition

Two sessions conflict when:

    startA < endB AND startB < endA

Adjacent sessions are permitted because the end
of one session may equal the start of another.

### Acceptance Criteria

- Session duration must be between 15 and 240 minutes.
- Session start time must be in the future.
- Accepted sessions must not overlap across active groups.
- Back-to-back sessions must be permitted.
- Unauthorized users must not revise or cancel sessions.
- Responses to outdated session revisions must be rejected.
- Cancelled sessions must release scheduling availability.
- Direct client writes to backend-managed scheduling
  documents must be denied in emulator mode.

### Verification

| Scenario | Result |
|---|---|
| Valid session creation | Passed |
| Same-group overlap | Rejected |
| Cross-group overlap | Rejected |
| Back-to-back sessions | Passed |
| Invalid duration | Rejected |
| Concurrent overlapping requests | One accepted, one rejected |
| Unauthorized revision | Rejected |
| Outdated revision response | Rejected |
| Unauthorized cancellation | Rejected |
| Booking after cancellation | Passed |
| Direct scheduling lock access | Rejected |
| Session model tests | 32/32 passed |

### Implementation References

- [Study Session Model](../lib/models/study_session.dart)
- [Session Service](../lib/services/session_service.dart)
- [Cloud Functions](../functions/index.js)
- [Scheduling Logic](../functions/scheduling.js)
- [Session Tests](../test/study_session_test.dart)
- [Emulator Security Rules](../firestore.emulator.rules)

### Evidence

- [Scheduling Tests](screenshots/backend_scheduling_tests.png)
- [Concurrent Requests](screenshots/backend_concurrent_booking.png)
- [Scheduling Lock](screenshots/firestore_schedule_lock.png)
- [Revision Tests](screenshots/backend_session_revision_tests.png)
- [Direct Write Security](screenshots/backend_direct_write_security_tests.png)

### Git Commits

- [0ba1e25](https://github.com/Samuel130527/focusnflow/commit/0ba1e25)
- [e7cef40](https://github.com/Samuel130527/focusnflow/commit/e7cef40)

### Limitations

The observed concurrent booking test does not prove
correctness for every possible transaction interleaving.

Concurrent participant acceptance and membership-change
interactions require further verification.

Production Cloud Functions deployment is unavailable
under the selected Spark plan.

---

## 5. TDR-04: Synchronized Group Focus Timer

### Problem

Independent device timers may drift or display
different remaining durations after reconnection.

### Alternatives Considered

Approach A: Independent local countdown timers.

- Simple and inexpensive.
- Devices can drift apart.
- Difficult to synchronize pause and resume operations.

Approach B: Shared timer state and server-controlled
end timestamps.

- Provides a common timing reference.
- Supports shared pause and resume.
- Requires backend connectivity and clock estimation.

### Selected Approach

A shared Firestore timer document controlled by
authenticated Cloud Functions.

The backend maintains timer status, phase, remaining
duration, end timestamp and revision information.

Clients estimate server time and calculate the
remaining duration locally.

### Remaining-Time Calculation

    remaining = max(0, ceiling(endTime - serverTime))

The result is bounded by the configured phase duration.

### Acceptance Criteria

- Group members must observe the same shared timer state.
- Only authorized group owners may modify timer state.
- Pause must preserve the remaining duration.
- Resume must continue from the preserved duration.
- Remaining time must never become negative.
- Study duration must be between 1 and 120 minutes.
- Break duration must be between 1 and 30 minutes.
- Reopening the timer must reconstruct the countdown.
- Target synchronization difference between connected
  devices: no more than two seconds.

### Verification

| Scenario | Result |
|---|---|
| Timer start | Passed |
| Countdown display | Passed |
| Pause and resume | Manually checked |
| Reset | Manually checked |
| Study and break switching | Manually checked |
| Shared timer observation | Manually checked |
| Reopening running timer | Manually checked |
| Expired timer calculation | Passed |
| Quantitative two-second synchronization target | Not measured |
| Concurrent owner commands | Further testing required |
| Timer model tests | 22/22 passed |

### Implementation References

- [Timer Model](../lib/models/study_timer.dart)
- [Timer Service](../lib/services/timer_service.dart)
- [Backend Timer Logic](../functions/timer.js)
- [Timer Tests](../test/study_timer_test.dart)

### Evidence

- [Running Shared Timer](screenshots/study_timer_running.png)

### Git Commit

[e7cef40](https://github.com/Samuel130527/focusnflow/commit/e7cef40)

### Limitations

Server clock estimation is affected by network latency.

Timer phase transitions are manually controlled.

Comprehensive backend authorization, concurrent
commands and interrupted-network tests remain necessary.

---

## 6. TDR-05: Graduate Personalized Study Optimization

### Problem

Students must allocate limited study time across
multiple courses, deadlines and learning requirements
without creating infeasible schedules.

### Alternatives Considered

Approach A: Deadline-first scheduling.

- Simple and explainable.
- Prioritizes urgent deadlines.
- May allocate excessive time to one task and prevent
  completion of several smaller tasks.

Approach B: Constraint-based multi-heuristic scheduling.

- Evaluates multiple task ordering strategies.
- Incorporates prerequisites and availability.
- Supports workload and completion comparisons.
- Does not guarantee a globally optimal solution.

Approach C: Exact mathematical optimization.

- Could provide stronger optimality guarantees.
- Requires a more complex optimization formulation
  and solver integration.
- Not implemented in the current project.

### Selected Approach

A deterministic constraint-based heuristic planner
that compares deadline-first, minimum-slack and
shortest-task-first scheduling.

### Formal Problem Definition

Each task i contains:

- Estimated study duration p(i).
- Deadline d(i).
- Difficulty q(i).
- Prerequisite task set P(i).
- Optional learning resource.
- Completion indicator x(i).

The planner allocates study blocks within available
time windows after excluding accepted study sessions.

### Optimization Objectives

The candidate plans are compared lexicographically:

1. Maximize the number of completed tasks.
2. Minimize peak daily study workload.
3. Minimize daily workload imbalance.

Deadline-risk count is represented by the number
of unscheduled tasks, not a statistical probability.

### Hard Constraints

- Study blocks must fit within available windows.
- Study blocks must not overlap.
- Completed tasks must receive their required study time.
- Study work must finish before the task deadline.
- Prerequisites must finish before dependent tasks begin.
- Accepted study sessions must be excluded from
  available study periods.
- Recovery breaks must be reserved.
- Infeasible tasks must be reported.

### Cognitive Load Assumptions

Difficulty is represented using three levels:

| Difficulty | Recovery interval |
|---|---:|
| Low | 5 minutes |
| Medium | 10 minutes |
| High | 15 minutes |

These values are configurable planning assumptions
rather than clinical measurements.

### Personalization

The planner incorporates:

- Preferred study duration.
- Daily availability.
- Learning preferences.
- Academic task information.
- Task difficulty.
- Existing accepted sessions.
- Optional learning resources.

Resource recommendations use structured preferences
and task information.

Automatic syllabus extraction and learned behavioral
prediction are not implemented.

### Acceptance Criteria

- No overlapping generated study blocks.
- No scheduled work beyond task deadlines.
- No violation of prerequisite ordering.
- Missing and circular prerequisites must be handled.
- Infeasible tasks must include explanations.
- The selected candidate must not schedule fewer tasks
  than the evaluated deadline-first baseline.
- Workload metrics must be available for comparison.

### Baseline Comparison

A recorded constrained automated test compared
the following outcomes:

| Metric | Deadline-first | Selected heuristic |
|---|---:|---:|
| Completed tasks | 1 | 2 |
| Unscheduled tasks | 2 | 1 |

This demonstrates improvement in one specific test
scenario and does not establish universal superiority.

### Recorded Application Demonstration

| Metric | Observed Result |
|---|---:|
| Total tasks | 3 |
| Scheduled tasks | 3 |
| Unscheduled tasks | 0 |
| Study duration | 270 minutes |
| Recovery duration | 75 minutes |
| Peak daily workload | 195 minutes |
| Workload imbalance | 60 minutes |
| Scheduling overlaps | None |

### Verification

| Test Scenario | Result |
|---|---|
| Deadline constraints | Passed |
| Availability constraints | Passed |
| Prerequisite ordering | Passed |
| Missing prerequisite | Passed |
| Circular dependency | Passed |
| Insufficient availability | Passed |
| Recovery interval allocation | Passed |
| Baseline comparison | Passed |
| Study Planner tests | 28/28 passed |
| Availability Service tests | 10/10 passed |
| Resource Recommendation tests | 12/12 passed |

### Implementation References

- [Study Task Model](../lib/models/study_task.dart)
- [Study Plan Model](../lib/models/study_plan.dart)
- [Planner Service](../lib/services/study_planner_service.dart)
- [Availability Service](../lib/services/availability_service.dart)
- [Recommendation Service](../lib/services/resource_recommendation_service.dart)
- [Planner Tests](../test/study_planner_test.dart)
- [Availability Tests](../test/availability_service_test.dart)
- [Recommendation Tests](../test/resource_recommendation_service_test.dart)

### Evidence

- [Planner Results](screenshots/ai_planner_results.png)
- [Generated Schedule](screenshots/ai_planner_schedule.png)

### Git Commit

[e7cef40](https://github.com/Samuel130527/focusnflow/commit/e7cef40)

### Limitations

The planner is heuristic rather than globally optimal.

Workload imbalance is calculated over days containing
scheduled study work.

The application does not automatically extract syllabus
information or learn cognitive patterns from historical
student behavior.

Further evaluation using larger synthetic datasets
would strengthen the optimization comparison.

---

## 7. Graduate Lifecycle Decision

### Environment Separation

Production Firebase and local Firebase emulators
are maintained as separate environments.

The Android application provides production and
demo build flavors.

This separation prevents emulator testing from
modifying production application data.

### Deployment Trade-Off

The Firebase Spark plan was selected to avoid
paid cloud deployment.

Consequently, Cloud Functions and Cloud Storage
are demonstrated through local emulators.

The production application does not provide the
same backend guarantees as the emulator application.

### Reproducibility

The repository includes:

- Flutter application source code.
- Cloud Functions source code.
- Firebase security rules.
- Composite indexes.
- Emulator configuration.
- Automated tests.
- Testing documentation.
- Android release packages.

### Git Commit

[a4dc7a2](https://github.com/Samuel130527/focusnflow/commit/a4dc7a2)

---

## 8. Demonstration Evidence Index

Actual timestamps will be recorded after the
final demonstration video is completed.

| Technical Challenge | Video Timestamp |
|---|---|
| Real-time room occupancy | Pending recording |
| Course-centric collaboration | Pending recording |
| Group schedule coordination | Pending recording |
| Synchronized focus timer | Pending recording |
| Graduate study optimization | Pending recording |
| Firebase lifecycle and security | Pending recording |

## 9. Conclusion

FocusNFlow addresses the four core technical challenges
through real-time database listeners, transactional
membership management, server-authoritative scheduling
and shared timer state.

The graduate extension demonstrates personalized
constraint-based study planning with baseline comparison.

The recorded automated test suite contains 184 passing
tests. Remaining integration, deployment and verification
limitations are documented in the testing report.

[Final Testing Report](../Testing_Report.md)

[AI Usage Log](../AI_Usage_Log.md)
