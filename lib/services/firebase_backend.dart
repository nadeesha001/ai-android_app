import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/cv_document.dart';
import '../models/report.dart';
import 'backend.dart';

class FirebaseBackend implements Backend {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  static Future<void>? _googleSignInInitialization;

  @override
  bool get isDemo => false;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw BackendException('Please sign in again.');
    return user.uid;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw BackendException(switch (e.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Email or password is incorrect.',
        'email-already-in-use' => 'That email is already registered.',
        'account-exists-with-different-credential' =>
          'An account already exists for that email. Sign in with your existing method.',
        'network-request-failed' => 'Check your internet connection.',
        _ => e.message ?? 'Sign-in failed.',
      });
    } on FirebaseException catch (e) {
      throw BackendException(e.message ?? 'Something went wrong.');
    }
  }

  Future<AuthCredential> _googleCredential() async {
    final serverClientId = AppConfig.googleWebClientId;
    if (serverClientId.isEmpty) {
      throw BackendException(
        'Google sign-in is not configured. Add FIREBASE_WEB_CLIENT_ID to config/firebase.json.',
      );
    }

    try {
      final initialization = _googleSignInInitialization ??= GoogleSignIn
          .instance
          .initialize(serverClientId: serverClientId);
      await initialization;
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw BackendException(
          'Google did not return an ID token. Check the web OAuth client ID.',
        );
      }
      return GoogleAuthProvider.credential(idToken: idToken);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) rethrow;
      throw BackendException(e.description ?? 'Google sign-in failed.');
    }
  }

  Future<Map<String, dynamic>> _call(
    String name, [
    Map<String, Object?> data = const {},
  ]) => _guard(() async {
    final token = await _auth.currentUser?.getIdToken();
    final http.Response response;
    try {
      // A free server sleeps when idle, so the first call can be slow.
      response = await http
          .post(
            Uri.parse('${AppConfig.apiUrl}/api/$name'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(data),
          )
          .timeout(const Duration(minutes: 5));
    } on TimeoutException {
      throw BackendException('The server took too long. Please try again.');
    } on http.ClientException {
      throw BackendException('Check your internet connection.');
    }
    Object? value;
    try {
      value = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      value = null;
    }
    final map = value is Map<String, dynamic> ? value : <String, dynamic>{};
    if (response.statusCode != 200) {
      throw BackendException(
        '${map['error'] ?? 'The server is not available.'}',
      );
    }
    return map;
  });

  @override
  Stream<AppUser?> authChanges() => _auth.userChanges().map(
    (u) => u == null
        ? null
        : AppUser(
            id: u.uid,
            name: u.displayName ?? '',
            email: u.email ?? '',
            hasPasswordProvider: u.providerData.any(
              (provider) =>
                  provider.providerId == EmailAuthProvider.PROVIDER_ID,
            ),
          ),
  );

  @override
  Future<void> signIn(String email, String password) => _guard(() async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  });

  @override
  Future<void> signInWithGoogle() => _guard(() async {
    try {
      await _auth.signInWithCredential(await _googleCredential());
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      rethrow;
    }
  });

  @override
  Future<void> register(String name, String email, String password) =>
      _guard(() async {
        final credential = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        await credential.user!.updateDisplayName(name);
        await _db.doc('users/${credential.user!.uid}').set({
          'name': name,
          'email': email,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

  @override
  Future<void> resetPassword(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<void> signOut() async {
    if (_googleSignInInitialization != null) {
      await GoogleSignIn.instance.signOut();
    }
    await _auth.signOut();
  }

  @override
  Future<void> deleteAccount(String password) => _guard(() async {
    final user = _auth.currentUser!;
    if (user.providerData.any(
      (provider) => provider.providerId == EmailAuthProvider.PROVIDER_ID,
    )) {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: password),
      );
    } else if (user.providerData.any(
      (provider) => provider.providerId == GoogleAuthProvider.PROVIDER_ID,
    )) {
      try {
        await user.reauthenticateWithCredential(await _googleCredential());
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) {
          throw BackendException(
            'Google verification was canceled. The account was not deleted.',
          );
        }
        rethrow;
      }
    } else {
      throw BackendException(
        'Reauthenticate with your account provider before deleting your account.',
      );
    }
    await user.getIdToken(true);
    await _call('deleteAccount');
    await _auth.signOut();
  });

  CvReport _toReport(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return CvReport.fromMap(
      id,
      data,
      created is Timestamp ? created.toDate() : null,
    );
  }

  @override
  Stream<List<CvReport>> reports() => _db
      .collection('users/$_uid/reports')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => _toReport(d.id, d.data())).toList());

  @override
  Stream<CvReport?> report(String id) => _db
      .doc('users/$_uid/reports/$id')
      .snapshots()
      .map((d) => d.exists ? _toReport(d.id, d.data()!) : null);

  @override
  Future<String> analyze(Uint8List pdf, String fileName, String jobId) async {
    final result = await _call('analyzeCv', {
      'pdf': base64Encode(pdf),
      'jobId': jobId,
      'fileName': fileName,
    });
    return '${result['reportId']}';
  }

  @override
  Future<void> matchJob(String reportId, String jobDescription) => _call(
    'matchJobDescription',
    {'reportId': reportId, 'jobDescription': jobDescription},
  );

  @override
  Future<void> coverLetter(String reportId, String company) =>
      _call('generateCoverLetter', {'reportId': reportId, 'company': company});

  @override
  Future<void> interviewPrep(String reportId) =>
      _call('generateInterviewPrep', {'reportId': reportId});

  @override
  Future<PaymentStart> startPayment(String reportId) async {
    final r = await _call('createPaymentOrder', {'reportId': reportId});
    return PaymentStart(
      alreadyPaid: r['alreadyPaid'] == true,
      approveUrl: r['approveUrl'] as String?,
      price: r['price'] == null ? '' : '${r['currency']} ${r['price']}',
    );
  }

  @override
  Future<bool> confirmPayment(String reportId) async =>
      (await _call('confirmPayment', {'reportId': reportId}))['paid'] == true;

  @override
  Future<UnlockedCv> correctedCv(String reportId) async {
    final r = await _call('getCorrectedCv', {'reportId': reportId});
    return UnlockedCv(
      CvDocument.fromMap(r['corrected'] as Map),
      '${r['originalText'] ?? ''}',
    );
  }

  @override
  Future<void> deleteReport(String reportId) =>
      _call('deleteReport', {'reportId': reportId});
}
