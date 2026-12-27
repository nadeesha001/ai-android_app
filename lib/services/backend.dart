import 'dart:typed_data';

import '../models/cv_document.dart';
import '../models/report.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.hasPasswordProvider = true,
  });
  final String id, name, email;
  final bool hasPasswordProvider;
}

/// A failure whose message can be shown to the user.
class BackendException implements Exception {
  BackendException(this.message);
  final String message;
  @override
  String toString() => message;
}

class PaymentStart {
  const PaymentStart({
    this.approveUrl,
    this.alreadyPaid = false,
    this.price = '',
  });
  final String? approveUrl;
  final bool alreadyPaid;
  final String price;
}

class UnlockedCv {
  const UnlockedCv(this.corrected, this.originalText);
  final CvDocument corrected;
  final String originalText;
}

abstract class Backend {
  bool get isDemo;

  Stream<AppUser?> authChanges();
  Future<void> signIn(String email, String password);
  Future<void> signInWithGoogle();
  Future<void> register(String name, String email, String password);
  Future<void> resetPassword(String email);
  Future<void> signOut();
  Future<void> deleteAccount(String password);

  /// Newest first.
  Stream<List<CvReport>> reports();
  Stream<CvReport?> report(String id);

  Future<String> analyze(Uint8List pdf, String fileName, String jobId);
  Future<void> matchJob(String reportId, String jobDescription);
  Future<void> coverLetter(String reportId, String company);
  Future<void> interviewPrep(String reportId);
  Future<PaymentStart> startPayment(String reportId);
  Future<bool> confirmPayment(String reportId);
  Future<UnlockedCv> correctedCv(String reportId);
  Future<void> deleteReport(String reportId);
}
