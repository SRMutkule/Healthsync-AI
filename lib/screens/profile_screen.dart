import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/profile_provider.dart';
import '../providers/health_provider.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  String? _validate(String key, String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return null;

    switch (key) {
      case 'age':
        final age = int.tryParse(text);

        if (age == null || age < 1 || age > 120) {
          return 'Enter a valid age';
        }
        break;

      case 'height':
        final height = double.tryParse(text);

        if (height == null ||
            !height.isFinite ||
            height < 30 ||
            height > 250) {
          return 'Enter a valid height in cm';
        }
        break;

      case 'weight':
        final weight = double.tryParse(text);

        if (weight == null ||
            !weight.isFinite ||
            weight < 2 ||
            weight > 350) {
          return 'Enter a valid weight in kg';
        }
        break;

      case 'ecPhone':
        final phone = text.replaceAll(
          RegExp(r'[\s()-]'),
          '',
        );

        if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone)) {
          return 'Enter a valid phone number';
        }
        break;
    }

    return null;
  }

  Future<void> _edit(
      BuildContext context,
      ProfileProvider p,
      String key,
      String label, {
        TextInputType type = TextInputType.text,
        int maxLines = 1,
      }) async {
    final formKey = GlobalKey<FormState>();
    final initialValue = p.data[key] ?? '';

    String editedValue = initialValue;
    bool closing = false;

    final navigator = Navigator.of(
      context,
      rootNavigator: true,
    );

    final route = DialogRoute<String>(
      context: context,
      builder: (dialogContext) {
        void save() {
          if (closing || !dialogContext.mounted) return;

          final form = formKey.currentState;

          if (form == null || !form.validate()) return;

          form.save();

          closing = true;

          FocusScope.of(dialogContext).unfocus();

          Navigator.of(dialogContext).pop(
            editedValue.trim(),
          );
        }

        return AlertDialog(
          scrollable: true,
          title: Text('Edit $label'),
          content: Form(
            key: formKey,
            child: TextFormField(
              initialValue: initialValue,
              autofocus: true,
              keyboardType: type,
              maxLines: maxLines,
              validator: (value) => _validate(key, value),
              onSaved: (value) {
                editedValue = value ?? '';
              },
              decoration: InputDecoration(
                labelText: label,
                errorMaxLines: 3,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                if (closing) return;

                closing = true;

                FocusScope.of(dialogContext).unfocus();

                Navigator.of(dialogContext).pop();
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: save,
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    final saved = await navigator.push(route);

    await route.completed;

    if (saved == null || !context.mounted) return;

    await p.setField(key, saved);

    if (!context.mounted) return;

    _showMessage(context, '$label updated');
  }

  Future<void> _selectOption(
      BuildContext context,
      ProfileProvider p,
      String key,
      String label,
      List<String> options,
      ) async {
    String selected = p.data[key] ?? '';

    if (!options.contains(selected)) {
      selected = options.first;
    }

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Select $label'),
              content: DropdownButtonFormField<String>(
                initialValue: selected,
                isExpanded: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                ),
                items: options.map((option) {
                  return DropdownMenuItem(
                    value: option,
                    child: Text(option),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => selected = value);
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, selected);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      await p.setField(key, result);

      if (context.mounted) {
        _showMessage(context, '$label updated');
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

  Widget _row(
      BuildContext context,
      ProfileProvider p,
      String key,
      String label,
      IconData icon, {
        TextInputType type = TextInputType.text,
        int maxLines = 1,
        String suffix = '',
        List<String>? options,
      }) {
    final value = p.data[key] ?? '';
    final colors = Theme.of(context).colorScheme;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
        child: Icon(icon, size: 21),
      ),
      title: Text(label),
      subtitle: Text(
        value.isEmpty ? 'Tap to add' : '$value$suffix',
      ),
      trailing: Icon(
        options == null
            ? Icons.edit_outlined
            : Icons.keyboard_arrow_down,
        size: 20,
      ),
      onTap: () {
        if (options != null) {
          _selectOption(
            context,
            p,
            key,
            label,
            options,
          );
        } else {
          _edit(
            context,
            p,
            key,
            label,
            type: type,
            maxLines: maxLines,
          );
        }
      },
    );
  }

  double? _calculateBMI(ProfileProvider p) {
    final height = double.tryParse(p.data['height'] ?? '');
    final weight = double.tryParse(p.data['weight'] ?? '');

    if (height == null ||
        weight == null ||
        !height.isFinite ||
        !weight.isFinite ||
        height <= 0 ||
        weight <= 0) {
      return null;
    }

    final heightInMeters = height / 100;

    return weight / (heightInMeters * heightInMeters);
  }

  String _bmiStatus(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Healthy range';
    if (bmi < 30) return 'Overweight';

    return 'Obesity range';
  }

  Color _bmiColor(double bmi) {
    if (bmi < 18.5) return Colors.orange;
    if (bmi < 25) return Colors.green;
    if (bmi < 30) return Colors.orange;

    return Colors.red;
  }

  Widget _profileHeader(
      BuildContext context,
      ProfileProvider p,
      ) {
    final colors = Theme.of(context).colorScheme;
    final name = (p.data['name'] ?? '').trim();
    final age = p.data['age'] ?? '';
    final gender = p.data['gender'] ?? '';

    final initial = name.isEmpty
        ? 'U'
        : name.characters.first.toUpperCase();

    final details = [
      if (age.isNotEmpty) '$age years',
      if (gender.isNotEmpty) gender,
    ].join(' • ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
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
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 45,
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Material(
                    color: colors.surface,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Edit name',
                      icon: const Icon(Icons.edit, size: 18),
                      onPressed: () {
                        _edit(context, p, 'name', 'Name');
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              name.isEmpty ? 'HealthSync User' : name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              details.isEmpty
                  ? 'Complete your health profile'
                  : details,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 14),
            Chip(
              avatar: const Icon(
                Icons.health_and_safety,
                size: 18,
              ),
              label: const Text('HealthSync AI Member'),
              backgroundColor: colors.surface,
            ),
          ],
        ),
      ),
    );
  }

  Widget _bmiCard(
      BuildContext context,
      ProfileProvider p,
      ) {
    final bmi = _calculateBMI(p);
    final age = int.tryParse(p.data['age'] ?? '');

    final isAdult = age != null && age >= 18;

    final color = bmi == null || !isAdult
        ? Colors.grey
        : _bmiColor(bmi);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(
                    Icons.monitor_weight_outlined,
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Body Mass Index (BMI)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Column(
                children: [
                  Text(
                    bmi == null ? '--' : bmi.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const Text('kg/m²'),
                  const SizedBox(height: 8),
                  Text(
                    bmi == null
                        ? 'Add your height and weight'
                        : !isAdult
                        ? 'Adult BMI classification unavailable'
                        : _bmiStatus(bmi),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (bmi != null && isAdult) ...[
              const SizedBox(height: 20),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: const Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: ColoredBox(
                        color: Colors.blue,
                        child: SizedBox(height: 9),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: ColoredBox(
                        color: Colors.green,
                        child: SizedBox(height: 9),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: ColoredBox(
                        color: Colors.orange,
                        child: SizedBox(height: 9),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: ColoredBox(
                        color: Colors.red,
                        child: SizedBox(height: 9),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('18.5', style: TextStyle(fontSize: 11)),
                  Text('25', style: TextStyle(fontSize: 11)),
                  Text('30', style: TextStyle(fontSize: 11)),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'BMI is a general screening measure, '
                  'not a medical diagnosis.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _deviceCard(
      BuildContext context,
      HealthProvider h,
      ) {
    final color = h.connected ? Colors.green : Colors.grey;

    final String connectionStatus;

    if (h.connecting) {
      connectionStatus = 'Connecting...';
    } else if (h.connected && h.demoMode) {
      connectionStatus = 'Demo device connected';
    } else if (h.connected) {
      connectionStatus = 'Real BLE device connected';
    } else {
      connectionStatus = 'No device connected';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(
                    Icons.watch,
                    color: color,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        h.connected
                            ? h.deviceName
                            : 'Health Device',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        connectionStatus,
                        style: TextStyle(color: color),
                      ),
                    ],
                  ),
                ),
                if (h.connecting)
                  const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                else
                  Icon(
                    h.connected
                        ? Icons.bluetooth_connected
                        : Icons.bluetooth_disabled,
                    color: color,
                  ),
              ],
            ),
            if (h.connected) ...[
              const Divider(height: 28),
              Row(
                children: [
                  const Icon(Icons.battery_charging_full),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Battery level')),
                  Text(
                    h.hasBattery ? '${h.battery}%' : 'N/A',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              if (h.hasBattery) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: (h.battery / 100)
                      .clamp(0.0, 1.0)
                      .toDouble(),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                  color: h.battery <= 20
                      ? Colors.red
                      : Colors.green,
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    Icons.favorite,
                    color: Colors.red,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Heart rate')),
                  Text(
                    h.hasHeartRate
                        ? '${h.heartRate.round()} BPM'
                        : 'N/A',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: h.syncing || h.connecting
                      ? null
                      : () => h.syncData(),
                  icon: h.syncing
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(Icons.sync),
                  label: Text(
                    h.syncing ? 'Syncing...' : 'Sync device',
                  ),
                ),
              ),
              if (h.demoMode)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Demo measurements are simulated.',
                    style: TextStyle(color: Colors.orange),
                  ),
                ),
            ] else ...[
              const SizedBox(height: 12),
              const Text(
                'Connect your smartwatch from the Device screen '
                    'to view available health measurements.',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _callEmergencyContact(
      BuildContext context,
      String phone,
      ) async {
    final number = phone.replaceAll(
      RegExp(r'[\s()-]'),
      '',
    );

    if (_validate('ecPhone', number) != null ||
        number.isEmpty) {
      _showMessage(context, 'Invalid emergency contact number');
      return;
    }

    final uri = Uri(
      scheme: 'tel',
      path: number,
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && context.mounted) {
        _showMessage(context, 'Unable to open phone dialer');
      }
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, 'Unable to open phone dialer');
      }
    }
  }

  Future<void> _clearData(
      BuildContext context,
      ProfileProvider p,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: Colors.red,
            size: 40,
          ),
          title: const Text('Clear profile data?'),
          content: const Text(
            'This will remove your personal information, '
                'medical history, emergency contact and saved '
                'profile settings from this device.\n\n'
                'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Clear data'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await p.clearAll();

      if (context.mounted) {
        _showMessage(context, 'Profile data cleared');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfileProvider>();
    final h = context.watch<HealthProvider>();

    final phone = p.data['ecPhone'] ?? '';
    final colors = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // PROFILE HEADER
        _profileHeader(context, p),

        const SizedBox(height: 12),

        const SectionTitle('Personal Information'),

        Card(
          child: Column(
            children: [
              _row(
                context,
                p,
                'name',
                'Full name',
                Icons.person_outline,
              ),
              const Divider(height: 1),
              _row(
                context,
                p,
                'age',
                'Age',
                Icons.cake_outlined,
                type: TextInputType.number,
                suffix: ' years',
              ),
              const Divider(height: 1),
              _row(
                context,
                p,
                'gender',
                'Gender',
                Icons.wc,
                options: [
                  'Male',
                  'Female',
                  'Other',
                  'Prefer not to say',
                ],
              ),
              const Divider(height: 1),
              _row(
                context,
                p,
                'height',
                'Height',
                Icons.height,
                type: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                suffix: ' cm',
              ),
              const Divider(height: 1),
              _row(
                context,
                p,
                'weight',
                'Weight',
                Icons.monitor_weight_outlined,
                type: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                suffix: ' kg',
              ),
            ],
          ),
        ),

        const SectionTitle('Body Composition'),

        _bmiCard(context, p),

        const SectionTitle('Medical History'),

        Card(
          child: Column(
            children: [
              _row(
                context,
                p,
                'blood',
                'Blood group',
                Icons.bloodtype_outlined,
                options: [
                  'A+',
                  'A-',
                  'B+',
                  'B-',
                  'AB+',
                  'AB-',
                  'O+',
                  'O-',
                  'Unknown',
                ],
              ),
              const Divider(height: 1),
              _row(
                context,
                p,
                'conditions',
                'Medical conditions',
                Icons.medical_information_outlined,
                maxLines: 3,
              ),
              const Divider(height: 1),
              _row(
                context,
                p,
                'allergies',
                'Allergies',
                Icons.warning_amber_rounded,
                maxLines: 3,
              ),
              const Divider(height: 1),
              _row(
                context,
                p,
                'medications',
                'Medications',
                Icons.medication_outlined,
                maxLines: 3,
              ),
            ],
          ),
        ),

        const SectionTitle('Connected Health Device'),

        _deviceCard(context, h),

        const SectionTitle('Health Goals'),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: colors.primaryContainer,
                      child: Icon(
                        Icons.directions_walk,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Daily step goal',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${p.stepGoal}',
                      style: TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Slider(
                  value: p.stepGoal
                      .clamp(2000, 20000)
                      .toDouble(),
                  min: 2000,
                  max: 20000,
                  divisions: 36,
                  label: '${p.stepGoal} steps',
                  onChanged: (value) {
                    p.setStepGoal(value.round());
                  },
                ),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('2,000 steps'),
                    Text('20,000 steps'),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SectionTitle('Emergency Contact'),

        Card(
          child: Column(
            children: [
              _row(
                context,
                p,
                'ecName',
                'Contact name',
                Icons.contact_emergency_outlined,
              ),
              const Divider(height: 1),
              _row(
                context,
                p,
                'ecRelation',
                'Relationship',
                Icons.family_restroom,
                options: [
                  'Father',
                  'Mother',
                  'Brother',
                  'Sister',
                  'Spouse',
                  'Friend',
                  'Guardian',
                  'Other',
                ],
              ),
              const Divider(height: 1),
              _row(
                context,
                p,
                'ecPhone',
                'Phone number',
                Icons.phone_outlined,
                type: TextInputType.phone,
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 12,
                      ),
                    ),
                    onPressed: phone.trim().isEmpty
                        ? null
                        : () => _callEmergencyContact(
                      context,
                      phone,
                    ),
                    icon: const Icon(Icons.call),
                    label: const Text(
                      'Call emergency contact',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SectionTitle('Settings'),

        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Dark mode'),
                subtitle: const Text(
                  'Use dark application theme',
                ),
                value: p.darkMode,
                onChanged: p.setDark,
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(
                  Icons.notifications_active_outlined,
                ),
                title: const Text('Health alerts'),
                subtitle: const Text(
                  'Manage health alert preference',
                ),
                value: p.notifications,
                onChanged: p.setNotifications,
              ),
            ],
          ),
        ),

        const SectionTitle('Privacy & Data'),

        Card(
          child: Column(
            children: [
              const ListTile(
                leading: Icon(
                  Icons.lock_outline,
                  color: Colors.green,
                ),
                title: Text('Local profile storage'),
                subtitle: Text(
                  'Your profile information is saved on this device.',
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.delete_forever_outlined,
                  color: Colors.red,
                ),
                title: const Text(
                  'Clear profile data',
                  style: TextStyle(color: Colors.red),
                ),
                subtitle: const Text(
                  'Remove saved profile information and settings',
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: Colors.red,
                ),
                onTap: () => _clearData(context, p),
              ),
            ],
          ),
        ),

        const SectionTitle('About'),

        Card(
          child: Column(
            children: [
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Icon(
                    Icons.health_and_safety,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                title: const Text(
                  'HealthSync AI',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: const Text(
                  'Smart Health & Activity Monitoring\nVersion 1.0.0',
                ),
                isThreeLine: true,
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.bluetooth),
                title: Text('BLE Integration'),
                subtitle: Text(
                  'Supports compatible Bluetooth health devices',
                ),
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.psychology_outlined),
                title: Text('AI Health Assistant'),
                subtitle: Text(
                  'Health insights and wellness recommendations',
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        const Disclaimer(),

        const SizedBox(height: 20),

        Center(
          child: Text(
            'HealthSync AI • Version 1.0.0',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),

        const SizedBox(height: 16),
      ],
    );
  }
}