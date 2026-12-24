<div align="center">
  <img src="docs/screenshots/app_icon.png" alt="AmiSync Logo" width="96" />

  <h1>AmiSync</h1>
  <p><strong>A fast, offline-first Liquid Glass client for Amity University's Amizone portal.</strong></p>

  <p align="center">
  <a href="https://github.com/nuweshhh/amisync/releases/latest">
    <img src="https://img.shields.io/badge/Download_APK-v1.1.0-7DB7FF?style=for-the-badge&logo=android&logoColor=white" alt="Download APK" />
  </a>
  <a href="https://github.com/nuweshhh/amisync/releases/download/v1.1.0/AmiSync-ios-unsigned-v1.1.0.ipa">
    <img src="https://img.shields.io/badge/Download_IPA-v1.1.0-000000?style=for-the-badge&logo=apple&logoColor=white" alt="Download IPA" />
  </a>
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter 3.x" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS-3DDC84?style=for-the-badge" alt="Platform Android | iOS" />
</p>
</div>

---

## Screenshots

<p align="center">
  <img src="docs/screenshots/routine_light.png" width="23%" alt="Routine Light" />
  <img src="docs/screenshots/routine_calendar.png" width="23%" alt="Routine Calendar" />
  <img src="docs/screenshots/courses_attendance.png" width="23%" alt="Attendance" />
  <img src="docs/screenshots/courses_courses.png" width="23%" alt="Courses" />
</p>

<p align="center">
  <img src="docs/screenshots/tasks.png" width="23%" alt="Tasks" />
  <img src="docs/screenshots/tasks_menu.png" width="23%" alt="Tasks Menu" />
  <img src="docs/screenshots/settings_1.png" width="23%" alt="Settings" />
  <img src="docs/screenshots/widget.png" width="23%" alt="Home Screen Widgets" />
</p>

---

## Key Features

- **Liquid Glass UI** — Adaptive Dark & Light modes with 5 background presets (Midnight, Pure B/W, Violet, Emerald, Rose).
- **Smart Daily Routine** — Fixed college periods, Lunch Break & Free Slot indicators, mini-month calendar jump, and editable custom slot timings.
- **Attendance & Target Calculator** — Glowing attendance rings with a configurable target threshold (`75%`, `80%`, `85%`) showing how many classes you need to attend.
- **Offline Tasks & Reminders** — Track assignments, labs, and class tests offline with scheduled local push notifications.
- **Exam Results** — Auto-discovers all semesters and caches SGPA/CGPA history and subject grades offline.
- **3 Native Home Screen Widgets** — Daily Routine, Upcoming Deadlines, and a timeslot-aligned Weekly Table (Follow App, Dark, and Transparent themes).

---

## Privacy & Security

- **Official Portal Login Only:** Sign-in opens `https://s.amizone.net` directly inside an embedded WebView.
- **Zero Password Storage:** Your enrollment ID and password are never read, logged, or stored.
- **100% On-Device:** Only your temporary session cookie and offline cache stay locally on your phone. No third-party servers.

---

### iOS Installation (Sideload)

AmiSync for iOS is distributed as an unsigned `.ipa` file (`AmiSync-ios-unsigned.ipa`) via [GitHub Releases](https://github.com/nuweshhh/amisync/releases/latest).

> [!NOTE]
> Home Screen Widgets and the in-app updater are currently **Android-only**. Core features (Routine, Courses, Attendance, Tasks, and Exam Results) work on iOS.

#### Option 1: Sideloadly (Easiest — Windows / Mac)
1. Download **`AmiSync-ios-unsigned-v1.1.0.ipa`** from the latest release.
2. Install [Sideloadly](https://sideloadly.io/) on your PC or Mac and connect your iPhone via USB.
3. Drag `AmiSync-ios-unsigned-v1.1.0.ipa` into Sideloadly, enter your Apple ID, and click **Start**.

#### Option 2: AltStore / SideStore (Wireless)
1. Download **`AmiSync-ios-unsigned-v1.1.0.ipa`** on your iPhone.
2. Open **AltStore** or **SideStore** → **My Apps** → tap **`+`** → select the `.ipa` file.

<details>
<summary><b>First-Time iOS Setup (Required After Installing)</b></summary>

1. **Trust the App:** Go to **Settings → General → VPN & Device Management**, tap your Apple ID, and select **Trust**.
2. **Enable Developer Mode (iOS 16+):** Go to **Settings → Privacy & Security → Developer Mode**, toggle it **On**, and restart your iPhone.
3. **7-Day Refresh:** Apps sideloaded with a free Apple ID expire every 7 days. Re-sign via Sideloadly (or let AltStore/SideStore auto-refresh) to keep using AmiSync—your offline data and tasks stay intact.

</details>

---

## Build From Source

```bash
git clone https://github.com/nuweshhh/amisync.git
cd amisync
flutter pub get
flutter run
```

---

## Disclaimer

AmiSync is an independent, unofficial student-built client and is **not affiliated with or endorsed by Amity University**.

---

## 👨‍💻 Author

[**Anshuman**](https://github.com/nuweshhh)  
CSE Student • Open Source Enthusiast  

Built with ❤️ and Flutter.