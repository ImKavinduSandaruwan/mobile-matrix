import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OnboardingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Store onboarding data in a singleton pattern for the session
  static final OnboardingService _instance = OnboardingService._internal();
  factory OnboardingService() => _instance;
  OnboardingService._internal();

  // Temporary storage for onboarding data during the flow
  Map<String, dynamic> _onboardingData = {};

  // Update specific onboarding field
  void updateField(String key, dynamic value) {
    _onboardingData[key] = value;
  }

  // Get current onboarding data
  Map<String, dynamic> getData() {
    return Map<String, dynamic>.from(_onboardingData);
  }

  // Clear onboarding data (after completion)
  void clearData() {
    _onboardingData.clear();
  }

  // Save all onboarding data to Firestore
  Future<void> saveToFirestore() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('No user logged in');
      }

      // Add timestamp
      _onboardingData['completedAt'] = FieldValue.serverTimestamp();
      _onboardingData['completed'] = true;

      // Save to Firestore under users/{uid}/onboarding/profile
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('onboarding')
          .doc('profile')
          .set(_onboardingData, SetOptions(merge: true));

      // Also update the main user document to mark onboarding as complete
      await _firestore.collection('users').doc(user.uid).update({
        'onboardingCompleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('Onboarding data saved successfully');
    } catch (e) {
      print('Error saving onboarding data: $e');
      rethrow;
    }
  }

  // Check if user has completed onboarding
  Future<bool> hasCompletedOnboarding() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final doc = await _firestore.collection('users').doc(user.uid).get();
      return doc.data()?['onboardingCompleted'] ?? false;
    } catch (e) {
      print('Error checking onboarding status: $e');
      return false;
    }
  }

  // Retrieve onboarding data from Firestore
  Future<Map<String, dynamic>?> getOnboardingData() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      final doc = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('onboarding')
          .doc('profile')
          .get();

      return doc.data();
    } catch (e) {
      print('Error retrieving onboarding data: $e');
      return null;
    }
  }
}
