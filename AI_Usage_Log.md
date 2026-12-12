# FocusNFlow – AI Usage Log

**Student:** Samuel Raju Parisa  
**University:** Georgia State University  
**Course:** CSC6222  
**Project:** FocusNFlow – Campus Study Organizer  
**Team:** Individual Project  
**AI Tool:** OpenAI ChatGPT

## 1. Purpose of AI Usage

ChatGPT was used during project development for technical guidance, implementation suggestions, code generation, debugging, testing guidance and documentation support.

The following entries summarize the AI assistance received during development.

## 2. Authentication and Student Profiles

**Date:** November 30, 2026

**Prompt/Purpose:** Implement Firebase authentication, dashboard navigation and persistent student profiles.

**AI Contribution:** Suggested Flutter screen structure, authentication integration, Firestore profile storage and security rules.

**Material Used:** Authentication screens, profile model, profile service and dashboard implementation guidance.

**Verification:** Account registration, login, profile storage and Flutter analysis.

**Git Commit:** 09d8218

**Learning:** Firebase authentication, user-specific document storage and profile access control.

## 3. Study Room Discovery and Occupancy

**Date:** December 2–3, 2026

**Prompt/Purpose:** Implement real-time study room discovery, capacity filtering and secure occupancy management.

**AI Contribution:** Generated implementation suggestions for room models, Firestore streams, occupancy transactions, operator permissions and automated tests.

**Material Used:** Study room model, room service, occupancy service, room screens and security rules.

**Verification:** Manual room filtering, occupancy boundary checks, operator controls and 13 passing automated tests.

**Git Commit:** c0081fb

**Learning:** Real-time database streams, transaction-based updates, stale data detection and role-based permissions.

**Limitation:** Automated transaction concurrency verification remains outstanding.

## 4. Study Groups and Membership Management

**Date:** December 3–5, 2026

**Prompt/Purpose:** Implement course-based study groups with secure membership and capacity restrictions.

**AI Contribution:** Generated model, service, interface, security rule and unit test code suggestions.

**Material Used:** Study Group model, Group Service, group creation and details screens, Firestore rules and automated tests.

**Verification:** Manual group creation, joining, leaving, member removal, capacity checks and 29 passing automated tests.

**Git Commit:** fd1afa8

**Learning:** Membership validation, Firestore transactions, capacity enforcement and owner permissions.

**Limitation:** Manual concurrency checks do not independently establish overlapping transaction execution.

## 5. Real-Time Group Messaging

**Date:** December 5, 2026

**Prompt/Purpose:** Implement member-only real-time messaging, sender identification, timestamps and message deletion.

**AI Contribution:** Generated Group Message model, Messaging Service, Group Chat screen, Firestore security rules and 17 automated model tests.

**Material Used:** group_message.dart, message_service.dart, group_chat_screen.dart, group_details_screen.dart, group_message_test.dart and firestore.rules.

**Verification:** Flutter analysis reported no issues, and 46 automated tests passed during development. Manual messaging, deletion, access revocation and reconnection checks were performed.

**Git Commit:** 3081a9e

**Learning:** Firestore subcollections, server timestamps, real-time messaging, soft deletion and membership-based access control.

**Limitation:** Offline message queuing, comprehensive security integration tests and cached-message protection require additional work.

## 6. Student Review and Decisions

For each module, record which AI-generated suggestions were accepted, modified or rejected, why those decisions were made, and what was independently verified.

Add the original prompts or conversation references where available.

## 7. References

- OpenAI ChatGPT – https://chatgpt.com/
- Flutter documentation – https://docs.flutter.dev/
- Firebase documentation – https://firebase.google.com/docs
- Project repository – https://github.com/Samuel130527/focusnflow


## 8. Study Session Scheduling

**Date:** December 6-8, 2026

**AI Tool:** OpenAI ChatGPT

**Prompt/Purpose:** Implement study session creation,
participant responses, revision, cancellation and
schedule conflict detection.

**AI Contribution:** Generated implementation guidance,
Dart models, service code, interface components,
security rules and automated tests.

**Material Used:**

- study_session.dart
- session_service.dart
- Study session screens
- study_session_test.dart
- firestore.rules

**Accepted/Modified:** The client-side scheduling
implementation was retained as a production fallback.
Server-side scheduling was subsequently introduced
for stronger concurrency protection.

**Verification:** Flutter static analysis reported
no issues, and the cumulative automated test suite
reached 78 passing tests.

**Git Commit:** 0ba1e25

**Learning Topics:** Session lifecycle management,
time interval validation, participant responses and
revision-based conflict prevention.

## 9. Firebase Emulator and Transactional Backend

