import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state_provider.dart';
import '../services/config_service.dart';
import '../widgets/advanced_webview.dart';
import '../widgets/app_bar_widget.dart';
import '../widgets/bottom_navigation.dart';
import '../widgets/side_drawer.dart';
import '../screens/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _currentUrl = '';

  @override
  void initState() {
    super.initState();
    _loadInitialUrl();
  }

  Future<void> _loadInitialUrl() async {
    final appState = Provider.of<AppStateProvider>(context, listen: false);
    final configService = Provider.of<ConfigService>(context, listen: false);
    
    _currentUrl = configService.defaultUrl ?? 'https://www.google.com';
    appState.setCurrentUrl(_currentUrl);
  }

  void _onUrlChanged(String url) {
    setState(() {
      _currentUrl = url;
    });
    final appState = Provider.of<AppStateProvider>(context, listen: false);
    appState.setCurrentUrl(url);
  }

  void _onPageFinished(String url) {
    final appState = Provider.of<AppStateProvider>(context, listen: false);
    appState.setLoading(false);
  }

  void _onPageStarted(String url) {
    final appState = Provider.of<AppStateProvider>(context, listen: false);
    appState.setLoading(true);
    appState.clearError();
  }

  void _onError(String error) {
    final appState = Provider.of<AppStateProvider>(context, listen: false);
    appState.setError(error);
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const SettingsScreen()),
    );
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBarWidget(
        url: _currentUrl,
        onUrlChanged: _onUrlChanged,
        onSettingsPressed: _openSettings,
        onMenuPressed: _openDrawer,
      ),
      drawer: const SideDrawer(),
      body: Consumer<AppStateProvider>(
        builder: (context, appState, child) {
          return AdvancedWebView(
            initialUrl: _currentUrl,
            onUrlChanged: _onUrlChanged,
            onPageFinished: _onPageFinished,
            onPageStarted: _onPageStarted,
            onError: _onError,
          );
        },
      ),
      bottomNavigationBar: const BottomNavigation(),
    );
  }
}
