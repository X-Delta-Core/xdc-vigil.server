// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:885dfe76fbb09eb5 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import '../core/models.dart';
import '../theme.dart';

/// Photo of each machine type (`assets/servers/<kind>.jpg`, credits in `assets/servers/CREDITS.md`).
String serverPhotoAsset(HardwareKind k) => 'assets/servers/${k.wire}.jpg';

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

/// The machine's photo, cropped to fill a circle or a rounded rectangle.
class ServerPhoto extends StatelessWidget {
  const ServerPhoto(this.kind, {super.key, required this.size, this.circle = true, this.height});
  final HardwareKind kind;
  final double size;
  final bool circle;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      serverPhotoAsset(kind),
      width: size,
      height: height ?? size,
      fit: BoxFit.cover,
      // Decode at display size; the files are 1200 px wide.
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
      semanticLabel: hardwareKindLabel(kind),
      errorBuilder: (_, __, ___) => Container(width: size, height: height ?? size, color: VigilColors.line),
    );
    return circle ? ClipOval(child: image) : ClipRRect(borderRadius: BorderRadius.circular(14), child: image);
  }
}
