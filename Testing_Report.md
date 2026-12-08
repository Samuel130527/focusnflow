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