**Date:** December 8, 2026

**AI Tool:** OpenAI ChatGPT

**Prompt/Purpose:** Implement server-authoritative
scheduling and prevent overlapping study sessions.

**AI Contribution:** Generated Cloud Functions code,
transactional scheduling logic, per-user scheduling
locks, security rules and backend testing commands.

**Material Used:**

- functions/index.js
- functions/scheduling.js
- firebase.emulator.json
- firestore.emulator.rules
- session_service.dart

**Accepted/Modified:** Separate production and emulator
environments were maintained. Direct client writes
to backend-managed session documents were restricted
in the emulator environment.

**Verification:**

- Authenticated backend requests succeeded.
- Unauthorized requests were rejected.
- Overlapping sessions were rejected.
- Back-to-back sessions were permitted.
- Two concurrent overlapping requests resulted in
  one successful request and one rejected request.
- Direct unauthorized scheduling writes were rejected.

**Git Commit:** e7cef40

**Learning Topics:** Callable Cloud Functions,
transaction isolation, scheduling locks, authorization
and server-side validation.

**Limitation:** Comprehensive concurrency testing
remains incomplete.

## 10. Synchronized Focus Timer

**Date:** December 8, 2026

**AI Tool:** OpenAI ChatGPT

**Prompt/Purpose:** Implement a synchronized group
focus timer supporting start, pause, resume,
reset and study/break phases.

**AI Contribution:** Generated timer models, backend
operations, Flutter service code, interface components
and automated tests.

**Material Used:**

- study_timer.dart
- timer_service.dart
- study_timer_screen.dart
- functions/timer.js
- study_timer_test.dart

**Accepted/Modified:** Shared server-controlled timer
state was selected instead of independent local
countdown timers.

**Verification:** The running timer was demonstrated,
and 22 timer model tests passed. The cumulative
automated test suite reached 100 passing tests.

**Git Commit:** e7cef40

**Learning Topics:** Server timestamps, clock offset
estimation, shared state and timer synchronization.

**Limitation:** Quantitative synchronization accuracy
and comprehensive concurrent control tests remain
outstanding.

## 11. Graduate AI Study Planner

**Date:** December 8-9, 2026

**AI Tool:** OpenAI ChatGPT

**Prompt/Purpose:** Implement personalized academic
study scheduling with deadlines, prerequisites,
availability, workload balancing and recovery breaks.

**AI Contribution:** Generated constraint-based
heuristic scheduling code, task models, planner
interfaces, evaluation metrics and automated tests.

**Material Used:**

- study_task.dart
- study_plan.dart
- study_planner_service.dart
- planner_storage_service.dart
- study_planner_screen.dart
- study_planner_test.dart

**Accepted/Modified:** Multiple deterministic
scheduling heuristics were compared instead of
introducing a generative AI dependency.

The planner evaluates deadline-first, minimum-slack
and shortest-task-first strategies.

**Verification:** All 28 planner tests passed.
The cumulative automated test suite reached
128 passing tests.

A constrained test case demonstrated one completed
task using the baseline and two completed tasks
using the selected alternative heuristic.

**Git Commit:** e7cef40

**Learning Topics:** Constraint-based scheduling,
heuristic optimization, prerequisite dependencies,
baseline evaluation and workload metrics.

**Limitation:** The planner does not guarantee
global optimality. Automatic syllabus extraction
and learned behavioral prediction are not implemented.

## 12. Personalized Availability and Recommendations

**Date:** December 9, 2026

**AI Tool:** OpenAI ChatGPT

**Prompt/Purpose:** Improve study planning through
accepted-session exclusion, persistent preferences
and personalized learning resource recommendations.

**AI Contribution:** Generated availability processing,
recommendation logic, preference models, storage
integration and automated tests.

**Material Used:**

- availability_service.dart
- my_schedule_service.dart
- resource_recommendation_service.dart
- planner_preferences.dart
- planner_storage_service.dart

**Accepted/Modified:** Structured learning preferences
and configurable study durations were incorporated
into the planner.

**Verification:** Availability and recommendation
tests passed, bringing the cumulative automated
test suite to 150 passing tests.

**Learning Topics:** Availability interval subtraction,
preference persistence and explainable recommendations.

**Limitation:** Recommendations are rule-based and
do not learn from historical student behavior.

## 13. Session Notifications and Cloud Messaging

**Date:** December 9-11, 2026

**AI Tool:** OpenAI ChatGPT

**Prompt/Purpose:** Implement session notifications,
unread indicators and Firebase Cloud Messaging.

**AI Contribution:** Generated Firestore-triggered
Cloud Functions, notification models, service code,
notification center interfaces and FCM integration.

