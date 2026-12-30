
## 📖 Project Overview

**HealthSync AI** is a smart health monitoring and management application designed to collect, manage, visualize, and analyze health and activity data.

The application combines Bluetooth Low Energy (BLE), IoT-enabled health devices, intelligent health analysis, and healthcare services into a unified platform.

HealthSync AI helps users understand their health trends through an intuitive, modern, and responsive interface.

---

## 🎯 Project Objectives

- Monitor health and physical activity data.
- Connect with supported BLE and IoT health devices.
- Provide intelligent health insights and recommendations.
- Visualize health statistics through interactive charts.
- Manage personal health information.
- Discover nearby hospitals and healthcare facilities.
- Support future custom IoT hardware integration.
- Deliver a smooth and responsive user experience.

---

## ✨ Key Features

### 📊 Smart Health Dashboard

- Health overview and vital statistics.
- Health score and wellness indicators.
- Activity progress tracking.
- Connected device information.
- Interactive health charts.
- Quick access to application features.

### ❤️ Health Vitals Monitoring

- Real-time heart-rate monitoring from supported BLE devices.
- Blood oxygen (SpO2) data visualization.
- Blood pressure data visualization.
- Body temperature data visualization.
- Health trends and historical chart interfaces.
- Sensor availability indicators.

> Actual sensor readings depend on connected hardware capabilities and supported BLE characteristics.

### 🔵 BLE & IoT Integration

- Bluetooth Low Energy device scanning.
- Device discovery and connection management.
- BLE service and characteristic discovery.
- Real-time heart-rate notifications.
- Connected device battery monitoring.
- Device connection status.
- Support for standard BLE health services.
- Extensible architecture for custom IoT sensors.

### ⌚ Smartwatch Integration

Tested with the Fire-Boltt 046 smartwatch.

- Heart-rate data reception.
- Battery percentage monitoring.
- Device information display.
- Continuous heart-rate notifications when enabled on the watch.

### 🏃 Activity Monitoring

- Daily step tracking interface.
- Distance and calorie statistics.
- Personalized step goals.
- Activity progress indicators.
- Daily activity overview.

### 🤖 AI Health Assistant

- Rule-based intelligent health analysis.
- Personalized health insights.
- Health and wellness recommendations.
- Health-related question interface.
- Health score evaluation.
- Health trend interpretation.

> Health insights are intended for informational purposes only and should not replace professional medical advice.

### 🏥 Nearby Healthcare Facilities

- Nearby hospital discovery.
- Healthcare location information.
- Location-based healthcare assistance.

### 👤 User Profile & Settings

- Personal profile management.
- Age, gender, height, and weight information.
- Blood group information.
- Medical conditions and allergies.
- Medication information.
- Emergency contact management.
- Personalized activity goals.
- Notification preferences.
- Persistent application settings.

### 🎨 Modern User Interface

- Material Design 3.
- Light and dark themes.
- Animated bottom navigation.
- Responsive navigation rail.
- Adaptive health metric cards.
- Interactive charts and progress indicators.
- Mobile, tablet, and large-screen layouts.
- Custom HealthSync AI launcher icon.

### ⚡ Performance Optimization

- Deferred service initialization.
- Asynchronous profile loading.
- Lazy screen initialization.
- Optimized state management.
- Cached application themes.
- Reduced unnecessary widget rebuilds.
- Improved application startup architecture.

---

## 🛠️ Technology Stack

| Category | Technologies |
|----------|-------------|
| Framework | Flutter |
| Programming Language | Dart |
| UI Design | Material Design 3 |
| State Management | Provider |
| Device Communication | Bluetooth Low Energy |
| BLE Package | flutter_blue_plus |
| Permissions | permission_handler |
| Data Visualization | fl_chart |
| Local Persistence | SharedPreferences |
| Health Analysis | Rule-based Analysis |
| Launcher Icons | flutter_launcher_icons |
| Version Control | Git & GitHub |
| Development Tools | Android Studio, VS Code |

---

## 🏗️ Application Architecture

```mermaid
flowchart TD
    A[HealthSync AI Application] --> B[Flutter UI]
    B --> C[Provider State Management]
    C --> D[Health Provider]
    C --> E[Profile Provider]
    D --> F[BLE Service]
    D --> G[Health Analysis Service]
    E --> H[Local Storage]
    F --> I[Smartwatch]
    F --> J[IoT Health Sensors]
    G --> K[Health Insights]
    D --> L[Health Charts]
```

The application follows a modular architecture that separates user interfaces, state management, device communication, health analysis, and data persistence.

---

## 📡 BLE Service Support

| Service | UUID | Status |
|---------|------|--------|
| Heart Rate Service | 0x180D | Supported |
| Heart Rate Measurement | 0x2A37 | Supported |
| Battery Service | 0x180F | Supported |
| Battery Level | 0x2A19 | Supported |
| SpO2 Sensors | Device dependent | Planned / Device dependent |
| Blood Pressure Sensors | Device dependent | Planned / Device dependent |
| Temperature Sensors | Device dependent | Planned / Device dependent |

---

## 📱 Application Screens

| Screen | Description |
|--------|-------------|
| Dashboard | Overall health summary |
| Vitals | Health metrics and charts |
| Activity | Physical activity statistics |
| AI Health | Health insights and recommendations |
| Nearby | Healthcare facility discovery |
| Device | BLE device management |
| Profile | Personal information and settings |

---

## ⚙️ Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio or Visual Studio Code
- Android SDK
- Git
- Physical Android device for BLE testing

### 1. Clone the Repository

```bash
git clone https://github.com/SRMutkule/Healthsync-AI
```

### 2. Navigate to the Project

```bash
cd healthsync_ai
```

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Check Flutter Environment

```bash
flutter doctor
```

### 5. Run the Application

```bash
flutter run
```

### 6. Run in Profile Mode

```bash
flutter run --profile
```

### 7. Build Release APK

```bash
flutter build apk --release
```

Generated APK location:

```text
build/app/outputs/flutter-apk/app-release.apk
```

---

## 🎨 Launcher Icon Configuration

HealthSync AI uses a custom launcher icon generated using `flutter_launcher_icons`.

```yaml
dev_dependencies:
  flutter_launcher_icons: ^0.14.4

flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/images/HealthSync_Icon.png"
  remove_alpha_ios: true
```

Generate launcher icons:

```bash
dart run flutter_launcher_icons
```

---

## 🔐 Security & Privacy

HealthSync AI is designed with privacy-focused development practices.

- Local management of personal information.
- Permission-based Bluetooth access.
- Permission-based location access.
- Minimal unnecessary data collection.
- User-controlled profile and application settings.

Enhanced encryption, secure authentication, and cloud security are planned for future development.

---

## ⚠️ Medical Disclaimer

HealthSync AI is an educational and health-monitoring application.

It is not a certified medical device and should not be used for medical diagnosis, treatment, or emergency medical decisions.

Sensor readings and health insights may vary depending on hardware capabilities and data accuracy.

Always consult a qualified healthcare professional for medical concerns.

---

## 🤝 Contributions

Contributions, suggestions, and feedback are welcome.

1. Fork the repository.
2. Create a feature branch.
3. Commit your changes.
4. Push your branch.
5. Open a pull request.

---

## 👨‍💻 Developer

**Shubham Mutkule**

Computer Engineering Student

Flutter Developer | Java Developer | Spring Boot Developer

[![GitHub](https://img.shields.io/badge/GitHub-181717?style=for-the-badge&logo=github&logoColor=white)](https://github.com/srmutkule)

---

## ⭐ Support

If you find HealthSync AI useful, consider giving this repository a star.