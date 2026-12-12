# FocusNFlow – Testing Report

**Student Name:** Samuel Raju Parisa  
**University:** Georgia State University  
**Course:** CSC6222  
**Project:** FocusNFlow – Campus Study Organizer  
**Last Updated:** December 5, 2026

## 1. Testing Environment

- Operating System: Windows 11
- Framework: Flutter
- Programming Language: Dart
- Backend: Firebase
- Database: Cloud Firestore
- Testing Platforms: Android device, Google Chrome and Microsoft Edge
- Testing Methods: Manual functional testing, automated unit testing and static code analysis

## 2. Authentication and Student Profile

The authentication module was tested using student accounts. I verified account registration, login, dashboard navigation and student profile storage in Firestore.

| Test Case | Result |
|---|---|
| Student registration | Passed |
| Email and password login | Passed |
| Dashboard navigation | Passed |
| Student profile creation | Passed |
| Profile data persistence | Passed |
| Google sign-in | Pending verification |

## 3. Study Room Discovery

I tested the study room discovery module using different room capacities, amenities and occupancy values. The application displays room availability based on the stored occupancy information.

| Test Case | Result |
|---|---|
| Study room listing | Passed |
| Capacity filtering | Passed |
| Amenity filtering | Passed |
| Room details | Passed |
| Real-time occupancy display | Passed |
| Stale occupancy detection | Passed |
| Occupancy increment | Passed |
| Occupancy decrement | Passed |
| Full room boundary | Passed |
| Empty room boundary | Passed |
| Operator controls | Passed |
| Unauthorized student UI restrictions | Passed |
| Automated occupancy model tests | 12/12 passed |

## 4. Study Groups

I tested the Study Groups module using multiple student accounts. The testing focused on group creation, membership management, capacity restrictions and owner permissions.

| Test Case | Result |
|---|---|
| Create study group | Passed |
| Firestore data persistence | Passed |
| Course-based group searching | Implemented |
| Join study group | Passed |
| Leave study group | Passed |
| Rejoin study group | Passed |
| Owner removes member | Passed |
| Group capacity restriction | Passed – manual |
| Concurrent joining | Manual check completed |
| Unauthenticated group access | Manual security check completed |
| Authenticated group access | Manual security check completed |
| Unauthorized group deletion | Manual security check completed |
| Close study group | Passed – manual |
| Automated Study Group model tests | 16/16 passed |

## 5. Automated Testing Results

The automated tests cover room occupancy calculations, membership validation, capacity boundaries, duplicate membership prevention and basic application behavior.

| Test Category | Passed |
|---|---|
| Existing widget test | 1 |
| Study Room model tests | 12 |
| Study Group model tests | 16 |
| Total | 29 |

**Total tests executed:** 29  
**Tests passed:** 29  
**Tests failed:** 0  
**Pass rate:** 100%

## 6. Static Code Analysis

Command: `flutter analyze`

Result: No issues found.

Command: `flutter test`

Result: 29 tests passed.

## 7. Testing Evidence

Screenshots collected during development and testing are maintained in the `docs/screenshots/` directory of the GitHub repository.

## 8. Current Limitations

The automated tests primarily validate application and model logic. Additional integration testing is required to verify simultaneous Firestore transactions and comprehensive database security.

The manual concurrent joining check does not independently prove that overlapping transaction conflicts occurred.

Google sign-in verification and course enrollment enforcement also remain outstanding.

## 9. Upcoming Testing

- Real-time group messaging
- Member-only message access
- Group session scheduling
- Schedule conflict detection
- Synchronized focus timer
- AI study planning
- Graduate personalized study optimization
- Firebase service integration
- Android APK testing

## 10. Conclusion

The testing completed so far shows that the implemented authentication, student profile, study room and study group features are functioning in the tested scenarios. All 29 automated tests passed, and Flutter static analysis reported no issues. Further testing will be performed as the remaining modules are developed.


## 11. Real-Time Group Messaging – Week 3

**Testing Date:** December 5, 2026

The group messaging feature was implemented using Flutter and Cloud Firestore. I tested the messaging functionality using multiple student accounts in separate browser sessions.

### Testing Results

