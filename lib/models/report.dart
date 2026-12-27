List<String> _strings(Object? v) =>
    v is List ? v.map((e) => '$e').toList() : const [];

Map<String, dynamic> _map(Object? v) =>
    v is Map ? v.map((k, e) => MapEntry('$k', e)) : <String, dynamic>{};

List<Map<String, dynamic>> _maps(Object? v) =>
    v is List ? v.map(_map).toList() : const [];

int _int(Object? v) => v is num ? v.round() : 0;

class CvIssue {
  CvIssue.fromMap(Map<String, dynamic> m)
    : category = '${m['category'] ?? 'other'}',
      severity = '${m['severity'] ?? 'low'}',
      excerpt = '${m['excerpt'] ?? ''}',
      problem = '${m['problem'] ?? ''}',
      suggestion = '${m['suggestion'] ?? ''}';

  final String category, severity, excerpt, problem, suggestion;
}

class JobMatch {
  JobMatch.fromMap(Map<String, dynamic> m)
    : score = _int(m['matchScore']),
      matched = _strings(m['matched']),
      missing = _strings(m['missing']),
      advice = _strings(m['advice']);

  final int score;
  final List<String> matched, missing, advice;
}

class InterviewQuestion {
  InterviewQuestion.fromMap(Map<String, dynamic> m)
    : question = '${m['question'] ?? ''}',
      tip = '${m['tip'] ?? ''}';

  final String question, tip;
}

class CvReport {
  CvReport.fromMap(this.id, Map<String, dynamic> m, DateTime? created)
    : jobTitle = '${m['jobTitle'] ?? ''}',
      fileName = '${m['fileName'] ?? 'CV.pdf'}',
      createdAt = created ?? DateTime.now(),
      scores = _map(m['scores']).map((k, v) => MapEntry(k, _int(v))),
      summary = '${m['summary'] ?? ''}',
      preview = '${m['preview'] ?? ''}',
      strengths = _strings(m['strengths']),
      issues = _maps(m['issues']).map(CvIssue.fromMap).toList(),
      missingSkills = _strings(m['missingSkills']),
      missingQualifications = _strings(m['missingQualifications']),
      suggestions = _strings(m['suggestions']),
      paid = m['paid'] == true,
      match = m['match'] == null ? null : JobMatch.fromMap(_map(m['match'])),
      coverLetter = m['coverLetter'] as String?,
      interview = _maps(m['interview']).map(InterviewQuestion.fromMap).toList();

  final String id, jobTitle, fileName, summary, preview;
  final DateTime createdAt;
  final Map<String, int> scores;
  final List<String> strengths,
      missingSkills,
      missingQualifications,
      suggestions;
  final List<CvIssue> issues;
  final bool paid;
  final JobMatch? match;
  final String? coverLetter;
  final List<InterviewQuestion> interview;

  int get overall => scores['overall'] ?? 0;
}
