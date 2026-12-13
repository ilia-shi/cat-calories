import 'dart:async';

import 'package:cat_calories/common/locator.dart';
import 'package:cat_calories/common/widgets/app_top_bar.dart';
import 'package:cat_calories/features/scale/data/bookoo_scale_connection.dart';
import 'package:cat_calories/features/scale/data/scale_ble_transport.dart';
import 'package:cat_calories/features/scale/ui/scale_pairing_cards.dart';
import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';
import 'package:flutter/material.dart';

class ScalePairingScreen extends StatefulWidget {
  final BookooScaleConnection? connection;

  const ScalePairingScreen({super.key, this.connection});

  @override
  State<ScalePairingScreen> createState() => _ScalePairingScreenState();
}

class _ScalePairingScreenState extends State<ScalePairingScreen> {
  static const _scanDuration = Duration(seconds: 10);

  late final BookooScaleConnection _connection =
      widget.connection ?? locator.get<BookooScaleConnection>();

  StreamSubscription<ScaleStatus>? _statusSub;
  StreamSubscription<ScaleCandidate>? _scanSub;
  Timer? _scanTimer;
  final Map<String, ScaleCandidate> _found = {};
  String? _problem;

  @override
  void initState() {
    super.initState();
    _statusSub = _connection.statusChanges.listen((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _stopScan();
    _statusSub?.cancel();
    super.dispose();
  }

  bool get _scanning => _scanSub != null;

  Future<void> _startScan() async {
    setState(() {
      _problem = null;
      _found.clear();
    });
    if (!await _connection.ensurePermissions()) {
      _showProblem('Bluetooth permission is needed to find the scale.');
      return;
    }
    if (!await _connection.isBluetoothOn()) {
      _showProblem('Turn Bluetooth on to find the scale.');
      return;
    }
    if (_connection.status != ScaleStatus.connected) {
      // The connection gives up while permission is missing; retry now it is granted.
      _connection.stop();
      await _connection.start();
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _scanSub = _connection.scanForScales().listen(
            (candidate) =>
                setState(() => _found[candidate.deviceId] = candidate),
            onError: (Object _) => _showProblem('Scanning failed. Try again.'),
          );
      _scanTimer = Timer(_scanDuration, () => setState(_stopScan));
    });
  }

  void _stopScan() {
    _scanTimer?.cancel();
    _scanTimer = null;
    _scanSub?.cancel();
    _scanSub = null;
  }

  void _showProblem(String message) {
    if (mounted) {
      setState(() {
        _stopScan();
        _problem = message;
      });
    }
  }

  Future<void> _pair(ScaleCandidate candidate) async {
    setState(_stopScan);
    await _connection.pair(candidate);
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _forget() async {
    await _connection.forget();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final paired = _connection.pairedScale;
    final candidates = _found.values
        .where((candidate) => candidate.deviceId != paired?.deviceId)
        .toList();

    return Scaffold(
      appBar: const AppTopBar(title: 'Scale'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PairedScaleCard(
            name: paired?.name,
            status: _connection.status,
            onForget: paired == null ? null : _forget,
          ),
          const SizedBox(height: 16),
          FindScaleCard(
            scanning: _scanning,
            problem: _problem,
            candidates: candidates,
            onScan: _scanning ? null : _startScan,
            onPick: _pair,
          ),
        ],
      ),
    );
  }
}