| Test Case | Result |
|---|---|
| Group Chat navigation | Passed |
| Empty chat screen | Passed |
| Send message | Passed |
| Receive message | Passed – manual |
| Real-time synchronization | Passed – manual |
| Sender identification | Passed |
| Timestamp display | Passed |
| Message ordering | Manual check completed |
| Delete own message | Passed – manual |
| Deleted-message placeholder | Passed – manual |
| Unauthorized deletion UI restriction | Passed – manual |
| Membership access revocation | Passed – manual |
| Basic Firestore security checks | Manual checks completed |
| Offline behavior | Manual check completed |
| Network reconnection | Manual check completed |
| Automated Group Message model tests | 17/17 passed |

### Current Automated Test Summary

| Test Category | Tests Passed |
|---|---|
| Widget test | 1 |
| Study Room model tests | 12 |
| Study Group model tests | 16 |
| Group Message model tests | 17 |
| Total | 46 |

### Design Decisions

Messages are stored in a Firestore subcollection associated with each study group. Only active group members are authorized to access messages. Server timestamps are used for message ordering.

Soft deletion removes the original message content while retaining a deleted-message placeholder. Message length is limited to 1,000 characters, and the chat retrieves the latest 100 messages.

### Limitations

Offline message queuing is not currently implemented. Additional database-level tests are required for unauthorized message updates, sender impersonation and cached-data protection after membership removal.

The automated tests validate model logic rather than complete Firestore integration.

## Study Session Scheduling and Firebase Emulator Testing

**Testing date:** December 8, 2026

### Implemented Features

- Study session creation and scheduling.
- Participant acceptance and decline.
- Session revision and cancellation.
- Client-side schedule conflict detection.
- Cross-group schedule conflict checking.
- Firebase Emulator Suite integration.
- Separate local and production Firebase configurations.

### Verified Results

| Test | Result |
|---|---|
| Flutter static analysis | No issues found |
| Automated Flutter tests | 78 passed |
| Authentication Emulator startup | Passed |
| Firestore Emulator startup | Passed |
| Functions Emulator startup | Passed |
| Local student registration | Passed |
| Student dashboard navigation | Passed |
| Local student profile creation | Passed |
| Firestore profile persistence | Passed |

### Current Limitations

- Server-side schedule conflict prevention is pending.
- Concurrent scheduling requests require additional testing.
- Node.js 20 is currently used instead of the configured Node.js 24 runtime.
- Cloud Functions business logic has not yet been implemented.
- Production Cloud Functions deployment is pending.
- Local unauthorized Firestore access tests remain pending.

---

## 12. Final Testing and Verification

**Testing Period:** December 8–12, 2026

This section supersedes the earlier interim testing results
and pending implementation statuses.

### 12.1 Final Testing Environment

- Operating System: Windows 11
- Flutter SDK: 3.47.2
- Programming Language: Dart
- Physical Android Device: V2312
- Android Version: Android 15
- Browser Testing: Google Chrome
- Production Firebase Project: focusnflow-gsu-2026
- Local Firebase Project: demo-focusnflow
- Firebase Plan: Spark
- Backend Testing: Firebase Emulator Suite
- Java Runtime: Java 21
- Version Control: Git and GitHub

### 12.2 Final Automated Testing Results

| Test Category | Tests Passed |
|---|---:|
| Application widget test | 1 |
| Study Room model | 12 |
| Study Group model | 16 |
| Group Message model | 17 |
| Study Session model | 32 |
| Study Timer model | 22 |
| Study Planner | 28 |
| Availability Service | 10 |
| Resource Recommendation Service | 12 |
| Application Notification model | 17 |
| Study Resource model | 17 |
| Total | 184 |

- Total tests executed: 184
- Tests passed: 184
- Tests failed: 0
- Pass rate: 100%
- Flutter static analysis: No issues found

These results represent the recorded automated test suite.
They do not establish complete integration test coverage.

### 12.3 Transactional Study Session Scheduling

Cloud Functions were implemented to provide server-side
session creation, participant responses, revision,
cancellation and scheduling conflict prevention.