**Material Used:**

- functions/notifications.js
- app_notification.dart
- notification_service.dart
- notifications_screen.dart
- push_notification_service.dart

**Accepted/Modified:** Private session notifications
were implemented using Firestore. FCM was integrated
separately for general announcement topics.

**Verification:** Session invitation, confirmation,
revision and cancellation notifications were observed
in the emulator environment.

The cumulative automated test suite reached
167 passing tests.

**Git Commit:** d08cba7

**Learning Topics:** Event-driven backend operations,
notification state, topic subscriptions and access
control.

**Limitation:** Live FCM delivery and complete
notification deep-link behavior require further
verification.

## 14. Secure Study Resource Sharing

**Date:** December 11, 2026

**AI Tool:** OpenAI ChatGPT

**Prompt/Purpose:** Implement secure PDF and image
sharing within study groups.

**AI Contribution:** Generated Firebase Storage
integration, upload progress handling, resource
metadata models, interface code, security rules
and automated tests.

**Material Used:**

- study_resource.dart
- storage_service.dart
- study_resources_screen.dart
- storage.rules
- storage.emulator.rules
- study_resource_test.dart

**Accepted/Modified:** Resource access was restricted
to active group members. Uploads were limited to
supported file types and a maximum size of 10 MB.

**Verification:** A PDF upload was successfully
demonstrated using the Storage Emulator.

All 17 resource model tests passed, bringing the
cumulative automated test suite to 184 tests.

**Git Commit:** d08cba7

**Learning Topics:** File validation, upload progress,
storage permissions and metadata consistency.

**Limitation:** Complete download, cross-account
authorization and failure recovery testing remain
outstanding.

## 15. Remote Config, Analytics and Crashlytics

**Date:** December 11-12, 2026

**AI Tool:** OpenAI ChatGPT

**Prompt/Purpose:** Integrate dynamic feature
configuration, application analytics and crash reporting.

**AI Contribution:** Generated Firebase service
wrappers, initialization logic, event instrumentation
and controlled crash testing instructions.

**Material Used:**

- remote_config_service.dart
- analytics_service.dart
- crashlytics_service.dart
- main.dart
- dashboard_screen.dart

**Accepted/Modified:** Remote Config feature flags
were added for planner and resource visibility.
Crash testing controls were restricted to explicitly
enabled test builds.

**Verification:** A controlled Android test crash
was observed in Firebase Crashlytics.

Flutter static analysis reported no issues,
and all 184 automated tests passed.

**Git Commit:** 6e4f4c6

**Learning Topics:** Feature flags, event instrumentation,
crash diagnostics and environment-specific configuration.

**Limitation:** Live Analytics events and additional
Remote Config scenarios require verification.

## 16. Google Authentication and Firestore Indexes

**Date:** December 12, 2026

**AI Tool:** OpenAI ChatGPT

**Prompt/Purpose:** Complete Google Sign-In and
configure Firestore composite indexes.

**AI Contribution:** Generated Google authentication
integration guidance, authentication service changes,
index configuration and query modifications.

**Material Used:**

- auth_service.dart
- login_screen.dart
- firestore.indexes.json
- group_service.dart
- my_schedule_service.dart
- notification_service.dart
- functions/scheduling.js

**Accepted/Modified:** Google authentication was
enabled for supported production platforms.
Composite indexes were introduced for membership,
session scheduling and notification queries.

**Verification:** Google authentication was observed
in Firebase Authentication.

Firestore index deployment completed successfully.
All 184 automated tests passed.

**Git Commit:** 6e4f4c6

**Learning Topics:** OAuth configuration, Android
signing fingerprints and composite database indexes.

**Limitation:** Additional production query regression
testing is required.

## 17. Android Build and Deployment

**Date:** December 12, 2026

**AI Tool:** OpenAI ChatGPT

**Prompt/Purpose:** Prepare production and emulator
Android APKs while retaining the free Firebase Spark plan.

**AI Contribution:** Provided Android flavor configuration,
Firebase initialization changes, Gradle troubleshooting,
ADB commands and APK release instructions.

**Material Used:**

- android/app/build.gradle.kts
- AndroidManifest.xml
- Android flavor-specific Firebase configuration
- lib/main.dart

**Accepted/Modified:** Separate Android flavors were
introduced for production and emulator environments.

The initial Firebase initialization approach produced
a duplicate default application error on Android.
The implementation was changed to use flavor-specific
native Firebase initialization.

Gradle resource configuration and emulator host
mapping were also corrected during troubleshooting.

**Student Deployment Decision:** Continue using the
free Firebase Spark plan instead of upgrading to Blaze.

**Verification:**

