import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // SharedPreferences Keys
  static const String _keyUserId = "user_id";
  static const String _keyUserName = "user_name";
  static const String _keyUserEmail = "user_email";
  static const String _keyUserPhone = "user_phone";
  static const String _keyLocalUsers = "local_users"; // Key for all registered users
  static const String _keyLocalContacts = "local_contacts"; // Key for contacts
  static const String _keyEvidencePin = "evidence_pin"; // Key for evidence box pin
  static const String _keyNotifications = "local_notifications"; // Key for notifications

  // User session data
  static String? loggedInUserId;
  static String? userFullName;
  static String? userEmail;
  static String? userPhone;

  // Initialize and load stored user session
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    loggedInUserId = prefs.getString(_keyUserId);
    userFullName = prefs.getString(_keyUserName);
    userEmail = prefs.getString(_keyUserEmail);
    userPhone = prefs.getString(_keyUserPhone);

    // Initialize default pin if not exist
    if (!prefs.containsKey(_keyEvidencePin)) {
      await prefs.setString(_keyEvidencePin, "1234");
    }

    // Initialize default contacts if they don't exist
    if (!prefs.containsKey(_keyLocalContacts)) {
      final defaultContacts = [
        {"id": "1", "name": "Police", "number": "100"},
        {"id": "2", "name": "Ambulance", "number": "102"},
        {"id": "3", "name": "Fire Brigade", "number": "101"},
        {"id": "4", "name": "Women Helpline", "number": "1091"},
      ];
      await prefs.setString(_keyLocalContacts, jsonEncode(defaultContacts));
    }
    
    // Initialize welcome notification
    if (!prefs.containsKey(_keyNotifications)) {
      await addNotification(
        "Welcome to Women SOS", 
        "Your safety is our priority. Explore our quick response tools.", 
        "person"
      );
    }
  }

  // Notification Handling
  static Future<void> addNotification(String title, String desc, String icon) async {
    final prefs = await SharedPreferences.getInstance();
    final String? notifsJson = prefs.getString(_keyNotifications);
    List<dynamic> notifs = notifsJson != null ? jsonDecode(notifsJson) : [];
    
    final newNotif = {
      "title": title,
      "desc": desc,
      "time": DateTime.now().toString(),
      "icon": icon,
    };
    
    notifs.insert(0, newNotif); // Add to top
    await prefs.setString(_keyNotifications, jsonEncode(notifs));
  }

  static Future<List<Map<String, dynamic>>> getNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final String? notifsJson = prefs.getString(_keyNotifications);
    if (notifsJson == null) return [];
    return List<Map<String, dynamic>>.from(jsonDecode(notifsJson));
  }

  // Get stored pin
  static Future<String> getEvidencePin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyEvidencePin) ?? "1234";
  }

  // Update pin
  static Future<void> setEvidencePin(String newPin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyEvidencePin, newPin);
    // Add notification about PIN change
    await addNotification(
      "Security Updated", 
      "Your Evidence Box PIN was successfully changed.", 
      "warning"
    );
  }

  // Save current user session locally
  static Future<void> saveUserData(String id, String name, String email, String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserId, id);
    await prefs.setString(_keyUserName, name);
    await prefs.setString(_keyUserEmail, email);
    await prefs.setString(_keyUserPhone, phone);
    
    loggedInUserId = id;
    userFullName = name;
    userEmail = email;
    userPhone = phone;
  }

  // Clear user session (Logout)
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyUserName);
    await prefs.remove(_keyUserEmail);
    await prefs.remove(_keyUserPhone);
    
    loggedInUserId = null;
    userFullName = null;
    userEmail = null;
    userPhone = null;
  }

  // User Registration (Local Only)
  static Future<Map<String, dynamic>?> register(String name, String email, String password, String phone, String role) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? usersJson = prefs.getString(_keyLocalUsers);
      List<dynamic> users = usersJson != null ? jsonDecode(usersJson) : [];

      // Check if email already exists
      final String normalizedEmail = email.trim().toLowerCase();
      if (normalizedEmail.isEmpty || password.trim().isEmpty) {
        return null;
      }
      bool exists = users.any((u) => u['email'] == normalizedEmail);
      if (exists) {
        return null; // Email already registered
      }

      // Create new user object
      final String userId = DateTime.now().millisecondsSinceEpoch.toString();
      final newUser = {
        "_id": userId,
        "fullName": name,
        "email": normalizedEmail,
        "password": password,
        "phone": phone,
        "role": role,
      };

      // Save to local list
      users.add(newUser);
      await prefs.setString(_keyLocalUsers, jsonEncode(users));

      return newUser;
    } catch (e) {
      debugPrint("Error during local registration: $e");
      return null;
    }
  }

  // User Login (Local Only)
  static Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? usersJson = prefs.getString(_keyLocalUsers);
      if (usersJson == null) return null;

      List<dynamic> users = jsonDecode(usersJson);
      final String normalizedEmail = email.trim().toLowerCase();

      // Find user with matching email and password
      final user = users.firstWhere(
        (u) => u['email'] == normalizedEmail && u['password'] == password,
        orElse: () => null,
      );

      if (user != null) {
        final userData = Map<String, dynamic>.from(user);
        await saveUserData(
          userData['_id'] ?? "",
          userData['fullName'] ?? "",
          userData['email'] ?? "",
          userData['phone'] ?? "",
        );
        return userData;
      }
      return null;
    } catch (e) {
      debugPrint("Error during local login: $e");
      return null;
    }
  }

  // Reset Password (Local Only)
  static Future<bool> resetPassword(String email, String newPassword) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? usersJson = prefs.getString(_keyLocalUsers);
      if (usersJson == null) return false;

      List<dynamic> users = jsonDecode(usersJson);
      final String normalizedEmail = email.trim().toLowerCase();

      int userIndex = users.indexWhere((u) => u['email'] == normalizedEmail);
      if (userIndex != -1) {
        users[userIndex]['password'] = newPassword;
        await prefs.setString(_keyLocalUsers, jsonEncode(users));
        
        // Add notification
        await addNotification(
          "Password Changed",
          "Your account password has been successfully reset.",
          "security"
        );
        return true;
      }
      return false;
    } catch (e) {
      debugPrint("Error resetting password: $e");
      return false;
    }
  }

  // Trusted Contacts (Local Only)
  static Future<List<Map<String, dynamic>>> getContacts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? contactsJson = prefs.getString(_keyLocalContacts);
      if (contactsJson == null) return [];
      
      return List<Map<String, dynamic>>.from(jsonDecode(contactsJson));
    } catch (e) {
      debugPrint("Error fetching local contacts: $e");
      return [];
    }
  }

  static Future<bool> addContact(String name, String phone) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? contactsJson = prefs.getString(_keyLocalContacts);
      List<dynamic> contacts = contactsJson != null ? jsonDecode(contactsJson) : [];

      final newContact = {
        "id": DateTime.now().millisecondsSinceEpoch.toString(),
        "name": name,
        "number": phone,
      };

      contacts.add(newContact);
      await prefs.setString(_keyLocalContacts, jsonEncode(contacts));
      return true;
    } catch (e) {
      debugPrint("Error adding local contact: $e");
      return false;
    }
  }

  static Future<bool> deleteContact(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? contactsJson = prefs.getString(_keyLocalContacts);
      if (contactsJson == null) return false;

      List<dynamic> contacts = jsonDecode(contactsJson);
      contacts.removeWhere((c) => c['id'] == id);
      
      await prefs.setString(_keyLocalContacts, jsonEncode(contacts));
      return true;
    } catch (e) {
      debugPrint("Error deleting local contact: $e");
      return false;
    }
  }

  // Local placeholders
  static Future<bool> uploadEvidence(String filePath, String type) async => true;
}