| Test Scenario | Result |
|---|---|
| Authenticated backend connection | Passed |
| Unauthenticated backend request | Rejected correctly |
| Valid session creation | Passed |
| Same-group overlapping session | Rejected correctly |
| Cross-group overlapping session | Rejected correctly |
| Back-to-back sessions | Passed |
| Invalid session duration | Rejected correctly |
| Concurrent overlapping booking requests | One accepted, one rejected |
| Conflicting participant acceptance | Rejected correctly |
| Valid participant acceptance | Passed |
| Participant decline | Passed |
| Unauthorized session revision | Rejected correctly |
| Conflicting session revision | Rejected correctly |
| Valid session revision | Passed |
| Outdated revision response | Rejected correctly |
| Unauthorized cancellation | Rejected correctly |
| Organizer cancellation | Passed |
| Duplicate cancellation | Rejected correctly |
| Acceptance of cancelled session | Rejected correctly |
| Booking after cancellation | Passed |
| Direct unauthorized session update | Rejected correctly |
| Direct schedule lock access | Rejected correctly |

The concurrent booking scenario was tested using two
overlapping requests. One request succeeded and the
other was rejected.

This demonstrates the observed behavior for the tested
scenario but does not establish correctness for every
possible concurrent execution.

Evidence:

- [Backend scheduling](docs/screenshots/backend_scheduling_tests.png)
- [Concurrent booking](docs/screenshots/backend_concurrent_booking.png)
- [Firestore schedule lock](docs/screenshots/firestore_schedule_lock.png)
- [Session revision](docs/screenshots/backend_session_revision_tests.png)
- [Session cancellation](docs/screenshots/backend_session_cancellation_tests.png)
- [Direct write security](docs/screenshots/backend_direct_write_security_tests.png)

### 12.4 Synchronized Study Timer

The timer uses a shared Firestore document and
server-authoritative Cloud Functions.

| Test Scenario | Result |
|---|---|
| Timer screen navigation | Passed |
| Start study timer | Passed |
| Countdown display | Passed |
| Pause and resume | Manually checked |
| Timer reset | Manually checked |
| Study and break phase switching | Manually checked |
| Duration configuration | Manually checked |
| Shared timer observation | Manually checked |
| Reopening a running timer | Manually checked |
| Remaining-time calculation | Passed |
| Expired timer calculation | Passed |
| Automated timer model tests | 22/22 passed |

Additional backend authorization, concurrent timer
control and network interruption tests are required.

Evidence:

- [Running study timer](docs/screenshots/study_timer_running.png)

### 12.5 Graduate AI Study Planner

The planner compares deadline-first scheduling with
alternative constraint-based scheduling heuristics.

| Test Scenario | Result |
|---|---|
| Valid task scheduling | Passed |
| Deadline constraints | Passed |
| Availability constraints | Passed |
| Overlapping study blocks | Passed |
| Prerequisite ordering | Passed |
| Missing prerequisites | Passed |
| Circular dependencies | Passed |
| Insufficient available time | Passed |
| Difficulty-based recovery | Passed |
| Unscheduled task reporting | Passed |
| Baseline comparison | Passed |
| Availability service tests | 10/10 passed |
| Resource recommendation tests | 12/12 passed |
| Planner automated tests | 28/28 passed |

A constrained test scenario demonstrated that the
deadline-first baseline scheduled one task while the
selected alternative heuristic scheduled two tasks.

This result demonstrates an improvement for that
specific test case, not universal superiority.

One recorded application demonstration scheduled
three out of three tasks, with:

- Total study duration: 270 minutes
- Total recovery duration: 75 minutes
- Peak daily workload: 195 minutes
- Workload imbalance: 60 minutes
- Scheduling overlaps: None

The planner supports structured task information,
deadlines, difficulty, prerequisites, availability,
learning preferences and optional resources.

Automatic syllabus extraction and learned behavioral
prediction are not implemented.

Recovery intervals represent nonmedical planning
assumptions.

Evidence:

- [Planner evaluation results](docs/screenshots/ai_planner_results.png)
- [Generated study schedule](docs/screenshots/ai_planner_schedule.png)

### 12.6 Session Notifications

Two Firestore-triggered Cloud Functions generate
in-app notifications when study sessions are created
or updated.

| Test Scenario | Result |
|---|---|
| Session invitation notification | Passed |
| Session confirmation notification | Passed |
| Session revision notification | Passed |
| Session cancellation notification | Passed |
| Notification document creation | Passed |
| Notification center display | Passed |
| Unread notification badge | Passed |
| Notification model tests | 17/17 passed |
| Complete notification deep-link verification | Additional testing required |
| Live FCM delivery | Additional testing required |

