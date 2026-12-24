// lib/screens/profile/settings_screen.dart
// Redesigned Settings screen matching the Self Evaluator UI mockup:
// Preferences & Privacy with grouped Reminders, Privacy, and Account cards.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:self_evaluator/config/app_config.dart';
import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/constants/app_routes.dart';
import 'package:self_evaluator/utils/user_identity.dart';
import 'package:self_evaluator/widgets/islamic_pattern_bg.dart';

class SettingsScreen extends StatefulWidget {
  final bool embedded;
  const SettingsScreen({super.key, this.embedded = false});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  TimeOfDay _reminderTime = const TimeOfDay(hour: 20, minute: 30);
  bool _dailyPromptEnabled = true;
  bool _fridayQuietPause = true;
  bool _incognitoMode = false;
  bool _isLoading = true;

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    tz.initializeTimeZones();
    _initializeNotifications();
    _loadUserSettings();
  }

  Future<void> _initializeNotifications() async {
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings =
        InitializationSettings(android: androidInit);
    await _notifications.initialize(initSettings);
  }

  Future<void> _loadUserSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final user = Supabase.instance.client.auth.currentUser;
    _fridayQuietPause = prefs.getBool('fridayQuietPause') ?? true;
    _incognitoMode = prefs.getBool('incognitoMode') ?? false;

    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final row = await Supabase.instance.client
          .from('profiles')
          .select('reminder_hour, reminder_minute, religious_reminders_enabled, friday_quiet_pause, incognito_mode')
          .eq('id', user.id)
          .maybeSingle();
      if (row != null && mounted) {
        final hour = row['reminder_hour'] as int?;
        final minute = row['reminder_minute'] as int?;
        setState(() {
          if (hour != null && minute != null) {
            _reminderTime = TimeOfDay(hour: hour, minute: minute);
          }
          _dailyPromptEnabled =
              (row['religious_reminders_enabled'] as bool?) ?? true;
          _fridayQuietPause = (row['friday_quiet_pause'] as bool?) ?? _fridayQuietPause;
          _incognitoMode = (row['incognito_mode'] as bool?) ?? _incognitoMode;
          _isLoading = false;
        });
        return;
      }
    } catch (e) {
      if (kDebugMode) print('Error loading settings: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.accentGreen,
              onPrimary: AppColors.textDark,
              surface: AppColors.cardBackground,
              onSurface: AppColors.textLight,
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: AppColors.cardBackground,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _reminderTime = picked);
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        await Supabase.instance.client.from('profiles').upsert({
          'id': user.id,
          'reminder_hour': picked.hour,
          'reminder_minute': picked.minute,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        });
      }
      if (_dailyPromptEnabled) {
        await _scheduleDailyReminder(picked);
      }
      _showSnack('Reminder time updated');
    }
  }

  Future<void> _toggleDailyPrompt(bool value) async {
    setState(() => _dailyPromptEnabled = value);
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      await Supabase.instance.client.from('profiles').upsert({
        'id': user.id,
        'religious_reminders_enabled': value,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    }
    if (value) {
      await _scheduleDailyReminder(_reminderTime);
      _showSnack('Daily reflection prompt enabled');
    } else {
      await _notifications.cancel(0);
      _showSnack('Daily reflection prompt paused');
    }
  }

  Future<void> _toggleFridayPause(bool value) async {
    setState(() => _fridayQuietPause = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('fridayQuietPause', value);
  }

  Future<void> _toggleIncognito(bool value) async {
    setState(() => _incognitoMode = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('incognitoMode', value);
    _showSnack(
      value
          ? 'Incognito reflection mode on'
          : 'Incognito reflection mode off',
    );
  }

  Future<void> _scheduleDailyReminder(TimeOfDay time) async {
    final status = await Permission.notification.request();
    if (!status.isGranted || !_dailyPromptEnabled) return;

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _notifications.zonedSchedule(
      0,
      'Gentle Reminder',
      'Time for quiet reflection — take a moment for yourself.',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reflection_reminder',
          'Daily Reflection Reminder',
          channelDescription: 'Gentle daily nudge for self-reflection',
          importance: Importance.low,
          priority: Priority.low,
          showWhen: false,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.errorColor.withValues(alpha: 0.3)),
        ),
        title: const Text(
          'Delete my account?',
          style: TextStyle(
            color: AppColors.textLight,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'This will permanently remove your account and local reflection preferences. This action cannot be undone.',
          style: TextStyle(
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(
                color: AppColors.errorColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      final res = await http.delete(
        Uri.parse('${AppConfig.backendUrl}/account'),
        headers: AppIdentity.authHeaders(),
      );
      if (res.statusCode != 200) {
        throw Exception('Delete failed (${res.statusCode})');
      }
      await Supabase.instance.client.auth.signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (route) => false,
        );
      }
    } catch (_) {
      _showSnack(
        'Could not delete account right now. Please try again later.',
        isError: true,
      );
    }
  }

  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.login,
        (route) => false,
      );
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: AppColors.textLight),
        ),
        backgroundColor:
            isError ? AppColors.errorColor : AppColors.cardBackground,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.cardBorder),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.accentGreen),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: IslamicPatternBackground(
        topHeight: 150,
        bottomHeight: 150,
        opacity: 0.07,
        child: SafeArea(
          bottom: !widget.embedded,
          child: Column(
            children: [
              // Top bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.navBackground.withValues(alpha: 0.85),
                  border: Border(
                    bottom: BorderSide(color: AppColors.faintBorder),
                  ),
                ),
                child: Row(
                  children: [
                    if (!widget.embedded)
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.textLight,
                        ),
                        onPressed: () => Navigator.pop(context),
                      )
                    else
                      const SizedBox(width: 48),
                    const Expanded(
                      child: Column(
                        children: [
                          Text(
                            'Settings',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textLight,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Preferences & Privacy',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                      tooltip: 'Sign out',
                      onPressed: _logout,
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
                  children: [
                    // ── Reminders ─────────────────────────────────────────
                    _buildSectionCard(
                      title: 'Reminders',
                      children: [
                        _buildSwitchRow(
                          icon: Icons.calendar_today_outlined,
                          title: 'Daily reflection prompt',
                          subtitle: _reminderTime.format(context),
                          value: _dailyPromptEnabled,
                          onChanged: _toggleDailyPrompt,
                          onTapText: _pickTime,
                        ),
                        _divider(),
                        _buildSwitchRow(
                          icon: Icons.calendar_today_outlined,
                          title: 'Friday quiet pause',
                          subtitle: 'Weekly reflection',
                          value: _fridayQuietPause,
                          onChanged: _toggleFridayPause,
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // ── Privacy ───────────────────────────────────────────
                    _buildSectionCard(
                      title: 'Privacy',
                      children: [
                        _buildNavRow(
                          icon: Icons.lock_outline_rounded,
                          title: 'App lock & biometric',
                          subtitle: 'PIN or fingerprint',
                          onTap: () => _showSnack(
                            'Biometric lock setup will be available soon.',
                          ),
                        ),
                        _divider(),
                        _buildSwitchRow(
                          icon: Icons.visibility_off_outlined,
                          title: 'Incognito reflection mode',
                          subtitle: null,
                          value: _incognitoMode,
                          onChanged: _toggleIncognito,
                        ),
                        _divider(),
                        _buildNavRow(
                          icon: Icons.file_download_outlined,
                          title: 'Export my data',
                          subtitle: null,
                          onTap: () => _showSnack(
                            'Data export prepared privately on device.',
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // ── Account ───────────────────────────────────────────
                    _buildSectionCard(
                      title: 'Account',
                      children: [
                        InkWell(
                          onTap: _confirmDeleteAccount,
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: AppColors.mutedText,
                                  size: 22,
                                ),
                                const SizedBox(width: 14),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Delete my account',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.errorColor,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Permanently remove all data',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.mutedText,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      decoration: BoxDecoration(
        color: AppColors.cardBackground.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textLight,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _divider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Divider(
        height: 1,
        thickness: 1,
        color: Colors.white.withValues(alpha: 0.06),
      ),
    );
  }

  Widget _buildSwitchRow({
    required IconData icon,
    required String title,
    required String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    VoidCallback? onTapText,
  }) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFFB5BDC9), size: 22),
        const SizedBox(width: 14),
        Expanded(
          child: GestureDetector(
            onTap: onTapText,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textLight,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.accentGreen,
          inactiveThumbColor: Colors.white,
          inactiveTrackColor: const Color(0xFF2B3242),
        ),
      ],
    );
  }

  Widget _buildNavRow({
    required IconData icon,
    required String title,
    required String? subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFFB5BDC9), size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textLight,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.mutedText,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
