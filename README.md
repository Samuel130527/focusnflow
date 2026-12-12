
# FocusNFlow â€” Campus Study Organizer

## Georgia State University

**Course:** CSC6222 â€“ Mobile Application Development
**Project:** Final Project â€“ Project 2
**Student:** Samuel Raju Parisa
**Development Type:** Individual Graduate Project
**Version:** 1.0.0
**Semester:** Fall 2026

---

## 1. Project Overview

FocusNFlow is a mobile application designed to help university
students organize their academic activities, discover study spaces,
collaborate with classmates, schedule study sessions, share learning
resources, and create personalized study plans.

The application combines real-time Firebase services with a
constraint-based study planning algorithm to support individual
productivity and collaborative learning.

## 2. Problem Statement

University students frequently experience difficulties finding
available study spaces, coordinating group meetings, managing
academic deadlines, and maintaining consistent study habits.

FocusNFlow addresses these challenges through a centralized
mobile study workspace that combines room discovery, group
collaboration, scheduling, synchronized focus sessions, and
personalized academic planning.

## 3. Project Objectives

- Provide real-time study room availability.
- Support course-based student collaboration.
- Prevent conflicting study session reservations.
- Provide synchronized group focus timers.
- Generate feasible personalized study schedules.
- Support secure academic resource sharing.
- Demonstrate Firebase integration and mobile application
  development practices.

## 4. Application Features

| Feature | Description |
|---|---|
| Authentication | Email/password and Google Sign-In |
| Student Profile | Academic information, courses and preferences |
| Study Rooms | Real-time occupancy, capacity and amenity filters |
| Study Groups | Course-based groups with membership management |
| Group Messaging | Real-time member-only communication |
| Study Sessions | Invitations, acceptance, revision and cancellation |
| Focus Timer | Server-authoritative synchronized study timer |
| AI Planner | Constraint-based personalized study scheduling |
| My Schedule | Consolidated study session information |
| Study Resources | Group-based PDF and image sharing |
| Notifications | Session invitations and status updates |
| Remote Config | Remote feature visibility and announcements |

## 5. Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform application framework |
| Dart | Application programming language |
| Firebase Authentication | User authentication |
| Cloud Firestore | Real-time application database |
| Cloud Functions | Transactional backend operations |
| Firebase Storage | Study resource storage |
| Firebase Cloud Messaging | Announcement notification integration |
| Firebase Remote Config | Dynamic application configuration |
| Firebase Analytics | Application usage event tracking |
| Firebase Crashlytics | Application crash reporting |
| Node.js | Cloud Functions runtime |
| Git and GitHub | Version control and distribution |
| Firebase Emulator Suite | Local backend development and testing |

## 6. System Architecture

```mermaid
flowchart TD
    A[Flutter User Interface] --> B[Application Services]
    B --> C[Firebase Authentication]
    B --> D[Cloud Firestore]
    B --> E[Cloud Functions]
    B --> F[Firebase Storage]
    B --> G[Firebase Cloud Messaging]
    B --> H[Remote Config]
    B --> I[Analytics and Crashlytics]
    B --> J[Constraint-Based Study Planner]
    E --> D
    E --> K[Session Notification Triggers]
    K --> D
```

The application separates user interface components, data
models, application services, and backend business logic.

Sensitive scheduling and timer operations are handled through
Cloud Functions in the local emulator environment. Firestore
security rules restrict access according to authentication,
ownership, membership, and operator permissions.

## 7. Project Structure

```text
focusnflow/
â”œâ”€â”€ android/
â”‚   â””â”€â”€ app/src/
â”‚       â”œâ”€â”€ production/
â”‚       â””â”€â”€ demo/
â”œâ”€â”€ lib/
â”‚   â”œâ”€â”€ app/
â”‚   â”œâ”€â”€ models/
â”‚   â”œâ”€â”€ screens/
â”‚   â”œâ”€â”€ services/
â”‚   â”œâ”€â”€ firebase_options.dart
â”‚   â””â”€â”€ main.dart
â”œâ”€â”€ functions/
â”‚   â”œâ”€â”€ index.js
â”‚   â”œâ”€â”€ scheduling.js
â”‚   â”œâ”€â”€ timer.js
â”‚   â””â”€â”€ notifications.js
â”œâ”€â”€ test/
â”œâ”€â”€ docs/
â”‚   â””â”€â”€ screenshots/
â”œâ”€â”€ firebase.json
â”œâ”€â”€ firebase.emulator.json
â”œâ”€â”€ firestore.rules
â”œâ”€â”€ firestore.emulator.rules
â”œâ”€â”€ firestore.indexes.json
â”œâ”€â”€ storage.rules
â”œâ”€â”€ storage.emulator.rules
â”œâ”€â”€ pubspec.yaml
â”œâ”€â”€ Testing_Report.md
â”œâ”€â”€ AI_Usage_Log.md
â””â”€â”€ README.md
```

