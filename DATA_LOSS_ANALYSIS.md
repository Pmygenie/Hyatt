# Waiting Time Data Loss Analysis

## Test Cases and Data Loss Scenarios

### ✅ **Cases Where Data is SAVED (No Loss)**

1. **Empty → Reserve → Assign**
   - Flow: Table is empty → User clicks Reserve → Table becomes Reserved → User clicks Assign → Table becomes Occupied
   - Result: ✅ Waiting time is calculated and saved to SharedPreferences
   - Code: Lines 605-613 in `main.dart`

2. **Reserved → Assign**
   - Flow: Table is already Reserved → User clicks Assign → Table becomes Occupied
   - Result: ✅ Waiting time is calculated and saved to SharedPreferences
   - Code: Lines 605-613 in `main.dart`

3. **Reset All Tables**
   - Flow: User clicks Reset button → All tables reset to Empty
   - Result: ✅ **No data loss** - Only in-memory state is reset, SharedPreferences data remains intact
   - Code: Lines 573-591 in `main.dart`

---

### ❌ **Cases Where Data is LOST**

#### **Critical Data Loss Cases:**

1. **Reserved → Close (Without Assigning)**
   - Flow: Table is Reserved → User clicks "Close" button → Table becomes Empty
   - Result: ❌ **DATA LOST** - Waiting time is never saved to SharedPreferences
   - Impact: If a guest was waiting for 30 minutes and then cancelled, that waiting time data is lost
   - Code: Lines 902-916 in `main.dart` - `_handleClose()` doesn't save waiting time
   - **This is a BUG - waiting time should be saved even when reservation is cancelled**

2. **App Crash Before Save Completes**
   - Flow: Table is Reserved → User clicks Assign → `_saveWaitingTime()` is called but app crashes before `await prefs.setStringList()` completes
   - Result: ❌ **DATA LOST** - Waiting time is not persisted
   - Impact: Race condition - if app crashes between calculation and save, data is lost
   - Code: Lines 120-130 in `main.dart` - No error handling or retry mechanism

3. **App Uninstall**
   - Flow: User uninstalls the app
   - Result: ❌ **ALL DATA LOST** - SharedPreferences is cleared by OS
   - Impact: All historical waiting time data is permanently lost
   - Note: This is expected behavior for SharedPreferences

4. **App Data Cleared Manually**
   - Flow: User clears app data from device settings
   - Result: ❌ **ALL DATA LOST** - SharedPreferences is cleared
   - Impact: All historical waiting time data is permanently lost
   - Note: This is expected behavior for SharedPreferences

5. **Device Storage Full**
   - Flow: Device storage is full when trying to save
   - Result: ❌ **DATA LOST** - `_saveWaitingTime()` catches exception silently (line 127-129)
   - Impact: User won't know data wasn't saved, no retry mechanism
   - Code: Lines 120-130 in `main.dart` - Error is silently ignored

6. **Multiple Rapid Assigns**
   - Flow: User rapidly clicks Assign multiple times before first save completes
   - Result: ❌ **Potential DATA LOSS** - Race condition where some saves might be overwritten
   - Impact: Concurrent async operations might cause data inconsistency
   - Code: Lines 120-130 in `main.dart` - No locking mechanism

---

### ⚠️ **Edge Cases (No Data Loss, But Worth Noting)**

1. **Empty → Assign (Direct)**
   - Flow: Table is Empty → User clicks Assign → Table becomes Occupied
   - Result: ✅ No waiting time to save (expected behavior)
   - Note: This is correct - no waiting occurred

2. **Occupied → Close**
   - Flow: Table is Occupied → User clicks "Close" → Table becomes Empty
   - Result: ✅ No waiting time to save (expected behavior)
   - Note: This is correct - waiting time was already saved when table was assigned

3. **Occupied → Clear**
   - Flow: Table is Occupied → User clicks "Clear" → Table becomes Empty
   - Result: ✅ No waiting time to save (expected behavior)
   - Note: This is correct - waiting time was already saved when table was assigned

---

## Summary of Data Loss Issues

### **Critical Issues (Must Fix):**

1. **Reserved → Close loses waiting time data**
   - **Severity**: HIGH
   - **Fix Required**: Save waiting time when Close is clicked on a Reserved table

2. **Silent error handling in _saveWaitingTime()**
   - **Severity**: MEDIUM
   - **Fix Required**: Add error logging/notification when save fails

3. **No retry mechanism for failed saves**
   - **Severity**: MEDIUM
   - **Fix Required**: Implement retry logic for failed SharedPreferences writes

4. **Race condition in concurrent saves**
   - **Severity**: LOW
   - **Fix Required**: Add locking mechanism or queue for save operations

### **Expected Data Loss (Cannot Fix):**

- App uninstall (OS behavior)
- App data cleared manually (OS behavior)

---

## Recommendations

1. **Save waiting time when Close is clicked on Reserved table** - This is the most critical bug
2. **Add error logging** - Don't silently ignore save failures
3. **Add retry mechanism** - Retry failed saves with exponential backoff
4. **Add user notification** - Inform user if data save fails
5. **Consider backup solution** - For critical data, consider cloud backup or export functionality

