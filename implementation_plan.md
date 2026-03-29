# Implementation Plan: Greedy-Bites Mobile Application

## 1. Executive Summary
Greedy-Bites is a comprehensive, multi-role Flutter application designed to bridge the gap between customers, restaurants, and food bloggers. The application facilitates table reservations, menu exploration, content creation (reels/posts), and administrative oversight.

---q

## 2. Core Technology Stack

### Frontend (Mobile App)
*   **Framework**: [Flutter](https://flutter.dev/) (SDK ^3.7.0)
*   **Language**: [Dart](https://dart.dev/)
*   **State Management**: [Riverpod 2.0+](https://riverpod.dev/) (using Notifier and AsyncNotifier for robust reactive state)
*   **Navigation**: [GoRouter](https://pub.dev/packages/go_router) (declarative routing with deep-link support)
*   **UI Library**: Custom Design System based on [Google Fonts (Outfit)](https://fonts.google.com/specimen/Outfit) and Vanilla Material 3.

### Backend & Infrastructure
*   **Backend-as-a-Service (BaaS)**: [Supabase](https://supabase.com/)
    *   **Authentication**: Secure OAuth and Email/Password flows.
    *   **Database**: PostgreSQL with Row Level Security (RLS) for data integrity.
    *   **Storage**: Supabase Buckets for asset management.
*   **Media Management**: [Cloudinary](https://cloudinary.com/) (specialized for high-performance image and video optimization/delivery).

### External Integrations
*   **Payments**: [Razorpay](https://razorpay.com/) (Native SDK integration for secure UPI and card transactions).
*   **Maps & Geolocation**: [Flutter Map](https://pub.dev/packages/flutter_map) with [OpenStreetMap](https://www.openstreetmap.org/) (for cost-effective location services) and [Geolocator](https://pub.dev/packages/geolocator).
*   **Device Security**: [Screen Protector](https://pub.dev/packages/screen_protector) (implemented for admin-controlled screenshot/record blocking).

---

## 3. Specialized Features & Implementation

### A. Multi-Role Management
The app utilizes a centralized `AuthNotifier` to handle four distinct user roles:
1.  **Admin**: Global oversight, ability to switch roles, and exclusive permission to take screenshots.
2.  **Customer**: Search, booking, and payment flows.
3.  **Restaurant Owner**: Menu management, business hours control, and booking verification.
4.  **Blogger**: Content creation engine for reels and reviews.

### B. Security Architecture
*   **Screenshot Control**: A global listener monitors the `AppAuthState`. Screenshot protection is automatically enabled for all users during sensitive views (Login, Profile, Payments) but is programmatically disabled for the **Admin (`ryaswanth038@gmail.com`)** to allow for documentation and support audits.
*   **Session Management**: Implementation of an inactivity timer (`SessionService`) that logs users out after 2 minutes of background activity to ensure device security.

### C. Technical Tools Used
*   **Development**: VS Code / Android Studio
*   **Build System**: Gradle (Android) / CocoaPods (iOS)
*   **Version Control**: Git
*   **Environment Config**: Native `.env` mapping via Dart `Env` classes.

---

## 4. Future Roadmap
*   Integration of real-time push notifications.
*   Enhanced analytics for restaurant performance.
*   AI-driven food recommendations for customers.