- Production release APK built successfully.
- Demo release APK built successfully.
- Both APKs installed on a physical Android device.
- Both application dashboards were displayed.
- Both APKs were published through GitHub Releases.

**Git Commit:** a4dc7a2

**Learning Topics:** Android product flavors, native
Firebase initialization, USB port forwarding,
release builds and application distribution.

**Limitation:** Production Cloud Functions and Storage
are not deployed. Both APKs use development signing.
Full release-mode regression testing remains incomplete.

## 18. Final Documentation

**Date:** December 12, 2026

**AI Tool:** OpenAI ChatGPT

**Prompt/Purpose:** Prepare final project documentation,
testing summaries and technical decision records.

**AI Contribution:** Generated documentation drafts,
architecture descriptions, technical comparisons,
testing tables and limitation disclosures.

**Material Used:**

- README.md
- Testing_Report.md
- docs/Technical_Decision_Records.md
- AI_Usage_Log.md
- GitHub release description

**Verification:** Documentation files were saved,
committed and pushed to the project repository.

**Git Commits:**

- f69fee6
- 985e13d
- 57fac62

**Review Requirement:** Technical rationales, test
claims and implementation references must be checked
against the actual project before submission.

AI-generated explanations must not be presented
as independently authored student reasoning.

## 19. Responsible AI Usage and Student Review

ChatGPT provided substantial implementation assistance,
including generated source code, security rules,
automated tests, debugging commands and documentation.

The AI assistance was not limited to proofreading
or general conceptual guidance.

Verification evidence includes terminal output,
application demonstrations, Firebase Console results,
screenshots and Git commit history.

The recorded automated test result is 184 passing
tests with no reported Flutter analysis issues.

Passing automated tests do not establish that every
feature, security rule or integration is correct.

The prompt descriptions in this document are
summaries rather than verbatim conversation transcripts.

### Student Reflection

Complete the following using personal observations:

- One AI-generated suggestion I accepted and why:
- One AI-generated suggestion I changed and why:
- One incorrect AI suggestion or implementation I fixed:
- How I independently verified the correction:
- One technical concept I can now explain independently:
- One remaining limitation I would address next:

## 20. References and Evidence

- OpenAI ChatGPT: https://chatgpt.com/
- Flutter documentation: https://docs.flutter.dev/
- Firebase documentation: https://firebase.google.com/docs
- Android documentation: https://developer.android.com/
- GitHub documentation: https://docs.github.com/

Project evidence:

- [Source Repository](https://github.com/Samuel130527/focusnflow)
- [Android Releases](https://github.com/Samuel130527/focusnflow/releases)
- [Testing Report](Testing_Report.md)
- [Technical Decision Records](docs/Technical_Decision_Records.md)

## 21. Final AI Usage Summary

AI assistance supported application development,
backend implementation, debugging, automated testing
and documentation throughout the project.

The final submission distinguishes implemented
functionality, observed verification results and
remaining limitations.

Additional AI assistance used for the final
presentation and demonstration preparation will
be recorded before submission.

## 22. AI-Assisted Final Presentation and Demonstration Preparation

**Date:** December 12, 2026

**AI Tool:** OpenAI ChatGPT

**Purpose:** Final presentation design, speaker notes, demonstration preparation, and submission guidance.

### AI Assistance Used

ChatGPT was used to assist with:

- Designing a professional 19-slide PowerPoint presentation.
- Organizing project objectives, system architecture, Firebase integration, and technical challenges.
- Preparing speaking notes for the final video presentation.
- Structuring the graduate-level FOC-G1, FOC-G2, and GR-04 explanations.
- Presenting previously recorded testing results and AI planner evaluation metrics.
- Identifying appropriate application screenshots for the presentation.
- Preparing the final submission checklist and README deliverable links.

### Student Contribution and Verification

I inserted actual application screenshots into the PowerPoint, recorded the final presentation, uploaded the video to YouTube, and updated the GitHub repository with the final deliverables.

The presentation was prepared using the existing project implementation, documented testing results, and available Firebase verification evidence.

### Limitations and Responsible AI Use

AI-generated presentation content and speaker notes were used as preparation assistance. They do not constitute independent evidence of application functionality.

The project documentation distinguishes locally tested Firebase functionality from production deployment. Unverified functionality and deployment limitations remain documented rather than being presented as successful results.

### Final Deliverables

- Presentation: `docs/FocusNFlow_Final_Presentation.pptx`
- Video: https://youtu.be/sd9n3ApHecY
- Repository: https://github.com/Samuel130527/focusnflow


The final project includes AI-assisted development, documentation, and presentation preparation, with the student responsible for reviewing the implementation, verifying results, and explaining technical decisions.