## 8. Firebase Integration

| Firebase Service | Implementation | Environment |
|---|---|---|
| Authentication | Email/password and Google authentication | Production; email in emulator |
| Firestore | Real-time data, security rules and composite indexes | Both |
| Storage | PDF/image upload, download and progress tracking | Emulator |
| Cloud Functions | Scheduling, timer and notification triggers | Emulator |
| Cloud Messaging | Topic subscription and notification handling | Production integration |
| Remote Config | Feature flags and announcement configuration | Production; local defaults in demo |
| Analytics | Authentication and feature usage events | Production integration |
| Crashlytics | Fatal and nonfatal error reporting | Production |

The project uses the Firebase Spark plan.

Cloud Functions and Cloud Storage are implemented and tested
locally using Firebase Emulator Suite rather than deployed to
a paid production backend.

Google Sign-In and a controlled Crashlytics test crash were
verified using production Firebase.

Live FCM delivery and additional production Analytics and
Remote Config scenarios require further verification.

## 9. Database Design

The primary Firestore collections include:

| Collection | Purpose |
|---|---|
| users | Student profiles and personal preferences |
| study_rooms | Study room capacity and occupancy |
| room_operators | Authorized occupancy operators |
| study_groups | Course-based study groups |
| schedule_locks | Backend scheduling concurrency control |

Important subcollections include:

- `users/{uid}/study_tasks`
- `users/{uid}/planner_preferences`
- `users/{uid}/notifications`
- `study_groups/{groupId}/messages`
- `study_groups/{groupId}/sessions`
- `study_groups/{groupId}/timers`
- `study_groups/{groupId}/resources`

Composite Firestore indexes support membership queries,
accepted-session scheduling queries, and notification filtering.

## 10. Core Technical Challenges

### 10.1 Real-Time Study Room Occupancy

Study rooms display current occupancy, capacity, available
seats, amenities, and data freshness.

Firestore snapshot listeners provide real-time updates.

Authorized operators update occupancy using transactions.
Invalid, unavailable, full, unknown, and stale room states
are handled by the application.

### 10.2 Course-Centric Collaboration

Students create and join study groups associated with course
codes.

Membership transactions enforce capacity constraints and
support joining, leaving, owner-controlled removal, and
group closure.

Group messages and shared resources are restricted to
authorized active members.

Course codes organize collaboration but do not independently
verify university enrollment.

### 10.3 Study Session Coordination

Students propose, accept, decline, revise, and cancel study
sessions.

The emulator backend uses Firestore transactions and
per-user scheduling locks to prevent overlapping accepted
sessions.

Session revisions invalidate outdated responses.

The production Spark configuration retains a client-side
scheduling fallback, which does not provide the same
server-authoritative concurrency guarantees.

### 10.4 Synchronized Focus Timer

The focus timer uses a shared Firestore timer document and
server-controlled timer operations.

The application supports:

- Start
- Pause
- Resume
- Reset
- Study and break phases
- Configurable session durations
- Clock synchronization after reconnecting

The group owner controls timer operations, while members
observe the shared timer state.

Timer synchronization is implemented using server timestamps
and estimated server clock offsets.

The timer backend is available in the emulator environment.

## 11. Graduate Extension â€” Personalized AI Study Planner

The AI Planner implements deterministic constraint-based
heuristic scheduling rather than a generative AI model.

### Inputs

- Academic tasks
- Course codes
- Assignment deadlines
- Estimated study duration
- Task difficulty
- Prerequisite relationships
- Available study windows
- Existing accepted study sessions
- Preferred study block duration
- Learning preferences
- Optional learning resources

