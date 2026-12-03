#### **# Expo Visitor – BLE-Based Exhibition Navigation**



Expo Visitor is a Flutter-based Android application for indoor exhibition navigation using Bluetooth Low Energy (BLE) beacons. The application detects nearby exhibition booths, displays exhibitor information and provides interactive 2D and 3D floor maps with booth-to-booth navigation.



The application integrates with Expo Admin through Cloud Firestore for real-time synchronization of booth information, beacon configurations, visitor registration and proximity settings.



**## Features**



\- One-time visitor registration

\- Profile management with camera and gallery support

\- Real-time BLE beacon scanning

\- RSSI-based booth detection

\- Moving average signal filtering

\- Automatic booth welcome notifications

\- Interactive 2D and 3D floor maps

\- Booth search and route visualization

\- Destination arrival detection

\- Custom booth arrangement using Shift and Swap

\- Real-time Firestore synchronization

\- Local storage for visitor preferences and floor layout

\- Exhibitor information and contact integration



**## Application Modules**



**### Visitor Registration**



Registers visitors using their name, contact number and optional profile photo. Registration details are stored in Cloud Firestore, while local storage maintains the registration state across application sessions.



**### BLE Beacon Tracking**



Scans nearby BLE devices and identifies registered exhibition beacons using their MAC addresses.



The beacon tracking engine handles:



\- Continuous BLE scanning

\- MAC address-based filtering

\- RSSI monitoring

\- Moving average signal filtering

\- Inactive beacon removal

\- Nearest-booth identification



**### Proximity Detection**



Implements RSSI-based proximity detection with configurable entry and exit thresholds to reduce frequent switching between neighbouring booths.



| Parameter | Default Configuration |

|---|---|

| Enter RSSI | -68 dBm |

| Exit RSSI | -76 dBm |

| Switching Threshold | 4 dB |

| RSSI Moving Average | Last 4 readings |

| Beacon Timeout | 4 seconds |

| Detection Interval | 1 second |



Proximity thresholds are retrieved from Cloud Firestore and can be updated through Expo Admin without restarting the visitor application.



**### Automatic Booth Detection**



Identifies the current booth based on beacon signal strength. When a visitor enters a booth's proximity range, the application displays a welcome dialog containing the exhibitor's information.



The current booth is synchronized across the home screen, floor map and welcome dialog.



**### Interactive Floor Map**



Provides 2D and 3D representations of the exhibition hall.



\- Entrance and exit

\- Left and right exhibition wings

\- Central aisle

\- Current booth highlighting

\- Destination highlighting

\- Interactive booth selection

\- Rotatable 3D floor map



**### Indoor Navigation**



Allows visitors to search for booths using company names or booth numbers.



The application generates a route from the currently detected booth to the selected destination through the central aisle. Arrival is detected automatically using BLE proximity information.



**### Floor Layout Customization**



Supports interactive booth rearrangement through two operations:



\- \*\*Shift:\*\* Move a booth to another position while adjusting the remaining booths.

\- \*\*Swap:\*\* Exchange the positions of two booths.



Customized layouts are stored locally and restored when the application is reopened.



**### Exhibitor Details**



Displays company-specific information retrieved from Cloud Firestore.



\- Company name and description

\- Booth number, hall and wing

\- Products and services

\- Company website

\- Email and phone contact



**## System Architecture**



&#x20;   Expo Admin

&#x20;        |

&#x20;        v

&#x20;   Cloud Firestore

&#x20;        |

&#x20;        v

&#x20;   Expo Visitor

&#x20;        |

&#x20;        ├── Visitor Registration

&#x20;        ├── Booth Configuration

&#x20;        ├── Proximity Settings

&#x20;        └── Exhibitor Information



&#x20;   BLE Beacons

&#x20;        |

&#x20;        v

&#x20;   BLE Scanner

&#x20;        |

&#x20;        v

&#x20;   MAC Address Filtering

&#x20;        |

&#x20;        v

