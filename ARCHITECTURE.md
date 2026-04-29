# Hemlo - Auto-Reply Call Handler Architecture

## 📋 Table of Contents
1. [Project Overview](#project-overview)
2. [Technology Stack](#technology-stack)
3. [Complete Application Flow](#complete-application-flow)
4. [Call Detection Deep Dive](#call-detection-deep-dive)
5. [SMS Sending Deep Dive](#sms-sending-deep-dive)
6. [State Management](#state-management)
7. [Permission Handling](#permission-handling)
8. [Data Persistence](#data-persistence)
9. [Component Interactions](#component-interactions)

---

## 🎯 Project Overview

**Hemlo** is a Flutter application that automatically sends SMS replies to missed calls based on a user's current status.

### Core Features:
- **Status Management**: Users set a status (Driving, Meeting, Sleeping) with custom auto-reply message
- **Automatic Call Detection**: Monitors incoming and outgoing calls in real-time
- **Auto-Reply SMS**: When a call ends, automatically sends SMS to the caller if auto-reply is enabled
- **Countdown Timer**: Each status has an expiration time (30 min - 8 hours)
- **Persistent State**: Saves status and preferences locally, survives app restart
- **Permission Gating**: Ensures required permissions (Phone, SMS) before app starts

---

## 📦 Technology Stack

### Packages & Their Roles:

| Package | Version | Purpose |
|---------|---------|---------|
| `flutter_riverpod` | ^2.6.1 | **State Management** - Manages status, auto-reply settings, controller instances |
| `go_router` | ^16.2.0 | **Navigation** - Type-safe routing between Home, Status Setup, Settings screens |
| `phone_state` | ^3.0.1 | **Call Detection** - Listens to incoming/outgoing/missed calls via native Android/iOS APIs |
| `another_telephony` | ^0.4.1 | **SMS Sending** - Sends SMS via native Android SMS APIs; checks device SMS capability |
| `permission_handler` | ^12.0.1 | **Permissions** - Requests Phone and SMS permissions at runtime |
| `shared_preferences` | ^2.5.5 | **Persistence** - Saves status, auto-reply toggle, expiration time to local storage |

---

## 🔄 Complete Application Flow

### Step-by-Step Startup & Runtime

```
┌─────────────────────────────────────────────────────────┐
│                    APP STARTUP                          │
└─────────────────────────────────────────────────────────┘

main.dart
  └─ WidgetsFlutterBinding.ensureInitialized()
     (Required for native plugin communication)
  
  └─ runApp(ProviderScope(child: HemloApp()))
     (Wraps entire app with Riverpod provider scope)

        ↓

HemloApp (Root Widget)
  └─ Initializes AppRouter (GoRouter)
  └─ Initializes callAutoReplyServiceProvider
     (Starts listening to phone events)
  └─ Wraps entire app with StartupPermissionGate

        ↓

StartupPermissionGate
  └─ Runs _ensurePermissions() on initState
  └─ If Android:
     ├─ Checks if PHONE permission granted
     ├─ Checks if SMS permission granted
     ├─ If any missing:
     │  ├─ Shows permission request bottom sheet
     │  └─ Requests missing permissions
     └─ If all granted or Web/iOS:
        └─ Marks status as GRANTED

        ↓

StatusController (Initialization)
  └─ Calls _restoreState()
  │  ├─ Reads SharedPreferences
  │  ├─ Loads saved status from JSON
  │  ├─ Loads saved expiration time
  │  ├─ If status expired: clears it
  │  └─ If status still valid: restarts timer
  │
  └─ Initializes initial state:
     ├─ autoReplyEnabled: bool
     ├─ activeStatus: StatusModel? (null if no active)
     ├─ remainingTime: Duration
     └─ hasActiveStatus: bool (computed property)

        ↓

CallAutoReplyService (Initialization)
  └─ Calls start()
  └─ Creates subscription: PhoneState.stream.listen()
  └─ Now listening for call events (background service)

        ↓

HomeScreen (First Screen)
  └─ Displays current status
  └─ Watches statusControllerProvider
  └─ Displays remaining time (updated every second)
  └─ Toggle auto-reply switch
  └─ Button: "Set Status" → Routes to StatusSetupScreen

┌─────────────────────────────────────────────────────────┐
│              RUNNING (Waiting for user action)          │
└─────────────────────────────────────────────────────────┘
```

---

## 📞 Call Detection Deep Dive

### Architecture Overview

The call detection system uses a **publisher-subscriber pattern** powered by the `phone_state` package.

```
┌──────────────────────────────────────────────────────────────┐
│                   NATIVE LAYER (Android/iOS)                 │
│                                                              │
│  PhoneStateReceiver / CallKit (System Services)             │
│  └─ Monitors: TelephonyManager.CALL_STATE_IDLE              │
│     ├─ CALL_STATE_RINGING (Incoming call)                   │
│     ├─ CALL_STATE_OFFHOOK (Active call - in progress)       │
│     └─ CALL_STATE_IDLE (Call ended)                         │
│                                                              │
│  + Captures caller phone number (via TelephonyManager)       │
│  + Maintains call session info                              │
└──────────────────────────────────────────────────────────────┘
           ↓
┌──────────────────────────────────────────────────────────────┐
│         phone_state Package (Flutter Bridge)                 │
│                                                              │
│  Converts native events → Dart Stream<PhoneState>           │
│  PhoneState object contains:                                │
│  ├─ status: PhoneStateStatus enum                           │
│  │  ├─ CALL_INCOMING                                        │
│  │  ├─ CALL_STARTED (Active call)                           │
│  │  ├─ CALL_OUTGOING                                        │
│  │  ├─ CALL_ENDED                                           │
│  │  └─ NOTHING                                              │
│  └─ number: String? (caller/recipient phone number)         │
└──────────────────────────────────────────────────────────────┘
           ↓
┌──────────────────────────────────────────────────────────────┐
│        CallAutoReplyService._onPhoneStateChanged()           │
│                                                              │
│  Receives PhoneState object from stream                      │
│  └─ Processes call lifecycle                                │
└──────────────────────────────────────────────────────────────┘
```

### Detailed Call Lifecycle

#### **Phase 1: Call Incoming**

```dart
// Native event: Phone rings
// Stream emits: PhoneState(status: CALL_INCOMING, number: "+1234567890")

_onPhoneStateChanged(PhoneState phoneState) async {
  // Extract phone number if present
  final number = phoneState.number?.trim();
  if (number != null && number.isNotEmpty) {
    _lastPhoneNumber = number;  // Store for later
  }

  switch (phoneState.status) {
    case PhoneStateStatus.CALL_INCOMING:
      _callInProgress = true;
      _autoReplySentForCurrentCall = false;
      // ✓ Now waiting for user to answer or reject
      return;
}
```

**State at this point:**
```
_callInProgress = true
_lastPhoneNumber = "+1234567890"
_autoReplySentForCurrentCall = false
```

---

#### **Phase 2: Call Started (Active)**

```dart
// User answers call
// Native event: Phone call is now active
// Stream emits: PhoneState(status: CALL_STARTED, number: "+1234567890")

case PhoneStateStatus.CALL_STARTED:
  _callInProgress = true;
  _autoReplySentForCurrentCall = false;
  // ✓ Phone number already captured in CALL_INCOMING
  // ✓ Now waiting for call to end
  return;
```

**What happens:**
- User is now on a call with the person
- System already has their phone number
- We wait for the call to end

---

#### **Phase 3: Call Ended - THE CRITICAL MOMENT**

```dart
case PhoneStateStatus.CALL_ENDED:
  // ⚠️ This is where auto-reply logic triggers
  
  if (!_callInProgress || _autoReplySentForCurrentCall) {
    _resetCallSession();
    return;
  }
  
  // Call was in progress and we haven't sent auto-reply yet
  await _sendAutoReplyIfEligible();
  _autoReplySentForCurrentCall = true;
  _resetCallSession();
  return;
```

**Logic breakdown:**

1. **Check 1**: `!_callInProgress` - Was a call actually in progress?
   - If false (no call was in progress), skip auto-reply
   - Example: Random CALL_ENDED event without prior CALL_INCOMING
   
2. **Check 2**: `_autoReplySentForCurrentCall` - Already sent reply for this call?
   - If true, skip (don't send duplicate)
   - Example: Multiple CALL_ENDED events for same call

3. **If both checks pass**: Call `_sendAutoReplyIfEligible()`

---

### _sendAutoReplyIfEligible() - The Core Logic

```dart
Future<void> _sendAutoReplyIfEligible() async {
  // Read current status state from Riverpod
  final statusState = _ref.read(statusControllerProvider);
  final phoneNumber = _lastPhoneNumber;

  // ✓ Eligibility Check 1: Auto-reply enabled?
  if (!statusState.autoReplyEnabled) {
    debugPrint('Auto-reply disabled - skipping');
    return;
  }

  // ✓ Eligibility Check 2: Is there an active status?
  if (!statusState.hasActiveStatus) {
    debugPrint('No active status - skipping');
    return;
  }

  // ✓ Eligibility Check 3: Do we have caller's number?
  if (phoneNumber == null || phoneNumber.isEmpty) {
    debugPrint('Caller number unavailable - skipping');
    return;
  }

  // ✓ Eligibility Check 4: Is there a message to send?
  final message = statusState.activeStatus?.message.trim();
  if (message == null || message.isEmpty) {
    debugPrint('Message empty - skipping');
    return;
  }

  // ✓ All checks passed! Send SMS
  final result = await _smsService.sendSMS(phoneNumber, message);
  
  if (!result.isSuccess) {
    debugPrint('Failed to send SMS: ${result.errorMessage}');
  } else {
    debugPrint('✓ Auto-reply sent to $phoneNumber');
  }
}
```

**Decision Tree:**

```
Call Ends?
  ├─ No active status?
  │  └─ STOP (Don't send)
  │
  ├─ Auto-reply disabled?
  │  └─ STOP (Don't send)
  │
  ├─ No phone number captured?
  │  └─ STOP (Don't send)
  │
  ├─ Message empty?
  │  └─ STOP (Don't send)
  │
  └─ All checks pass?
     └─ ✓ SEND SMS
```

---

### Example Scenario: Step by Step

**Scenario**: User is driving (status active: "In a meeting, will reply later"), auto-reply enabled. Friend calls.

```
09:00:00 - Friend calls your number
  → Stream event: PhoneState(CALL_INCOMING, number: "+919876543210")
  → _callInProgress = true
  → _lastPhoneNumber = "+919876543210"
  → _autoReplySentForCurrentCall = false
  → [Phone ringing... user doesn't notice]

09:00:15 - Call goes to voicemail / ends
  → Stream event: PhoneState(CALL_ENDED, number: "+919876543210")
  → Check: _callInProgress? ✓ YES
  → Check: _autoReplySentForCurrentCall? ✓ NO
  → Call _sendAutoReplyIfEligible()

  Inside _sendAutoReplyIfEligible():
    ✓ statusState.autoReplyEnabled? YES (toggle is on)
    ✓ statusState.hasActiveStatus? YES (Driving status active)
    ✓ phoneNumber? YES ("+919876543210")
    ✓ message? YES ("In a meeting, will reply later")
    → Call _smsService.sendSMS("+919876543210", "In a meeting, will reply later")

09:00:16 - SMS Sent
  → Friend receives: "In a meeting, will reply later"
  → _autoReplySentForCurrentCall = true (Mark as sent)
  → _resetCallSession() (Reset for next call)

09:00:17 - Ready for next call
  → System ready for next call event
```

---

## 📤 SMS Sending Deep Dive

### Architecture Overview

```
┌──────────────────────────────────┐
│    CallAutoReplyService          │
│  (Decides to send auto-reply)    │
└──────────────────────────────────┘
           ↓
_smsService.sendSMS(phoneNumber, message)
           ↓
┌──────────────────────────────────────────────────────────────┐
│         SmsService Interface (Abstraction Layer)             │
│                                                              │
│  abstract class SmsService {                                │
│    Future<SmsSendResult> sendSMS(String phoneNumber,        │
│                                    String message);          │
│  }                                                           │
└──────────────────────────────────────────────────────────────┘
           ↓
┌──────────────────────────────────────────────────────────────┐
│    AnotherTelephonySmsService (Implementation)              │
│                                                              │
│  Uses: another_telephony package                            │
│  Wraps: Native Android Telephony Manager                    │
└──────────────────────────────────────────────────────────────┘
           ↓
┌──────────────────────────────────────────────────────────────┐
│         another_telephony Package                           │
│    (Flutter Bridge to Native Code)                          │
│                                                              │
│  Telephony.instance.sendSms(...)                            │
│  └─ Calls native Android method                             │
└──────────────────────────────────────────────────────────────┘
           ↓
┌──────────────────────────────────────────────────────────────┐
│         Android Native Layer                                │
│     (SmsManager / TelephonyManager)                          │
│                                                              │
│  SmsManager.sendTextMessage(                                │
│    phoneNumber,    // Recipient                             │
│    message,        // SMS content                           │
│    sentIntent,     // Callback when sent                    │
│    deliveryIntent  // Callback when delivered                │
│  )                                                          │
│                                                              │
│  OS sends SMS via cellular network                          │
└──────────────────────────────────────────────────────────────┘
```

### Detailed SMS Sending Process

#### **Step 1: Input Validation**

```dart
@override
Future<SmsSendResult> sendSMS(String phoneNumber, String message) async {
  // Trim whitespace
  final trimmedPhoneNumber = phoneNumber.trim();
  final trimmedMessage = message.trim();

  // ✓ Validation 1: Phone number not empty
  if (trimmedPhoneNumber.isEmpty) {
    return const SmsSendResult.failure('Phone number is required.');
  }

  // ✓ Validation 2: Message not empty
  if (trimmedMessage.isEmpty) {
    return const SmsSendResult.failure('Message is required.');
  }
```

**Why validate?**
- Sending to empty number causes native exception
- Empty message is useless
- Trimming prevents accidental spaces causing failures

---

#### **Step 2: Platform Check**

```dart
  // ✓ Validation 3: Only Android supported
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return const SmsSendResult.failure(
      'SMS sending is only supported on Android devices.',
    );
  }
```

**Why?**
- `another_telephony` package only works on Android
- iOS uses different APIs (MessageUI)
- Web doesn't support SMS

---

#### **Step 3: Permission Check**

```dart
  // ✓ Validation 4: Request SEND_SMS permission
  final hasPermission = await _permissionService.request(AppPermission.sms);
  
  if (!hasPermission) {
    return const SmsSendResult.failure('SEND_SMS permission was denied.');
  }
```

**Why?**
- Android requires explicit permission to send SMS
- User might revoke permission after app startup
- Double-check before attempting SMS

---

#### **Step 4: Device Capability Check**

```dart
  // ✓ Validation 5: Is device SMS-capable?
  final isSmsCapable = await _telephony.isSmsCapable;
  
  if (isSmsCapable != true) {
    return const SmsSendResult.failure(
      'This device cannot send SMS messages.',
    );
  }
```

**Why?**
- Some Android devices (tablets, some WiFi devices) can't send SMS
- Better error message to user than cryptic native error

---

#### **Step 5: Send SMS**

```dart
  // ✓ All validations passed! Send SMS
  try {
    await _telephony.sendSms(
      to: trimmedPhoneNumber,        // Recipient phone number
      message: trimmedMessage,       // SMS text (max 160 chars per SMS)
      isMultipart: trimmedMessage.length > 160,
      // ^ If message > 160 chars, split into multiple SMS
      //   (e.g., 320 char message = 2 SMS sent)
    );
    
    // ✓ Success!
    return const SmsSendResult.success();
    
  } catch (error) {
    // ✗ Native error (e.g., SMS provider error)
    return const SmsSendResult.failure('Failed to send SMS.');
  }
}
```

**What happens in native code:**
1. Telephony framework receives sendSms request
2. Validates phone number format
3. Splits message if > 160 characters
4. Sends via SMS gateway
5. Returns success/failure

---

### SmsSendResult - The Response Wrapper

```dart
class SmsSendResult {
  const SmsSendResult._({
    required this.isSuccess,
    this.errorMessage,
  });

  // Factory constructor for success
  const SmsSendResult.success() 
    : this._(isSuccess: true);

  // Factory constructor for failure with message
  const SmsSendResult.failure(String message)
    : this._(isSuccess: false, errorMessage: message);

  final bool isSuccess;
  final String? errorMessage;
}
```

**Why wrap the result?**
- Caller can easily check `result.isSuccess`
- Error messages available for logging
- Type-safe (no try-catch needed in service)

---

### Complete SMS Flow Example

```
Scenario: Auto-reply sending SMS

STEP 1: CallAutoReplyService detects call ended
  ↓
STEP 2: Calls _smsService.sendSMS("+919876543210", "Driving. Will reply later")
  ↓
STEP 3: AnotherTelephonySmsService.sendSMS() receives request
  ├─ Trims inputs
  ├─ Validates not empty
  ├─ Checks platform is Android
  ├─ Requests SMS permission
  ├─ Checks device SMS capable
  │
STEP 4: All validations pass
  ├─ Message length = 27 chars
  ├─ Single SMS (not multipart)
  │
STEP 5: Calls _telephony.sendSms(
          to: "+919876543210",
          message: "Driving. Will reply later",
          isMultipart: false
        )
  ↓
STEP 6: another_telephony package converts to native call
  ↓
STEP 7: Android native SmsManager.sendTextMessage()
  ├─ Validates phone number format
  ├─ Encodes message to SMS format
  ├─ Submits to SMS gateway
  │
STEP 8: SMS sent through cellular network
  ↓
STEP 9: Returns SmsSendResult.success()
  ↓
STEP 10: CallAutoReplyService logs result
  └─ "✓ Auto-reply sent to +919876543210"
```

---

## 🔄 State Management

### Riverpod Architecture

```
┌────────────────────────────────────────────────────────────┐
│              Riverpod Provider Tree                        │
└────────────────────────────────────────────────────────────┘

permissionServiceProvider
  └─ Singleton PermissionService instance
     └─ Used by: StatusController, CallAutoReplyService

smsServiceProvider
  └─ Singleton AnotherTelephonySmsService instance
     ├─ Depends on: permissionServiceProvider
     └─ Used by: CallAutoReplyService

statusControllerProvider (StateNotifierProvider)
  ├─ Type: StateNotifier<StatusState>
  ├─ State shape:
  │  ├─ activeStatus: StatusModel?
  │  ├─ remainingTime: Duration
  │  ├─ autoReplyEnabled: bool
  │  └─ hasActiveStatus: bool (computed)
  │
  ├─ Methods:
  │  ├─ activateStatus(StatusModel)
  │  ├─ deactivateStatus()
  │  ├─ updateMessage(String)
  │  └─ setAutoReplyEnabled(bool)
  │
  ├─ Persistence: Reads/writes to SharedPreferences
  └─ Used by: HomeScreen, StatusSetupScreen, CallAutoReplyService

statusSetupControllerProvider (StateNotifierProvider.autoDispose)
  ├─ Type: StateNotifier<StatusSetupState>
  ├─ State shape:
  │  ├─ selectedPreset: StatusPreset
  │  ├─ customMessage: String
  │  └─ selectedDuration: Duration
  │
  ├─ Methods:
  │  ├─ selectPreset(StatusPreset)
  │  ├─ updateCustomMessage(String)
  │  ├─ selectDuration(Duration)
  │  └─ saveAndActivateStatus()
  │
  └─ Used by: StatusSetupScreen

callAutoReplyServiceProvider (Provider)
  ├─ Type: CallAutoReplyService
  ├─ Singleton created once at startup
  ├─ Dependencies:
  │  ├─ statusControllerProvider (read current status)
  │  └─ smsServiceProvider (send SMS)
  │
  └─ Lifecycle:
     ├─ Created: App startup (HemloApp initializes)
     ├─ Active: Throughout entire app session
     └─ Disposed: When app terminates

appRouterProvider (Provider)
  ├─ Type: GoRouter
  └─ Routes:
     ├─ '/' → HomeScreen
     ├─ '/status' → StatusSetupScreen
     └─ '/settings' → SettingsScreen

callHandlerControllerProvider (StateNotifierProvider.autoDispose)
  ├─ Type: StateNotifier<CallHandlerState>
  ├─ Currently unused (placeholder)
  └─ Future: Could manage call permissions
```

### State Flow Example: Setting Status

```
User on StatusSetupScreen:
  1. Selects "Driving" preset
     └─ statusSetupControllerProvider.selectPreset(drivingPreset)
        └─ Updates statusSetupControllerProvider.state.selectedPreset

  2. Edits message to "On the road, back soon"
     └─ statusSetupControllerProvider.updateCustomMessage("On the road, back soon")
        └─ Updates statusSetupControllerProvider.state.customMessage

  3. Selects "2 hours" duration
     └─ statusSetupControllerProvider.selectDuration(Duration(hours: 2))
        └─ Updates statusSetupControllerProvider.state.selectedDuration

  4. Taps "Save + Activate status" button
     └─ statusSetupControllerProvider.saveAndActivateStatus()
        ├─ Reads statusSetupControllerProvider.state (UI choices)
        ├─ Creates StatusModel(
        │    id: 'driving',
        │    title: 'Driving',
        │    message: 'On the road, back soon',
        │    duration: Duration(hours: 2),
        │    isActive: true
        │  )
        ├─ Calls statusControllerProvider.notifier.activateStatus(model)
        │  └─ statusControllerProvider.state updated
        │  └─ Starts countdown timer
        │  └─ Saves to SharedPreferences
        └─ Navigation.go(AppRoutes.home)

HomeScreen now watches statusControllerProvider:
  └─ Rebuilds automatically
  └─ Displays:
     ├─ Title: "Driving"
     ├─ Message: "On the road, back soon"
     ├─ Remaining: "01:59:45" (countdown)
     └─ Every second, remaining time updates
```

---

## 🔐 Permission Handling

### Startup Permission Gating

```
StartupPermissionGate.initState()
  └─ Calls _ensurePermissions()

_ensurePermissions():
  1. Check if on Web
     ├─ If yes: Mark as GRANTED (skip Android checks)
     └─ Continue to next check

  2. Check if on Android
     ├─ If not Android (iOS/Linux): Mark as GRANTED
     └─ Continue for Android

  3. Read current permissions from system
     ├─ hasPermission(PHONE)?
     ├─ hasPermission(SMS)?
     └─ If both granted:
        └─ Mark as GRANTED

  4. If any permission missing:
     ├─ Show permission request bottom sheet
     ├─ Request missing permissions
     ├─ Wait for user response
     └─ Update state accordingly

  5. State set to:
     ├─ GRANTED → Show app content
     ├─ DENIED → Show "App needs permissions" message
     │           Show button to retry
     └─ CHECKING → Show loading spinner
```

### Permission Service

```dart
// Centralized permission management

PermissionService.essentialPermissions:
  └─ [AppPermission.phone, AppPermission.sms]

PermissionService.hasAll(permissions)
  └─ Returns true only if ALL permissions granted

PermissionService.ensureMany(permissions)
  ├─ Checks which are already granted
  ├─ Requests the missing ones
  └─ Returns map of results

PermissionService.request(permission)
  ├─ Makes runtime request
  └─ Returns true if granted
```

---

## 💾 Data Persistence

### SharedPreferences Storage Schema

```
App Data Storage:
  └─ SharedPreferences (Key-value store)
     │
     ├─ "status.autoReplyEnabled" → bool
     │  ├─ true = Auto-reply enabled
     │  └─ false = Auto-reply disabled
     │
     ├─ "status.activeStatus" → String (JSON)
     │  ├─ Stored as: 
     │  │  {
     │  │    "id": "driving",
     │  │    "title": "Driving",
     │  │    "message": "On the road, back soon",
     │  │    "durationMs": 7200000,  // 2 hours in milliseconds
     │  │    "isActive": true
     │  │  }
     │  ├─ Null if no active status
     │  └─ Restored on app startup
     │
     └─ "status.expiresAt" → int
        ├─ Stored as: milliseconds since epoch
        ├─ Example: 1704067200000
        ├─ Used to calculate remaining time
        ├─ Null if no active status
        └─ Checked on app startup
           └─ If expired: cleared immediately
```

### Persistence Lifecycle

```
User activates status:
  └─ StatusController.activateStatus(model)
     ├─ Set state.activeStatus = model
     ├─ Start timer
     └─ Call _persistState()
        ├─ Get SharedPreferences instance
        ├─ Store activeStatus as JSON
        ├─ Store expiresAt as milliseconds
        └─ ✓ Persisted to disk

App killed by user:
  └─ StatusController.dispose() called
     └─ Timer cancelled

App restarted:
  └─ StatusController constructor
     └─ Call _restoreState()
        ├─ Get SharedPreferences instance
        ├─ Read autoReplyEnabled
        ├─ Read activeStatus JSON
        ├─ Read expiresAt milliseconds
        ├─ Check if expired:
        │  ├─ If not expired:
        │  │  ├─ Restore status
        │  │  ├─ Calculate remaining time
        │  │  ├─ Restart timer
        │  │  └─ ✓ Status continues where it left off
        │  └─ If expired:
        │     ├─ Clear from SharedPreferences
        │     └─ ✓ Status deactivated
        └─ Update state with restored values

Status expires naturally:
  └─ Timer counts down
     └─ When remaining time <= 1 second
        └─ Call deactivateStatus()
           ├─ Cancel timer
           ├─ Clear from state
           └─ Call _persistState()
              └─ Remove from SharedPreferences
```

---

## 🔗 Component Interactions

### Complete Message Flow: End-to-End

**Scenario**: User receives missed call while "In a meeting" status is active with auto-reply enabled.

```
┌──────────────────────────────────────────────────────────────────┐
│                        INITIALIZATION                            │
└──────────────────────────────────────────────────────────────────┘

1. App starts
   └─ StatusController._restoreState()
      ├─ Reads SharedPreferences
      ├─ Finds: activeStatus="In a meeting", remainingTime=1:30:45
      ├─ Starts countdown timer
      └─ ✓ Status active at startup

2. CallAutoReplyService starts
   └─ Subscribes to PhoneState.stream
      └─ ✓ Ready to detect calls

┌──────────────────────────────────────────────────────────────────┐
│                      CALL INCOMING                               │
└──────────────────────────────────────────────────────────────────┘

3. Friend calls: +919876543210
   └─ Android system detects incoming call
      └─ Native layer emits event

4. phone_state package receives native event
   └─ Converts to Dart: PhoneState(
        status: CALL_INCOMING,
        number: "+919876543210"
      )

5. PhoneState.stream emits event
   └─ CallAutoReplyService._onPhoneStateChanged() listens
      ├─ Extracts: _lastPhoneNumber = "+919876543210"
      ├─ Sets: _callInProgress = true
      ├─ Sets: _autoReplySentForCurrentCall = false
      └─ ✓ Waiting for call to end

6. User doesn't answer (phone rings 5 times)
   └─ Voicemail system picks up

┌──────────────────────────────────────────────────────────────────┐
│                      CALL ENDED (AUTO-REPLY TRIGGERED)           │
└──────────────────────────────────────────────────────────────────┘

7. Android system detects call ended
   └─ Native layer emits event
      └─ phon_state package converts to Dart:
         PhoneState(status: CALL_ENDED, number: "+919876543210")

8. CallAutoReplyService._onPhoneStateChanged() processes:
   ├─ Switch case: CALL_ENDED
   ├─ Check: _callInProgress? ✓ TRUE (was in progress)
   ├─ Check: _autoReplySentForCurrentCall? ✓ FALSE (not sent yet)
   ├─ Proceed to: _sendAutoReplyIfEligible()
   │
   └─ Inside _sendAutoReplyIfEligible():
      ├─ Read statusControllerProvider.state
      │  └─ activeStatus = StatusModel(
      │       title: "In a meeting",
      │       message: "In a meeting, will reply later",
      │       ...
      │     )
      │
      ├─ Check: autoReplyEnabled? ✓ TRUE
      ├─ Check: hasActiveStatus? ✓ TRUE
      ├─ Check: phoneNumber not empty? ✓ "+919876543210"
      ├─ Check: message not empty? ✓ "In a meeting, will reply later"
      │
      └─ All checks pass! Call _smsService.sendSMS()

9. AnotherTelephonySmsService.sendSMS() processes:
   ├─ Validate: phone number not empty? ✓
   ├─ Validate: message not empty? ✓
   ├─ Validate: platform is Android? ✓
   ├─ Request: SMS permission? ✓ (granted at startup)
   ├─ Check: device SMS capable? ✓
   │
   └─ Call _telephony.sendSms(
        to: "+919876543210",
        message: "In a meeting, will reply later",
        isMultipart: false
      )

10. another_telephony converts to native Android call:
    └─ SmsManager.sendTextMessage(
         "+919876543210",
         "In a meeting, will reply later",
         sentIntent,
         deliveryIntent
       )

11. Android OS sends SMS:
    ├─ Validates phone number format
    ├─ Encodes message
    ├─ Submits to SMS gateway
    └─ Sends via cellular network

┌──────────────────────────────────────────────────────────────────┐
│                      SMS DELIVERED                               │
└──────────────────────────────────────────────────────────────────┘

12. Friend's phone receives SMS:
    └─ "In a meeting, will reply later"
    └─ ✓ Friend notified that you'll reply

13. CallAutoReplyService finalizes:
    ├─ Set: _autoReplySentForCurrentCall = true
    │  (Prevents duplicate sends if CALL_ENDED fires again)
    ├─ Call: _resetCallSession()
    │  ├─ _callInProgress = false
    │  └─ _lastPhoneNumber = null
    └─ ✓ Ready for next call

14. HomeScreen continues showing status:
    ├─ Watches statusControllerProvider
    ├─ Timer still counting down: 1:30:40, 1:30:39, ...
    ├─ Auto-reply toggle still on
    └─ ✓ Ready for next incoming call

┌──────────────────────────────────────────────────────────────────┐
│                      SUBSEQUENT CALLS                            │
└──────────────────────────────────────────────────────────────────┘

15. 5 minutes later, another person calls: +919999999999
    └─ Same process repeats:
       ├─ CALL_INCOMING: captures "+919999999999"
       ├─ CALL_ENDED: auto-reply sent
       └─ ✓ Second person also receives message

┌──────────────────────────────────────────────────────────────────┐
│                      STATUS EXPIRES                              │
└──────────────────────────────────────────────────────────────────┘

16. Timer counts down to 00:00:01
    └─ StatusController._startTimer() detects:
       ├─ remainingTime <= 1 second
       ├─ Call deactivateStatus()
       │  ├─ Cancel timer
       │  ├─ Set activeStatus = null
       │  ├─ Call _persistState()
       │  │  └─ Remove from SharedPreferences
       │  └─ Update state
       └─ ✓ Status deactivated

17. HomeScreen rebuilds automatically:
    ├─ Watches statusControllerProvider
    ├─ Sees hasActiveStatus = false
    ├─ Displays: "No active status"
    ├─ Auto-reply now disabled
    └─ Next incoming calls won't trigger auto-reply

18. New incoming call without active status:
    └─ CALL_ENDED event fires
       ├─ Checks: hasActiveStatus? ✗ FALSE
       ├─ _sendAutoReplyIfEligible() returns early
       └─ ✓ No SMS sent
```

---

## 🎯 Summary

### Call Detection Flow
1. **Native Layer**: Android system detects call state changes
2. **phone_state Package**: Converts native events to Dart stream
3. **CallAutoReplyService**: Listens to stream and captures phone number
4. **Decision Logic**: On CALL_ENDED, checks 4 eligibility conditions
5. **Action**: If all conditions pass, triggers SMS send

### SMS Sending Flow
1. **Service Layer**: Receives request from CallAutoReplyService
2. **Validation**: 5 layers of validation (empty, platform, permission, capability, format)
3. **Native Bridge**: another_telephony converts Dart call to native Android code
4. **OS Level**: SmsManager sends SMS through cellular network
5. **Result Wrapper**: Returns success/failure with optional error message

### State Management
- **Riverpod Providers**: Manage state and dependencies
- **StatusController**: Owns all status state, handles persistence
- **Subscriptions**: Screen widgets subscribe and rebuild on changes
- **Timers**: Countdown timer updates state every second

### Data Persistence
- **SharedPreferences**: Key-value local storage
- **Serialization**: StatusModel converts to/from JSON
- **Restoration**: On app startup, previous status restored if not expired
- **Cleanup**: Expired status automatically removed

---

## 🚀 Key Takeaways

| Aspect | Implementation |
|--------|-----------------|
| **Call Detection** | Streams from `phone_state` package |
| **SMS Sending** | `another_telephony` package bridge to native Android |
| **State Management** | Riverpod StateNotifierProvider with persistence |
| **Permissions** | `permission_handler` + custom PermissionService wrapper |
| **Data Storage** | `shared_preferences` with JSON serialization |
| **Navigation** | `go_router` for type-safe routing |
| **Scalability** | Feature-based architecture allows easy expansion |

---

## 📚 Additional Notes

### What Happens During...

**App Backgrounded:**
- Timer continues (Android doesn't pause timers in background)
- SMS still sent when calls end (CallAutoReplyService remains active)
- Riverpod state persists (not cleared until app closes)

**App Foreground:**
- All timers visible and updating
- User can change status anytime
- Permissions can be checked/requested

**Phone Rebooted:**
- App starts fresh
- SharedPreferences data survives reboot
- StatusController restores previous status automatically
- CallAutoReplyService starts listening again
