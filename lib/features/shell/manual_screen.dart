import 'package:flutter/material.dart';

import '../common/widgets.dart';

/// How the repair app works, in short sections. Open from My profile.
class ManualScreen extends StatelessWidget {
  const ManualScreen({super.key});

  static const _sections =
      <({IconData icon, String title, List<String> lines})>[
    (
      icon: Icons.login_outlined,
      title: 'Signing in',
      lines: [
        'Use the username given to you and its password.',
        'Every team member, viewer or administrator, can add, edit, flag, '
            'send back and delete repairs.',
        'Ask an admin to reset a forgotten password.',
      ],
    ),
    (
      icon: Icons.dashboard_outlined,
      title: 'The five tabs',
      lines: [
        'Overview: repair counts by status, money totals and recent jobs.',
        'Repairs: search, filter and open every repair job.',
        'Money: estimated, final, received and outstanding totals.',
        'Flags: flagged repairs and the saved flag library.',
        'More: profile, manual, dark mode and log out.',
      ],
    ),
    (
      icon: Icons.build_outlined,
      title: 'Repairs',
      lines: [
        'New repair asks for who sent it, the received date, the items and '
            'the problem across separate tabs.',
        'Items come from our stock or are typed in from outside; each line '
            'has a type, model, serial, quantity and notes.',
        'The status can be Received, In Progress, Awaiting Parts, Ready, '
            'Returned or Cancelled.',
        'The repair screen has Overview, Items, Money and Flags tabs.',
        'Sending it back records the return date, who collected it and notes.',
        'Money details: estimated cost, final cost, money received and who '
            'received it.',
        'Search and filter by state, status, item type, money, date or '
            'flagged jobs.',
      ],
    ),
    (
      icon: Icons.flag_outlined,
      title: 'Flags',
      lines: [
        'Every member can flag a repair with a colour and an optional note.',
        'Saved flags from the library can be applied in one tap.',
        'The flag dot on a job shows it is flagged without opening it.',
      ],
    ),
    (
      icon: Icons.person_outline,
      title: 'My profile',
      lines: [
        'Shows your name, role and the date you joined.',
        'The menu in the top-right holds the theme switch and log out.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Manual')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          for (final section in _sections) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(section.icon, size: 20, color: scheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          section.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final line in section.lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('•  ', style: TextStyle(color: scheme.outline)),
                          Expanded(
                            child: Text(
                              line,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
