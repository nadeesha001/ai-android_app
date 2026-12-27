import 'dart:async';
import 'dart:typed_data';

import '../data/jobs.dart';
import '../models/cv_document.dart';
import '../models/report.dart';
import 'backend.dart';
import 'demo_data.dart';

/// Runs the whole app with no accounts or keys. Nothing is saved or sent.
class DemoBackend implements Backend {
  DemoBackend({this.delay = const Duration(seconds: 1)});

  final Duration delay;
  final _changes = StreamController<void>.broadcast();
  final _data = <String, Map<String, dynamic>>{};
  final _created = <String, DateTime>{};
  AppUser? _user;
  var _nextId = 0;

  @override
  bool get isDemo => true;

  Stream<T> _watch<T>(T Function() read) => Stream.multi((listener) {
    listener.add(read());
    final sub = _changes.stream.listen((_) => listener.add(read()));
    listener.onCancel = sub.cancel;
  });

  Future<void> _wait() => Future<void>.delayed(delay);

  void _signInAs(String name, String email) {
    _user = AppUser(id: 'demo', name: name, email: email);
    _changes.add(null);
  }

  @override
  Stream<AppUser?> authChanges() => _watch(() => _user);

  @override
  Future<void> signIn(String email, String password) async =>
      _signInAs(email.split('@').first, email);

  @override
  Future<void> signInWithGoogle() async {
    throw BackendException('Google sign-in is unavailable in demo mode.');
  }

  @override
  Future<void> register(String name, String email, String password) async =>
      _signInAs(name, email);

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<void> signOut() async {
    _user = null;
    _changes.add(null);
  }

  @override
  Future<void> deleteAccount(String password) async {
    _data.clear();
    _created.clear();
    await signOut();
  }

  CvReport _toReport(String id) =>
      CvReport.fromMap(id, _data[id]!, _created[id]);

  @override
  Stream<List<CvReport>> reports() =>
      _watch(() => _data.keys.toList().reversed.map(_toReport).toList());

  @override
  Stream<CvReport?> report(String id) =>
      _watch(() => _data.containsKey(id) ? _toReport(id) : null);

  void _patch(String id, Map<String, dynamic> patch) {
    final current = _data[id];
    if (current == null) throw BackendException('Report not found.');
    _data[id] = {...current, ...patch};
    _changes.add(null);
  }

  @override
  Future<String> analyze(Uint8List pdf, String fileName, String jobId) async {
    await _wait();
    final id = 'demo${_nextId++}';
    _data[id] = {
      ...demoAnalysis,
      'jobTitle': jobRoles[jobId] ?? jobId,
      'fileName': fileName,
    };
    _created[id] = DateTime.now();
    _changes.add(null);
    return id;
  }

  @override
  Future<void> matchJob(String reportId, String jobDescription) async {
    await _wait();
    _patch(reportId, {
      'match': {
        'matchScore': 62,
        'matched': ['Relevant degree', 'Web development projects'],
        'missing': ['Unit testing', 'Cloud experience'],
        'advice': ['Move your most relevant project to the top.'],
      },
    });
  }

  @override
  Future<void> coverLetter(String reportId, String company) async {
    await _wait();
    final job = _data[reportId]?['jobTitle'];
    _patch(reportId, {
      'coverLetter':
          'Dear Hiring Manager,\n\nI am writing to apply for the $job position'
          '${company.isEmpty ? '' : ' at $company'}. My studies and project work have '
          'given me practical experience that I am keen to build on.\n\n'
          'I would welcome the chance to discuss my application.\n\n'
          'Yours faithfully,\nSample Candidate',
    });
  }

  @override
  Future<void> interviewPrep(String reportId) async {
    await _wait();
    _patch(reportId, {
      'interview': [
        {
          'question': 'Tell me about a project you are proud of.',
          'tip': 'Cover the problem, your part, and the result.',
        },
        {
          'question': 'Describe a time you fixed a difficult problem.',
          'tip': 'Explain how you narrowed it down, step by step.',
        },
        {
          'question': 'Why do you want this role?',
          'tip':
              'Link one thing about the employer to one thing you have done.',
        },
      ],
    });
  }

  @override
  Future<PaymentStart> startPayment(String reportId) async =>
      const PaymentStart(price: 'USD 2.99 (simulated)');

  @override
  Future<bool> confirmPayment(String reportId) async {
    await _wait();
    _patch(reportId, {'paid': true});
    return true;
  }

  @override
  Future<UnlockedCv> correctedCv(String reportId) async {
    if (_data[reportId]?['paid'] != true) {
      throw BackendException('Payment is required to unlock this CV.');
    }
    return UnlockedCv(CvDocument.fromMap(demoCorrected), demoOriginalText);
  }

  @override
  Future<void> deleteReport(String reportId) async {
    _data.remove(reportId);
    _created.remove(reportId);
    _changes.add(null);
  }
}