The application implements generic FCM announcement
topic subscriptions separately from private Firestore
session notifications.

Private session-specific push delivery is not implemented.

### 12.7 Study Resource Sharing

Firebase Storage integration supports group-based
sharing of PDF and supported image files.

| Test Scenario | Result |
|---|---|
| Storage Emulator initialization | Passed |
| PDF file selection | Passed |
| PDF upload | Passed |
| Resource metadata creation | Passed |
| Uploaded resource display | Passed |
| File size validation | Automated tests passed |
| Supported file type validation | Automated tests passed |
| Resource model tests | 17/17 passed |
| Complete download and image preview verification | Additional testing required |
| Cross-account storage security verification | Additional testing required |

The maximum supported upload size is 10 MB.

Cloud Storage is tested locally because the project
uses the Firebase Spark plan.

### 12.8 Firebase Service Verification

| Firebase Service | Final Status |
|---|---|
| Authentication | Email/password and Google Sign-In verified |
| Cloud Firestore | Real-time application data verified |
| Cloud Functions | Local emulator execution verified |
| Cloud Storage | Local PDF upload verified |
| Cloud Messaging | Implemented; live delivery pending |
| Remote Config | Integrated; production feature visibility observed |
| Analytics | Event instrumentation implemented; live event verification pending |
| Crashlytics | Controlled Android test crash verified |

Firestore composite indexes were configured and
deployed successfully.

Production query regression testing remains necessary.

The controlled Crashlytics test crash was observed
in the Firebase Console. Test crash controls are
excluded from normal builds unless explicitly enabled.

### 12.9 Android APK Testing

Two separate Android application flavors were
configured to distinguish production Firebase
from local emulator functionality.

| Test | Production APK | Demo APK |
|---|---|---|
| Release build | Passed | Passed |
| Physical device installation | Passed | Passed |
| Application startup | Passed | Passed |
| Dashboard display | Passed | Passed |
| GitHub Release upload | Passed | Passed |

Application packages:

- FocusNFlow-production.apk
- FocusNFlow-demo.apk

The production application connects to production
Firebase services.

The demo application requires a running Firebase
Emulator Suite and USB port forwarding for the
configured localhost connection.

Both APKs use development signing.

The production AI Planner card was observed hidden
while the demo planner card was visible. Production
feature visibility is controlled by Remote Config.
The final enabled production state requires confirmation.

Successful installation and dashboard display do not
establish that every feature was retested in release mode.

Download:

https://github.com/Samuel130527/focusnflow/releases

### 12.10 Security Verification

Security testing included:

- Authentication-based document access.
- Owner-only profile access.
- Operator-restricted room occupancy controls.
- Group membership and capacity restrictions.
- Member-only group messaging.
- Unauthorized session modification rejection.
- Backend-managed scheduling lock protection.
- Session revision validation.
- Resource file validation.

The emulator configuration restricts direct client
writes to backend-managed session and timer documents.

The production scheduling fallback does not provide
the same server-authoritative concurrency guarantees.

### 12.11 Final Known Limitations

- Cloud Functions and Storage are not deployed to
  production under the selected Firebase Spark plan.
- The demo APK requires a local backend.
- Production scheduling has weaker concurrency
  guarantees than the emulator backend.
- Campus enrollment is not independently verified.
- Offline message queuing is not implemented.
- Comprehensive offline and concurrency testing
  remains incomplete.
- Live FCM and Analytics delivery require verification.
- Automatic syllabus extraction is not implemented.
- Personalized behavioral prediction is not implemented.
- The study planner does not guarantee a global optimum.
- Both APKs use development signing.
- Node.js 20 was used during local development despite
  the configured Node.js 24 Functions runtime.

### 12.12 Final Conclusion

FocusNFlow demonstrates a mobile academic productivity
application integrating real-time study room discovery,
course-based collaboration, study session coordination,
synchronized timers, resource sharing, notifications
and personalized constraint-based study planning.

The recorded automated test suite passed all 184 tests,
and Flutter static analysis reported no issues.

Both Android release packages were successfully built,
installed on a physical Android device and published
through GitHub Releases.

The project demonstrates the implemented functionality
within the tested environments while documenting
deployment, security and verification limitations.
