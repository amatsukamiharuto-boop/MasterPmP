import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../settings/settings_screen.dart';
import '../vault/vault_screen.dart';
import 'widgets/api_key_banner.dart';
import 'widgets/input_panel.dart';
import 'widgets/result_pane.dart';
import 'widgets/variable_form_section.dart';

/// Layar utama: dua kolom di layar lebar (Windows), satu kolom di HP.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const double wideBreakpoint = 900;
  static const double sideWidth = 440;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        backgroundColor: Theme.of(context).colorScheme.surface,
        scrolledUnderElevation: 0,
        actions: const <Widget>[_VaultButton(), _SettingsButton()],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return constraints.maxWidth >= wideBreakpoint
                ? const _WideLayout()
                : const _NarrowLayout();
          },
        ),
      ),
    );
  }
}

class _InputSide extends StatelessWidget {
  const _InputSide();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ApiKeyBanner(),
        InputPanel(),
        VariableFormSection(),
      ],
    );
  }
}

class _WideLayout extends StatelessWidget {
  const _WideLayout();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(
          width: HomeScreen.sideWidth,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: _InputSide(),
          ),
        ),
        const VerticalDivider(width: 1),
        const Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: ResultPane(),
          ),
        ),
      ],
    );
  }
}

class _NarrowLayout extends StatelessWidget {
  const _NarrowLayout();

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      padding: EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _InputSide(),
          SizedBox(height: 16),
          ResultPane(),
        ],
      ),
    );
  }
}

class _VaultButton extends StatelessWidget {
  const _VaultButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Prompt Vault & Riwayat',
      icon: const Icon(Icons.inventory_2_outlined),
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const VaultScreen()),
        );
      },
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Pengaturan',
      icon: const Icon(Icons.settings_outlined),
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
        );
      },
    );
  }
}
