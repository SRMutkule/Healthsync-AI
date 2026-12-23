import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/common.dart';

class NearbyScreen extends StatelessWidget {
  const NearbyScreen({super.key});

  Future<void> _launch(
      BuildContext context,
      Uri uri,
      String errorMessage,
      ) async {
    try {
      final success = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!success && context.mounted) {
        _showMessage(context, errorMessage);
      }
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, errorMessage);
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _openMaps(
      BuildContext context,
      String query,
      ) async {
    final uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {
        'api': '1',
        'query': query,
      },
    );

    await _launch(
      context,
      uri,
      'Could not open Google Maps.',
    );
  }

  Future<void> _callEmergency(
      BuildContext context,
      String number,
      ) async {
    await _launch(
      context,
      Uri(scheme: 'tel', path: number),
      'Could not open the phone dialer.',
    );
  }

  Widget _header(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colors.primaryContainer,
              colors.secondaryContainer,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              child: const Icon(
                Icons.location_on_outlined,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Healthcare Near You',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Find nearby hospitals, clinics, pharmacies '
                  'and essential healthcare services.',
              style: TextStyle(
                fontSize: 14,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 14),
            Chip(
              avatar: const Icon(
                Icons.my_location,
                size: 18,
              ),
              label: const Text('Location-based search', softWrap: true),
              backgroundColor: colors.surface,
            ),
          ],
        ),
      ),
    );
  }

  Widget _emergencyCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                  child: const Icon(
                    Icons.emergency,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Medical Emergency?',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: colors.onErrorContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Get immediate emergency assistance.',
                        style: TextStyle(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                  ),
                ),
                onPressed: () => _callEmergency(
                  context,
                  '112',
                ),
                icon: const Icon(Icons.call),
                label: const Text(
                  'Call Emergency — 112',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.error,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                  ),
                ),
                onPressed: () => _callEmergency(
                  context,
                  '108',
                ),
                icon: const Icon(
                  Icons.airport_shuttle_outlined,
                ),
                label: const Text(
                  'Call Ambulance — 108',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _serviceCard(
      BuildContext context, {
        required String title,
        required String description,
        required IconData icon,
        required Color color,
        required String query,
      }) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openMaps(context, query),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Find nearby',
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

            ],
          ),
        ),
      ),
    );
  }

  Widget _locationInfo(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      color: colors.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              color: colors.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Location & Privacy',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Healthcare searches open Google Maps. '
                        'Enable location services in your maps app '
                        'for accurate nearby results.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'HealthSync AI does not directly collect '
                        'your GPS location for these searches.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      (
      'Hospitals',
      'Emergency and multispeciality medical care',
      Icons.local_hospital_outlined,
      Colors.red,
      'hospitals near me',
      ),
      (
      'Clinics',
      'General physicians and specialist doctors',
      Icons.medical_services_outlined,
      Colors.teal,
      'clinics near me',
      ),
      (
      'Pharmacies',
      'Medicines and essential health supplies',
      Icons.local_pharmacy_outlined,
      Colors.green,
      'pharmacies near me',
      ),
      (
      'Diagnostic Centers',
      'Blood tests, scans and health checkups',
      Icons.biotech_outlined,
      Colors.blue,
      'diagnostic centers near me',
      ),
      (
      'Cardiologists',
      'Heart specialists and cardiac care',
      Icons.favorite_outline,
      Colors.pink,
      'cardiologists near me',
      ),
      (
      'Dental Clinics',
      'Dental treatment and oral healthcare',
      Icons.medical_services_outlined,
      Colors.indigo,
      'dental clinics near me',
      ),
      (
      'Blood Banks',
      'Blood donation and transfusion services',
      Icons.bloodtype_outlined,
      Colors.deepOrange,
      'blood banks near me',
      ),
      (
      'Physiotherapy',
      'Physical rehabilitation and recovery',
      Icons.accessibility_new,
      Colors.purple,
      'physiotherapy centers near me',
      ),
      (
      'Mental Health',
      'Counselling and mental health support',
      Icons.psychology_outlined,
      Colors.cyan,
      'mental health clinics near me',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final padding = width < 360 ? 8.0 : 16.0;
        final columns = width >= 1024 ? 3 : width >= 600 ? 2 : 1;
        const gap = 12.0;
        final contentWidth = (width - padding * 2).clamp(0.0, 1200.0).toDouble();
        final cardWidth = (contentWidth - gap * (columns - 1)) / columns;

        return SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: Center(
            child: SizedBox(
              width: contentWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(context),
                  const SizedBox(height: 16),
                  _emergencyCard(context),
                  const SizedBox(height: 16),
                  const SectionTitle('Find Care Near You'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final item in items)
                        SizedBox(
                          width: cardWidth,
                          child: _serviceCard(
                            context,
                            title: item.$1,
                            description: item.$2,
                            icon: item.$3,
                            color: item.$4,
                            query: item.$5,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const SectionTitle('Location Services'),
                  _locationInfo(context),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _openMaps(
                      context,
                      'healthcare services near me',
                    ),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text(
                      'Explore Healthcare on Maps',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Disclaimer(),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}