### Hard Constraints

- Study blocks must fit within available time windows.
- Scheduled work must respect task deadlines.
- Study blocks must not overlap.
- Prerequisite tasks must be completed before dependent tasks.
- Existing accepted sessions must be considered.
- Recovery breaks must be allocated.
- Tasks that cannot be scheduled must be reported.

### Scheduling Approaches

The application compares:

1. Deadline-first baseline scheduling.
2. Minimum-slack scheduling.
3. Shortest-task-first scheduling.

Candidate plans are evaluated according to task completion,
peak daily workload, and workload imbalance.

The selected constraint-based plan is the best evaluated
candidate, not a guaranteed globally optimal solution.

### Evaluation Metrics

- Number of scheduled tasks
- Number of unscheduled tasks
- Task completion rate
- Deadline-risk task count
- Total study duration
- Total recovery duration
- Peak daily workload
- Workload imbalance
- Scheduling overlaps

### Personalization

The planner stores student preferences and provides
resource recommendations based on learning preferences
and task information.

Recovery durations are configurable planning assumptions,
not medical or psychological assessments.

The current implementation uses structured task information
entered by the student. Automatic syllabus extraction and
learned behavioral prediction are not implemented.

## 12. Security and Privacy

Security mechanisms include:

- Firebase user authentication
- Owner-only student profile access
- Operator-only occupancy updates
- Transactional group membership management
- Member-only group messaging
- Member-only study resource access
- Owner-controlled timer operations
- Session revision validation
- Server-side scheduling conflict checks in emulator mode
- Restricted direct writes to backend-managed documents
- File type and upload size validation

Development and testing use synthetic student accounts
where possible.

Firebase client configuration files are included for
application initialization. Private service account keys
and signing credentials must not be committed.

## 13. Android Application Downloads

Download the APKs from the GitHub Releases page:

