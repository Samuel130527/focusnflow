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

## 8. Future Updates

This log will be updated during the remaining development stages, including group scheduling, synchronized focus timers, AI study planning, graduate optimization and final testing.