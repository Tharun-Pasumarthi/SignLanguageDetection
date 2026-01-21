import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/storage_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late SharedPreferences _prefs;
  bool _isLoading = true;
  
  // Settings
  bool _isDarkMode = false;
  double _holdDuration = 1.5;
  double _confidenceThreshold = 0.85;
  bool _hapticFeedback = true;
  bool _autoCapitalize = true;
  bool _wordPrediction = true;
  bool _soundEffects = false;
  double _ttsSpeed = 1.0;
  String _ttsVoice = 'default';
  
  @override
  void initState() {
    super.initState();
    _loadSettings();
  }
  
  Future<void> _loadSettings() async {
    _prefs = await SharedPreferences.getInstance();
    
    setState(() {
      _isDarkMode = _prefs.getBool('darkMode') ?? false;
      _holdDuration = _prefs.getDouble('holdDuration') ?? 1.5;
      _confidenceThreshold = _prefs.getDouble('confidenceThreshold') ?? 0.85;
      _hapticFeedback = _prefs.getBool('hapticFeedback') ?? true;
      _autoCapitalize = _prefs.getBool('autoCapitalize') ?? true;
      _wordPrediction = _prefs.getBool('wordPrediction') ?? true;
      _soundEffects = _prefs.getBool('soundEffects') ?? false;
      _ttsSpeed = _prefs.getDouble('ttsSpeed') ?? 1.0;
      _ttsVoice = _prefs.getString('ttsVoice') ?? 'default';
      _isLoading = false;
    });
  }
  
  Future<void> _saveSetting(String key, dynamic value) async {
    if (value is bool) {
      await _prefs.setBool(key, value);
    } else if (value is double) {
      await _prefs.setDouble(key, value);
    } else if (value is String) {
      await _prefs.setString(key, value);
    }
  }
  
  Future<void> _clearCache() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Cache'),
        content: const Text('Are you sure you want to clear all cached data?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      final storage = StorageService();
      await storage.init();
      await storage.clearHistory();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cache cleared successfully')),
        );
      }
    }
  }
  
  Future<void> _resetSettings() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Settings'),
        content: const Text(
          'Are you sure you want to reset all settings to default?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      await _prefs.clear();
      _loadSettings();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings reset successfully')),
        );
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.restore),
            onPressed: _resetSettings,
            tooltip: 'Reset Settings',
          ),
        ],
      ),
      body: ListView(
        children: [
          _buildSection(
            title: 'Appearance',
            children: [
              SwitchListTile(
                title: const Text('Dark Mode'),
                subtitle: const Text('Use dark theme'),
                value: _isDarkMode,
                onChanged: (value) {
                  setState(() => _isDarkMode = value);
                  _saveSetting('darkMode', value);
                },
                secondary: Icon(
                  _isDarkMode ? Icons.dark_mode : Icons.light_mode,
                ),
              ),
            ],
          ),
          
          _buildSection(
            title: 'Detection',
            children: [
              ListTile(
                leading: const Icon(Icons.timer),
                title: const Text('Hold Duration'),
                subtitle: Text('${_holdDuration.toStringAsFixed(1)}s'),
                trailing: SizedBox(
                  width: 200,
                  child: Slider(
                    value: _holdDuration,
                    min: 0.5,
                    max: 3.0,
                    divisions: 25,
                    label: '${_holdDuration.toStringAsFixed(1)}s',
                    onChanged: (value) {
                      setState(() => _holdDuration = value);
                      _saveSetting('holdDuration', value);
                    },
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.analytics),
                title: const Text('Confidence Threshold'),
                subtitle: Text('${(_confidenceThreshold * 100).toInt()}%'),
                trailing: SizedBox(
                  width: 200,
                  child: Slider(
                    value: _confidenceThreshold,
                    min: 0.5,
                    max: 0.99,
                    divisions: 49,
                    label: '${(_confidenceThreshold * 100).toInt()}%',
                    onChanged: (value) {
                      setState(() => _confidenceThreshold = value);
                      _saveSetting('confidenceThreshold', value);
                    },
                  ),
                ),
              ),
            ],
          ),
          
          _buildSection(
            title: 'Typing',
            children: [
              SwitchListTile(
                title: const Text('Auto-Capitalization'),
                subtitle: const Text('Capitalize first letter of sentences'),
                value: _autoCapitalize,
                onChanged: (value) {
                  setState(() => _autoCapitalize = value);
                  _saveSetting('autoCapitalize', value);
                },
                secondary: const Icon(Icons.text_format),
              ),
              SwitchListTile(
                title: const Text('Word Prediction'),
                subtitle: const Text('Show word suggestions'),
                value: _wordPrediction,
                onChanged: (value) {
                  setState(() => _wordPrediction = value);
                  _saveSetting('wordPrediction', value);
                },
                secondary: const Icon(Icons.lightbulb),
              ),
            ],
          ),
          
          _buildSection(
            title: 'Feedback',
            children: [
              SwitchListTile(
                title: const Text('Haptic Feedback'),
                subtitle: const Text('Vibrate on gesture detection'),
                value: _hapticFeedback,
                onChanged: (value) {
                  setState(() => _hapticFeedback = value);
                  _saveSetting('hapticFeedback', value);
                },
                secondary: const Icon(Icons.vibration),
              ),
              SwitchListTile(
                title: const Text('Sound Effects'),
                subtitle: const Text('Play sounds on actions'),
                value: _soundEffects,
                onChanged: (value) {
                  setState(() => _soundEffects = value);
                  _saveSetting('soundEffects', value);
                },
                secondary: const Icon(Icons.volume_up),
              ),
            ],
          ),
          
          _buildSection(
            title: 'Text-to-Speech',
            children: [
              ListTile(
                leading: const Icon(Icons.speed),
                title: const Text('Speech Speed'),
                subtitle: Text('${_ttsSpeed.toStringAsFixed(1)}x'),
                trailing: SizedBox(
                  width: 200,
                  child: Slider(
                    value: _ttsSpeed,
                    min: 0.5,
                    max: 2.0,
                    divisions: 15,
                    label: '${_ttsSpeed.toStringAsFixed(1)}x',
                    onChanged: (value) {
                      setState(() => _ttsSpeed = value);
                      _saveSetting('ttsSpeed', value);
                    },
                  ),
                ),
              ),
            ],
          ),
          
          _buildSection(
            title: 'Data',
            children: [
              ListTile(
                leading: const Icon(Icons.delete_sweep),
                title: const Text('Clear Cache'),
                subtitle: const Text('Remove temporary data'),
                onTap: _clearCache,
              ),
            ],
          ),
          
          _buildSection(
            title: 'About',
            children: [
              const ListTile(
                leading: Icon(Icons.info),
                title: Text('Version'),
                subtitle: Text('1.0.0'),
              ),
              ListTile(
                leading: const Icon(Icons.code),
                title: const Text('Open Source'),
                subtitle: const Text('View on GitHub'),
                onTap: () => _launchURL('https://github.com/yourusername/handtalk'),
              ),
              ListTile(
                leading: const Icon(Icons.privacy_tip),
                title: const Text('Privacy Policy'),
                onTap: () => _launchURL('https://yourwebsite.com/privacy'),
              ),
              ListTile(
                leading: const Icon(Icons.description),
                title: const Text('Terms of Service'),
                onTap: () => _launchURL('https://yourwebsite.com/terms'),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        ...children,
      ],
    );
  }
  
  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}