[FocusNFlow Releases](https://github.com/Samuel130527/focusnflow/releases)

### Production APK

`FocusNFlow-production.apk`

- Connects to production Firebase.
- Supports production authentication and Firestore.
- Uses Firebase Remote Config, Analytics and Crashlytics.
- Does not provide deployed Cloud Functions or Storage.

### Demo APK

`FocusNFlow-demo.apk`

- Connects to local Firebase emulators.
- Demonstrates transactional scheduling, synchronized timers,
  resource sharing and backend-generated notifications.
- Requires a running Firebase Emulator Suite.
- Requires USB port forwarding when installed on a physical
  Android device.

Both APKs use development signing for academic demonstration.

## 14. Development Setup

### Prerequisites

- Flutter SDK
- Dart SDK
- Android SDK and platform-tools
- Git
- Node.js and npm
- Firebase CLI
- Java 21 for Firebase emulators

Flutter 3.47.2 was used during development.

Use a Node.js version compatible with the runtime declared
in `functions/package.json`.

### Clone the Repository

```bash
git clone https://github.com/Samuel130527/focusnflow.git
cd focusnflow
flutter pub get
```

### Install Backend Dependencies

```bash
cd functions
npm ci
cd ..
```

### Start Firebase Emulators

```bash
firebase emulators:start --only auth,firestore,functions,storage --project demo-focusnflow --config firebase.emulator.json
```

Firebase Emulator UI:

http://localhost:4000

| Service | Port |
|---|---|
| Authentication | 9099 |
| Firestore | 8080 |
| Cloud Functions | 5001 |
| Storage | 9199 |
| Emulator UI | 4000 |

The emulator starts with an empty database unless an existing
emulator export is imported.

Create synthetic student accounts and profiles, then create
study groups through the application.

Study room documents and authorized operator records must
be initialized through the emulator administration interface.

### Run on Chrome

```bash
flutter run -d chrome --dart-define=USE_FIREBASE_EMULATORS=true
```

### Run on a Physical Android Device

Enable USB debugging and connect the Android device.

```bash
adb devices
adb reverse tcp:9099 tcp:9099
adb reverse tcp:8080 tcp:8080
adb reverse tcp:5001 tcp:5001
adb reverse tcp:9199 tcp:9199
adb reverse --list
```

Run the demo flavor:

```bash
flutter run --flavor demo --dart-define=USE_FIREBASE_EMULATORS=true --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1
```

USB forwarding may need to be restored after disconnecting
the Android device.

### Run Production Android Flavor

```bash
flutter run --flavor production
```

### Build Production APK

```bash
flutter build apk --release --flavor production
```

### Build Demo APK

```bash
flutter build apk --release --flavor demo --dart-define=USE_FIREBASE_EMULATORS=true --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1
```

## 15. Testing and Verification

### Static Analysis

```bash
flutter analyze
```

### Automated Tests

```bash
flutter test
```

Recorded development results:

- Flutter analysis: No issues found.
- Automated Flutter tests: 184 passed.
- Production Android release APK: Successfully built.
- Demo Android release APK: Successfully built.
- Both APKs: Successfully installed on a physical Android device.
- Both release dashboards: Visually verified.

Additional manual and backend integration testing covers
authentication, room occupancy, group membership, messaging,
session scheduling, timer behavior, resource sharing,
notifications, and study planning.

Detailed results and remaining verification limitations are
documented in the testing report.

[View Testing Report](Testing_Report.md)

## 16. Application Screenshots

### Authentication and Dashboard

| Login | Dashboard |
|---|---|
| ![Login](docs/screenshots/login_screen.jpg) | ![Dashboard](docs/screenshots/dashboard.jpg) |

### Study Room Discovery

![Study Rooms](docs/screenshots/study_rooms_screen.png)

### Study Groups

![Study Group](docs/screenshots/group_details_owner.png)

### Group Messaging

![Group Messaging](docs/screenshots/group_chat_first_message.png)

### Study Session Scheduling

![Study Session](docs/screenshots/session_realtime_confirmed.png)

### Synchronized Focus Timer

![Focus Timer](docs/screenshots/study_timer_running.png)

### AI Study Planner

![Planner Results](docs/screenshots/ai_planner_results.png)

![Planner Schedule](docs/screenshots/ai_planner_schedule.png)

### Backend Concurrency Testing

![Concurrent Booking](docs/screenshots/backend_concurrent_booking.png)

### Security Testing

![Security Testing](docs/screenshots/backend_direct_write_security_tests.png)

## 17. Known Limitations

- Cloud Functions and Storage are not deployed to production
  because the project uses the Firebase Spark plan.
- The demo APK requires a running local backend.
- Production scheduling has weaker concurrency guarantees
  than the transactional emulator backend.
- Live FCM delivery requires additional verification.
- Production feature visibility depends on Remote Config.
- Campus enrollment is not independently verified.
- The AI planner uses heuristic optimization rather than
  a globally optimal mathematical solver.
- Automated tests do not cover every integration,
  concurrency, or offline scenario.
- Both APKs use development signing.

## 18. Future Enhancements

- Production deployment of Cloud Functions and Storage.
- University single sign-on and enrollment verification.
- Automated syllabus and assignment extraction.
- Expanded personalized learning recommendations.
- Improved offline synchronization.
- Additional backend security and concurrency testing.
- Private session-specific push notifications.
- Production application signing and distribution.

## 19. AI-Assisted Development

AI tools were used to support development, debugging,
implementation guidance, testing preparation, and
documentation.

AI-assisted contributions, student modifications,
verification activities, and learning outcomes are
documented separately.

[View AI Usage Log](AI_Usage_Log.md)

## 20. Project Deliverables

- [GitHub Source Repository](https://github.com/Samuel130527/focusnflow)
- [Android APK Downloads](https://github.com/Samuel130527/focusnflow/releases)
- [Testing Report](Testing_Report.md)
- [AI Usage Log](AI_Usage_Log.md)
- [Technical Decision Records](docs/Technical_Decision_Records.md)
- [Final PowerPoint Presentation](docs/FocusNFlow_Final_Presentation.pptx)
- [Final Demonstration Video](https://youtu.be/sd9n3ApHecY)
- [Individual Signed Statement](docs/SIGNED_STATEMENT.pdf)
- [Original Project Proposal](docs/FocusNFlow_GRAD_S03_Proposal.docx)

## 21. Acknowledgments

Georgia State University

Department of Computer Science

Mobile Application Development â€“ CSC6222

Developed as an individual graduate-level academic project
during Fall 2026.
