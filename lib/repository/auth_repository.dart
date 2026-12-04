import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // To Login with Phone Number
  String? _verificationId;

  // Send OTP
  Future<void> sendOTP({
    required String phoneNumber,
    required Function(String verificationId, int? resendToken) codeSent,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential credential) {
        // Auto sign-in disabled — user must manually enter OTP
      },
      verificationFailed: (FirebaseAuthException ex) {
        throw Exception("Verification failed: ${ex.message}");
      },
      codeSent: (String verificationId, int? resendToken) {
        _verificationId = verificationId;
        codeSent(verificationId, resendToken);
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        _verificationId = verificationId;
      },
    );
  }

  // Verify OTP
  Future<Map<String, dynamic>> verifyOTP(String smsCode) async {
    try {
      if (_verificationId == null) {
        throw Exception("No verification ID found");
      }

      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      String? userType;
      bool isNewUser = true;

      if (user != null) {
        final userDocRef = _firestore.collection("users").doc(user.uid);
        final userDoc = await userDocRef.get();
        if (!userDoc.exists) {
          await userDocRef.set({
            "uid": user.uid,
            "name": "",
            "phoneNumber": user.phoneNumber,
            "userType": "",
            "userRoles": [],
            "userImage": "",
            "userAddress": "",
            "isVerified": false,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp(),

            // For Service Providers
            "subscription": {
              "status": "inactive",
              "introPaid": false,
              "introPaymentId": "",
              "introPaidAt": null,
              "razorpaySubscriptionId": "",
              "razorpayCustomerId": "",
              "startDate": null,
              "currentPeriodEnd": null,
              "nextBillingDate": null,
              "cyclesCharged": 0,
              "lastChargedAt": null,
              "cancelledAt": null,
              "failureReason": "",
            },
          });
        } else {
          isNewUser = false;
          userType = userDoc.data()?['userType'] as String?;
        }
      }
      return {'user': user, 'isNewUser': isNewUser, 'userType': userType};
    } on FirebaseAuthException catch (e) {
      throw Exception("OTP verification failed: ${e.message}");
    } catch (e) {
      throw Exception("Unexpected error: $e");
    }
  }

  // Sign Out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Get current user
  User? get currentUser => _auth.currentUser;

  // -------------------------------------------------------------
  // EMAIL & PASSWORD AUTHENTICATION METHODS
  // -------------------------------------------------------------

  // Provision / Create Admin Account
  Future<void> createAdminAccount({
    String email = "admin@supersns.com",
    String password = "AdminPassword@123",
    String name = "SuperSnS Admin",
  }) async {
    try {
      UserCredential userCredential;
      try {
        userCredential = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          // If already in Auth, sign in to ensure Firestore has Admin role
          userCredential = await _auth.signInWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );
        } else {
          rethrow;
        }
      }

      final user = userCredential.user;
      if (user != null) {
        await user.updateDisplayName(name);
        await _firestore.collection("users").doc(user.uid).set({
          "uid": user.uid,
          "name": name,
          "email": email.trim(),
          "phoneNumber": "9999999999",
          "userType": "Admin",
          "userRoles": ["Admin"],
          "userImage": "",
          "userAddress": "SuperSnS Head Office",
          "lat": 0.0,
          "lng": 0.0,
          "isVerified": true,
          "isApprovedByAdmin": true,
          "approvalStatus": "approved",
          "createdAt": FieldValue.serverTimestamp(),
          "updatedAt": FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? "Admin setup failed");
    } catch (e) {
      throw Exception("Error setting up admin: $e");
    }
  }

  // Upload Profile Image to Firebase Storage
  Future<String> uploadProfileImage({
    required File imageFile,
    required String uid,
  }) async {
    final ref = _storage.ref().child('profile_images/$uid.jpg');
    final task = await ref.putFile(imageFile);
    return await task.ref.getDownloadURL();
  }

  // 1. Customer Sign Up
  Future<UserCredential> signUpCustomer({
    required String name,
    required String email,
    required String phoneNumber,
    required String password,
    File? profileImage,
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        String imageUrl = '';
        if (profileImage != null) {
          imageUrl = await uploadProfileImage(
            imageFile: profileImage,
            uid: user.uid,
          );
          await user.updatePhotoURL(imageUrl);
        }
        await user.updateDisplayName(name.trim());

        await _firestore.collection("users").doc(user.uid).set({
          "uid": user.uid,
          "name": name.trim(),
          "email": email.trim(),
          "phoneNumber": phoneNumber.trim(),
          "userType": "Customer",
          "userRoles": ["Customer"],
          "userImage": imageUrl,
          "userAddress": "",
          "lat": 0.0,
          "lng": 0.0,
          "isVerified": false,
          "isApprovedByAdmin": true,
          "approvalStatus": "approved",
          "favourites": [],
          "bookingFavourites": [],
          "createdAt": FieldValue.serverTimestamp(),
          "updatedAt": FieldValue.serverTimestamp(),
        });
      }
      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? "Registration failed");
    } catch (e) {
      throw Exception("Unexpected registration error: $e");
    }
  }

  // 2. Service Provider Sign Up
  Future<UserCredential> signUpServiceProvider({
    required String name,
    required String email,
    required String phoneNumber,
    required String password,
    required String address,
    required List<String> serviceTypes,
    required String serviceArea,
    required String gstNumber,
    File? profileImage,
    double lat = 0.0,
    double lng = 0.0,
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        String imageUrl = '';
        if (profileImage != null) {
          imageUrl = await uploadProfileImage(
            imageFile: profileImage,
            uid: user.uid,
          );
          await user.updatePhotoURL(imageUrl);
        }
        await user.updateDisplayName(name.trim());

        await _firestore.collection("users").doc(user.uid).set({
          "uid": user.uid,
          "name": name.trim(),
          "email": email.trim(),
          "phoneNumber": phoneNumber.trim(),
          "userType": "Service Provider",
          "userRoles": ["Service Provider"],
          "userImage": imageUrl,
          "userAddress": address.trim(),
          "serviceTypes": serviceTypes,
          "serviceArea": serviceArea.trim(),
          "gstNumber": gstNumber.trim(),
          "lat": lat,
          "lng": lng,
          "isVerified": false,
          "isApprovedByAdmin": false,
          "approvalStatus": "pending",
          "favourites": [],
          "bookingFavourites": [],
          "createdAt": FieldValue.serverTimestamp(),
          "updatedAt": FieldValue.serverTimestamp(),
          "subscription": {
            "status": "inactive",
            "introPaid": false,
            "introPaymentId": "",
            "introPaidAt": null,
            "razorpaySubscriptionId": "",
            "razorpayCustomerId": "",
            "startDate": null,
            "currentPeriodEnd": null,
            "nextBillingDate": null,
            "cyclesCharged": 0,
            "lastChargedAt": null,
            "cancelledAt": null,
            "failureReason": "",
          },
        });
      }
      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? "Provider registration failed");
    } catch (e) {
      throw Exception("Unexpected provider registration error: $e");
    }
  }

  // 3. Email & Password Sign In (Customer, Service Provider, Admin)
  Future<Map<String, dynamic>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential credential;
      try {
        credential = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        // If default admin credentials are used and account not yet created, auto-provision
        if (email.trim().toLowerCase() == "admin@supersns.com" &&
            (password == "Admin@123456" || password == "AdminPassword@123") &&
            (e.code == 'user-not-found' || e.code == 'invalid-credential')) {
          await createAdminAccount(
            email: email.trim(),
            password: password,
          );
          credential = await _auth.signInWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );
        } else {
          rethrow;
        }
      }

      final user = credential.user;
      if (user == null) {
        throw Exception("Failed to retrieve user");
      }

      final doc = await _firestore.collection("users").doc(user.uid).get();
      if (!doc.exists) {
        // If admin logged in but firestore doc is missing, ensure admin doc
        if (email.trim().toLowerCase() == "admin@supersns.com") {
          await _firestore.collection("users").doc(user.uid).set({
            "uid": user.uid,
            "name": "SuperSnS Admin",
            "email": email.trim(),
            "phoneNumber": "9999999999",
            "userType": "Admin",
            "userRoles": ["Admin"],
            "userImage": "",
            "userAddress": "SuperSnS Head Office",
            "lat": 0.0,
            "lng": 0.0,
            "isVerified": true,
            "isApprovedByAdmin": true,
            "approvalStatus": "approved",
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          return {
            'user': user,
            'userType': 'Admin',
            'isApprovedByAdmin': true,
            'approvalStatus': 'approved',
            'userData': {
              'uid': user.uid,
              'name': 'SuperSnS Admin',
              'email': email.trim(),
              'userType': 'Admin',
            },
          };
        }
        throw Exception("User profile not found in system.");
      }

      final data = doc.data()!;
      final String userType = data['userType'] ?? 'Customer';
      final bool isApproved = data['isApprovedByAdmin'] ?? (userType == 'Customer' || userType == 'Admin');
      final String approvalStatus = data['approvalStatus'] ?? (isApproved ? 'approved' : 'pending');

      return {
        'user': user,
        'userType': userType,
        'isApprovedByAdmin': isApproved,
        'approvalStatus': approvalStatus,
        'userData': data,
      };
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw Exception("No user found with this email.");
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw Exception("Invalid email or password.");
      }
      throw Exception(e.message ?? "Login failed.");
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // 4. Send Password Reset Email
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? "Failed to send reset email.");
    }
  }
}
