// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:885dfe76fbb09eb5 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import '../core/models.dart';

/// Photo of each machine type (`assets/servers/<kind>.png`, transparent cut-outs, credits in `assets/servers/CREDITS.md`).
String serverPhotoAsset(HardwareKind k) => 'assets/servers/${k.wire}.png';

String hardwareKindLabel(HardwareKind k) => switch (k) {
      HardwareKind.macMini => 'Mac mini',
      HardwareKind.macStudio => 'Mac Studio',
      HardwareKind.macPro => 'Mac Pro',
      HardwareKind.imac => 'iMac',
      HardwareKind.macbook => 'MacBook',
      HardwareKind.laptop => 'Portátil',
      HardwareKind.desktop => 'Computador de secretária',
      HardwareKind.miniPc => 'Mini PC',
      HardwareKind.raspberryPi => 'Raspberry Pi',
      HardwareKind.nas => 'NAS',
      HardwareKind.vps => 'VPS',
      HardwareKind.cloud => 'Cloud',
      HardwareKind.container => 'Contentor',
      HardwareKind.phone => 'Telemóvel',
      HardwareKind.unknown => 'Servidor',
    };

const Map<String, String> _providers = {
  'hetzner': 'Hetzner',
  'aws': 'AWS',
  'digitalocean': 'DigitalOcean',
  'hostinger': 'Hostinger',
  'ovh': 'OVHcloud',
  'google': 'Google Cloud',
  'azure': 'Azure',
  'oracle': 'Oracle Cloud',
  'contabo': 'Contabo',
  'linode': 'Linode',
  'vultr': 'Vultr',
};

/// One line describing the machine, e.g. "Mac mini · Macmini9,1" or "VPS · Hetzner".
String hardwareLine(Hardware h) {
  final provider = h.provider == null ? null : _providers[h.provider] ?? h.provider;
  final detail = provider ?? [h.vendor, h.model].whereType<String>().join(' ');
  return [hardwareKindLabel(h.kind), if (detail.isNotEmpty) detail].join(' · ');
}

/// The machine's cut-out (transparent PNG) on the app's own background, with a soft shadow under it.
class ServerPhoto extends StatelessWidget {
  const ServerPhoto(this.kind, {super.key, required this.size, this.shadow = true});
  final HardwareKind kind;
  final double size;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      serverPhotoAsset(kind),
      width: size,
      height: size,
      fit: BoxFit.contain,
      // Decode near display size, keeping the source proportions.
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
      filterQuality: FilterQuality.medium,
      semanticLabel: hardwareKindLabel(kind),
      errorBuilder: (_, __, ___) => SizedBox.square(dimension: size),
    );
    if (!shadow) return image;
    return SizedBox.square(
      dimension: size,
      child: Stack(alignment: Alignment.center, children: [
        // A soft contact shadow under the machine.
        Positioned(
          bottom: size * 0.04,
          child: Container(
            width: size * 0.7,
            height: size * 0.08,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.all(Radius.elliptical(size * 0.35, size * 0.04)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.55), blurRadius: size * 0.08, spreadRadius: size * 0.01)],
            ),
          ),
        ),
        image,
      ]),
    );
  }
}
