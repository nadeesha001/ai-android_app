/// Fictional sample content. Demo mode never reads the chosen file.
const demoAnalysis = <String, dynamic>{
  'scores': {
    'overall': 68,
    'grammar': 72,
    'formatting': 65,
    'skills': 60,
    'content': 70,
    'ats': 74,
  },
  'summary': 'A promising graduate CV. Clearer achievements and a consistent layout would lift it.',
  'preview': 'Software engineering undergraduate with hands-on experience building web applications...',
  'strengths': ['Relevant degree', 'Two practical projects listed'],
  'issues': [
    {
      'category': 'grammar',
      'severity': 'high',
      'excerpt': 'I has developed a website',
      'problem': 'Subject and verb do not agree.',
      'suggestion': 'Developed a website',
    },
    {
      'category': 'description',
      'severity': 'medium',
      'excerpt': 'Responsible for database',
      'problem': 'Says what you were given, not what you did.',
      'suggestion': 'Designed the database schema for the booking module.',
    },
    {
      'category': 'formatting',
      'severity': 'low',
      'excerpt': '2024/01 - March 2025',
      'problem': 'Two different date formats.',
      'suggestion': 'Jan 2024 - Mar 2025',
    },
  ],
  'missingSkills': ['Unit testing', 'CI/CD', 'Cloud basics'],
  'missingQualifications': ['Any industry certification'],
  'suggestions': [
    'Add a short professional summary at the top.',
    'Link to your GitHub profile.',
    'Give a real figure for at least one project result.',
  ],
};

const demoCorrected = <String, dynamic>{
  'fullName': 'Sample Candidate',
  'headline': 'Software Engineering Undergraduate',
  'contact': ['sample@example.com', '000 000 0000', 'Colombo'],
  'summary':
      'Software engineering undergraduate with hands-on experience building web applications. '
      'Looking for an internship where I can write reliable, tested code.',
  'sections': [
    {
      'title': 'Skills',
      'items': [
        {
          'heading': 'Technical',
          'subheading': '',
          'bullets': ['Dart, JavaScript, SQL', 'Flutter, React, Git'],
        },
      ],
    },
    {
      'title': 'Projects',
      'items': [
        {
          'heading': 'Online booking website',
          'subheading': 'Jan 2024 - Mar 2025',
          'bullets': [
            'Designed the database schema for the booking module.',
            'Built the booking pages used by [number of users] people.',
          ],
        },
      ],
    },
    {
      'title': 'Education',
      'items': [
        {
          'heading': 'BSc Software Engineering',
          'subheading': 'Sample University',
          'bullets': <String>[],
        },
      ],
    },
  ],
};

const demoOriginalText =
    'SAMPLE CANDIDATE\nI has developed a website.\nResponsible for database.\n2024/01 - March 2025';
