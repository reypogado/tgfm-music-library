import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tgfm_music_library/core/install_device.dart';
import 'package:tgfm_music_library/core/pwa_install.dart';

const _appName = 'TGFM Music Library';

/// On a phone, the web app only runs as the installed app: in a browser tab it
/// shows how to install it instead. Computers can still use it in the browser,
/// and native builds always pass through.
class InstallGate extends StatefulWidget {
  final Widget child;

  const InstallGate({super.key, required this.child});

  @override
  State<InstallGate> createState() => _InstallGateState();
}

class _InstallGateState extends State<InstallGate> {
  var _status = pwaStatus();
  late final Device _device = detectDevice(_status);

  // Decided once: installing from this tab doesn't turn the tab into the app.
  late final bool _blocked = mustInstall(_status);
  VoidCallback? _unsubscribe;

  @override
  void initState() {
    super.initState();
    if (_blocked) {
      _unsubscribe = subscribePwaStatus(() {
        if (mounted) setState(() => _status = pwaStatus());
      });
    }
  }

  @override
  void dispose() {
    _unsubscribe?.call();
    super.dispose();
  }

  Future<void> _install() async {
    await promptPwaInstall();
    if (mounted) setState(() => _status = pwaStatus());
  }

  Future<void> _copyLink() async {
    final url = Uri.base.removeFragment().toString();
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link copied. Paste it in Chrome or Safari.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_blocked) return widget.child;