&#x20;   RSSI Signal Processing

&#x20;        |

&#x20;        v

&#x20;   Current Booth Detection

&#x20;        |

&#x20;        ├── Welcome Dialog

&#x20;        ├── Home Screen

&#x20;        ├── Floor Map

&#x20;        └── Route Navigation



**## Database Structure**



Cloud Firestore is shared between Expo Visitor and Expo Admin.



&#x20;   Firestore/

&#x20;   ├── booths/

&#x20;   │   └── {beaconMAC}/

&#x20;   │       ├── Company information

&#x20;   │       ├── Booth number

&#x20;   │       ├── Hall and wing

&#x20;   │       ├── Description

&#x20;   │       ├── Colour and icon

&#x20;   │       ├── Products

&#x20;   │       └── Contact information

&#x20;   │

&#x20;   ├── settings/

&#x20;   │   └── proximity/

&#x20;   │       ├── Enter RSSI

&#x20;   │       └── Exit RSSI

&#x20;   │

&#x20;   └── visitors/

&#x20;       └── Visitor document

&#x20;           ├── Name

&#x20;           ├── Phone number

&#x20;           └── Registration time



**## Local Storage**



Shared Preferences is used to maintain application data across sessions.



\- Visitor registration status

\- Visitor name

\- Profile photo path

\- Customized booth layout



**## Tech Stack**



| Technology | Purpose |

|---|---|

| Flutter | Mobile application development |

| Dart | Programming language |

| Material 3 | User interface |

| Firebase | Backend integration |

| Cloud Firestore | Real-time database |

| flutter\_blue\_plus | BLE communication |

| permission\_handler | Runtime permission management |

| shared\_preferences | Local storage |

| image\_picker | Profile photo selection |

| path\_provider | Local file management |

| url\_launcher | Website and contact integration |

| Android | Target platform |



**## Project Structure**



&#x20;   lib/

&#x20;   ├── main.dart

&#x20;   ├── engine.dart

&#x20;   ├── screens.dart

&#x20;   ├── profile.dart

&#x20;   ├── booth\_model.dart

&#x20;   ├── theme.dart

&#x20;   └── firebase\_options.dart



&#x20;   android/

&#x20;   pubspec.yaml

&#x20;   README.md



**### Core Implementation**



| File | Description |

|---|---|

| main.dart | Firebase initialization, application navigation and welcome dialog handling |

| engine.dart | BLE scanning, RSSI processing, Firestore synchronization and booth detection |

| screens.dart | Registration, home, booth details, floor maps and navigation |

| profile.dart | Profile photo selection and local image storage |

| booth\_model.dart | Booth data model |

| theme.dart | Application theme and UI styling |

| firebase\_options.dart | Firebase configuration |



**## Getting Started**



**### Prerequisites**



\- Flutter SDK

\- Android SDK

\- Firebase project

\- FlutterFire CLI

\- Android device with BLE support

\- BLE beacons

\- Expo Admin application



**### Firebase Configuration**



Use the same Firebase project configured for Expo Admin.



Configure Firebase:



&#x20;   flutterfire configure



Install project dependencies:



&#x20;   flutter pub get



Connect an Android device and run:



&#x20;   flutter run



Grant the required Bluetooth and location permissions when prompted.



**### Build**



Generate a release APK:



&#x20;   flutter build apk --release



**## Related Repository**



**\*\*Expo Admin\*\***



Companion application for managing exhibition booths, BLE beacon configurations, proximity thresholds and registered visitors.



https://github.com/tanishkaa001/expo-admin



**## Applications**



\- Smart exhibitions and trade shows

\- Conference and event navigation

\- Shopping mall navigation

\- Museum and gallery guides

\- Indoor proximity-based information systems

\- BLE-based visitor engagement



**## Limitations**



Visitor location is determined using BLE signal strength and booth proximity. Navigation is based on the currently detected booth rather than continuous indoor coordinates. Signal accuracy depends on beacon placement, interference and surrounding environmental conditions.