    final installed = _status.installedHere;
    final canPrompt = _status.canPrompt;
    final guide = _guideFor(_device);
    final showSteps = !installed && !canPrompt;
    final showCopy = _device.isInApp ||
        (_device.os == DeviceOs.ios && _device.browser != DeviceBrowser.safari);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 32, 16, 40),
                  children: [
                    Image.asset('assets/logo2.png', height: 120),
                    const SizedBox(height: 16),
                    const Text(
                      'Install $_appName to continue',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "On phones, $_appName works as an app on your home screen, not in the browser. "
                      "It's free and takes a few seconds.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 24),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: installed
                            ? const Row(
                                children: [
                                  Icon(Icons.check_circle, color: Colors.green),
                                  SizedBox(width: 12),
                                  Expanded(child: Text('Installed! Open $_appName from your home screen.')),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Chip(
                                      avatar: const Icon(Icons.smartphone, size: 16),
                                      label: Text(_device.label),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  if (_device.isInApp) ...[
                                    Text(
                                      "You opened this inside ${_device.inApp}, which can't install apps. "
                                      'Open it in ${_device.os == DeviceOs.ios ? 'Safari' : 'Chrome'} first.',
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  if (canPrompt)
                                    FilledButton.icon(
                                      onPressed: _install,
                                      icon: const Icon(Icons.download),
                                      label: const Text('Install app'),
                                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                                    ),
                                  if (showSteps) ...[
                                    Text(guide.title, style: Theme.of(context).textTheme.titleMedium),
                                    const SizedBox(height: 12),
                                    for (final (i, step) in guide.steps.indexed) _StepTile(index: i + 1, step: step),
                                  ],
                                  if (showCopy) ...[
                                    const SizedBox(height: 4),
                                    OutlinedButton.icon(
                                      onPressed: _copyLink,
                                      icon: const Icon(Icons.copy, size: 18),
                                      label: const Text('Copy link'),
                                    ),
                                  ],
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Already installed? Open $_appName from your home screen.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (showSteps) _BouncingArrow(pointer: guide.pointer),
        ],
      ),
    );
  }
}

class _Step {
  final IconData icon;
  final String text;
  final String? note;

  const _Step(this.icon, this.text, [this.note]);
}

/// Where the button to tap is on screen, for the bouncing arrow.
enum _Pointer { bottom, bottomRight, topRight }

typedef _Guide = ({String title, _Pointer pointer, List<_Step> steps});

/// Step-by-step for this exact phone and browser, and where to point.
_Guide _guideFor(Device d) {
  if (d.isInApp) {
    final ios = d.os == DeviceOs.ios;
    final browser = ios ? 'Safari' : 'Chrome';
    return (
      title: 'Open in $browser first',
      pointer: _Pointer.topRight,
      steps: [
        _Step(ios ? Icons.more_horiz : Icons.more_vert, 'Tap the ${ios ? '•••' : '⋮'} menu at the top right',
            "${d.inApp} can't install apps."),
        _Step(Icons.open_in_browser, 'Tap "Open in $browser" (or "Open in external browser")',
            'No such option? Use Copy link below and paste it into $browser.'),
        const _Step(Icons.download, 'Follow the install steps that appear there'),
      ],
    );
  }

  if (d.os == DeviceOs.ios) {
    if (d.browser == DeviceBrowser.safari) {
      return (
        title: 'Add $_appName to your Home Screen',
        pointer: _Pointer.bottom,
        steps: const [
          _Step(Icons.ios_share, 'Tap Share at the bottom of Safari', "Don't see it? Tap ••• first, then Share."),
          _Step(Icons.add_box_outlined, 'Scroll down and tap "Add to Home Screen"',
              'Not in the list? Tap "View More" or "Edit Actions".'),
          _Step(Icons.add, 'Tap Add at the top right', 'If you see "Open as Web App", keep it switched on.'),
          _Step(Icons.smartphone, 'Open $_appName from your Home Screen'),
        ],
      );
    }
    return (
      title: 'Add $_appName to your Home Screen',
      pointer: _Pointer.topRight,
      steps: const [
        _Step(Icons.ios_share, 'Tap Share at the top right, next to the address'),
        _Step(Icons.add_box_outlined, 'Tap "Add to Home Screen"', 'Not there? Copy the link and open it in Safari instead.'),
        _Step(Icons.add, 'Tap Add'),
        _Step(Icons.smartphone, 'Open $_appName from your Home Screen'),
      ],
    );
  }

  if (d.browser == DeviceBrowser.samsung) {
    return (
      title: 'Install $_appName',
      pointer: _Pointer.bottomRight,
      steps: const [
        _Step(Icons.menu, 'Tap the ☰ menu at the bottom right'),
        _Step(Icons.add_box_outlined, 'Tap "Add page to", then "Home screen"', 'If it offers Install, choose that.'),
        _Step(Icons.add, 'Tap Add'),
        _Step(Icons.smartphone, 'Open $_appName from your home screen'),
      ],
    );
  }

  // Android Chrome, Edge, Firefox and others: the ⋮ menu at the top right.
  return (
    title: 'Install $_appName',
    pointer: _Pointer.topRight,
    steps: const [
      _Step(Icons.more_vert, 'Tap the ⋮ menu at the top right'),
      _Step(Icons.download, 'Tap "Install app" or "Add to Home screen"'),
      _Step(Icons.add, 'Tap Install',
          "Choose Install, not Create shortcut: a shortcut opens in the browser, where $_appName won't run."),
      _Step(Icons.smartphone, 'Open $_appName from your home screen'),
    ],
  );
}

class _StepTile extends StatelessWidget {
  final int index;
  final _Step step;

  const _StepTile({required this.index, required this.step});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(12)),
                child: Icon(step.icon, color: scheme.onPrimaryContainer),
              ),
              Positioned(
                top: -6,
                left: -6,
                child: CircleAvatar(
                  radius: 10,
                  backgroundColor: Colors.amber,
                  child: Text('$index', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black)),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(step.text),
                  if (step.note != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(step.note!, style: Theme.of(context).textTheme.bodySmall),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bounces toward the browser button to tap (the browser's own toolbar sits
/// just outside the page, at the edge the arrow points to).
class _BouncingArrow extends StatefulWidget {
  final _Pointer pointer;

  const _BouncingArrow({required this.pointer});

  @override
  State<_BouncingArrow> createState() => _BouncingArrowState();
}

class _BouncingArrowState extends State<_BouncingArrow> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final up = widget.pointer == _Pointer.topRight;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final arrow = AnimatedBuilder(
      animation: _controller,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, reduceMotion ? 0 : (up ? -1 : 1) * 10 * Curves.easeInOut.transform(_controller.value)),
        child: child,
      ),
      child: Icon(up ? Icons.arrow_upward : Icons.arrow_downward, size: 48, color: Colors.amber),
    );
    final alignment = switch (widget.pointer) {
      _Pointer.bottom => Alignment.bottomCenter,
      _Pointer.bottomRight => Alignment.bottomRight,
      _Pointer.topRight => Alignment.topRight,
    };
    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: alignment,
          child: Padding(padding: const EdgeInsets.all(12), child: arrow),
        ),
      ),
    );
  }
}
