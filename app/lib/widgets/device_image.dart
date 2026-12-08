// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:885dfe76fbb09eb5 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/models.dart';

/// Machine illustrations (canvas: Device). 120x90 viewBox, drawn in the X Delta Core palette.
const Map<DeviceKind, String> _svg = {
  DeviceKind.laptop: '''<svg viewBox="0 0 120 90" fill="none" xmlns="http://www.w3.org/2000/svg">
<rect x="22" y="10" width="76" height="52" rx="4.5" fill="#111518" stroke="#C9CED0" stroke-width="1.2"/>
<rect x="26.5" y="14.5" width="67" height="43" rx="1.5" fill="#07090A"/>
<path d="M31 48 L40 42 L48 45 L57 34 L66 38 L75 28 L88 31" stroke="#DFBD72" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="53" y="12" width="14" height="2" rx="1" fill="#2B3338"/>
<path d="M10 64 H110 L104 73 Q103 75 100 75 H20 Q17 75 16 73 Z" fill="#1A1F22" stroke="#C9CED0" stroke-width="1.2" stroke-linejoin="round"/>
<rect x="50" y="64" width="20" height="2.4" rx="1.2" fill="#2B3338"/></svg>''',
  DeviceKind.mini: '''<svg viewBox="0 0 120 90" fill="none" xmlns="http://www.w3.org/2000/svg">
<ellipse cx="60" cy="72" rx="44" ry="6" fill="#DFBD72" fill-opacity=".08"/>
<path d="M16 42 L60 27 L104 42 L60 57 Z" fill="#22292D" stroke="#C9CED0" stroke-width="1.2" stroke-linejoin="round"/>
<path d="M16 42 L60 57 L60 67 L16 52 Z" fill="#161B1E" stroke="#C9CED0" stroke-width="1.2" stroke-linejoin="round"/>
<path d="M60 57 L104 42 L104 52 L60 67 Z" fill="#0F1315" stroke="#C9CED0" stroke-width="1.2" stroke-linejoin="round"/>
<ellipse cx="60" cy="42" rx="9" ry="3.2" stroke="#DFBD72" stroke-opacity=".55" stroke-width="1"/>
<circle cx="28" cy="51" r="1.4" fill="#9DC9B2"/></svg>''',
  DeviceKind.desktop: '''<svg viewBox="0 0 120 90" fill="none" xmlns="http://www.w3.org/2000/svg">
<rect x="8" y="10" width="74" height="48" rx="3.5" fill="#111518" stroke="#C9CED0" stroke-width="1.2"/>
<rect x="12" y="14" width="66" height="40" rx="1.5" fill="#07090A"/>
<rect x="17" y="19" width="26" height="15" rx="1.5" fill="#DFBD72" fill-opacity=".22" stroke="#DFBD72" stroke-opacity=".6"/>
<rect x="46" y="19" width="27" height="15" rx="1.5" fill="#1A1F22"/>
<rect x="17" y="37" width="56" height="12" rx="1.5" fill="#1A1F22"/>
<rect x="40" y="58" width="10" height="9" fill="#1A1F22" stroke="#C9CED0" stroke-width="1.2"/>
<rect x="28" y="67" width="34" height="4" rx="2" fill="#1A1F22" stroke="#C9CED0" stroke-width="1.2"/>
<rect x="90" y="18" width="22" height="55" rx="2.5" fill="#15191C" stroke="#C9CED0" stroke-width="1.2"/>
<path d="M95 26 H107 M95 30 H107 M95 34 H107" stroke="#2B3338" stroke-width="1.4" stroke-linecap="round"/>
<circle cx="101" cy="64" r="2.2" stroke="#DFBD72" stroke-width="1.2"/></svg>''',
  DeviceKind.rack: '''<svg viewBox="0 0 120 90" fill="none" xmlns="http://www.w3.org/2000/svg">
<rect x="14" y="12" width="92" height="19" rx="3" fill="#15191C" stroke="#C9CED0" stroke-width="1.2"/>
<rect x="14" y="35" width="92" height="19" rx="3" fill="#15191C" stroke="#C9CED0" stroke-width="1.2"/>
<rect x="14" y="58" width="92" height="19" rx="3" fill="#15191C" stroke="#C9CED0" stroke-width="1.2"/>
<path d="M21 19 V24 M25 19 V24 M29 19 V24 M33 19 V24 M21 42 V47 M25 42 V47 M29 42 V47 M33 42 V47 M21 65 V70 M25 65 V70 M29 65 V70 M33 65 V70" stroke="#2B3338" stroke-width="1.6" stroke-linecap="round"/>
<rect x="44" y="19.5" width="30" height="4" rx="2" fill="#1E2529"/>
<rect x="44" y="42.5" width="30" height="4" rx="2" fill="#1E2529"/>
<rect x="44" y="65.5" width="30" height="4" rx="2" fill="#1E2529"/>
<circle cx="92" cy="21.5" r="2" fill="#9DC9B2"/><circle cx="99" cy="21.5" r="2" fill="#DFBD72"/>
<circle cx="92" cy="44.5" r="2" fill="#9DC9B2"/><circle cx="99" cy="44.5" r="2" fill="#2B3338"/>
<circle cx="92" cy="67.5" r="2" fill="#9DC9B2"/><circle cx="99" cy="67.5" r="2" fill="#DFBD72"/></svg>''',
  DeviceKind.vps: '''<svg viewBox="0 0 120 90" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M33 70 C20 70 15 60 18 52 C21 44 29 42 34 43 C36 28 48 20 61 21 C74 22 83 31 85 42 C95 41 104 48 104 57 C104 65 98 70 89 70 Z" fill="#111518" stroke="#C9CED0" stroke-width="1.2" stroke-linejoin="round"/>
<rect x="44" y="40" width="34" height="10" rx="2" fill="#1A1F22" stroke="#DFBD72" stroke-opacity=".6"/>
<rect x="44" y="53" width="34" height="10" rx="2" fill="#1A1F22" stroke="#DFBD72" stroke-opacity=".6"/>
<circle cx="72" cy="45" r="1.6" fill="#9DC9B2"/><circle cx="72" cy="58" r="1.6" fill="#9DC9B2"/>
<path d="M48 45 H60 M48 58 H60" stroke="#2B3338" stroke-width="1.6" stroke-linecap="round"/></svg>''',
  DeviceKind.board: '''<svg viewBox="0 0 120 90" fill="none" xmlns="http://www.w3.org/2000/svg">
<rect x="14" y="18" width="92" height="56" rx="5" fill="#141A17" stroke="#C9CED0" stroke-width="1.2"/>
<rect x="44" y="34" width="24" height="24" rx="2" fill="#1E2529" stroke="#DFBD72" stroke-opacity=".7"/>
<rect x="76" y="30" width="14" height="10" rx="1.5" fill="#1E2529"/>
<rect x="76" y="46" width="14" height="10" rx="1.5" fill="#1E2529"/>
<path d="M20 24 H100 M20 24 V68" stroke="#DFBD72" stroke-opacity=".35" stroke-dasharray="2 3"/>
<path d="M68 46 H76 M56 34 V28 H76" stroke="#DFBD72" stroke-opacity=".5"/>
<circle cx="22" cy="66" r="2" fill="#9DC9B2"/></svg>''',
};

String deviceKindLabel(DeviceKind k) => switch (k) {
      DeviceKind.laptop => 'Portátil',
      DeviceKind.mini => 'Mac mini',
      DeviceKind.desktop => 'Desktop',
      DeviceKind.rack => 'Servidor em rack',
      DeviceKind.vps => 'VPS',
      DeviceKind.board => 'Placa',
    };

class DeviceImage extends StatelessWidget {
  const DeviceImage(this.kind, {super.key, this.width = 120});
  final DeviceKind kind;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: width * 0.75,
        child: SvgPicture.string(_svg[kind]!, semanticsLabel: deviceKindLabel(kind)),
      );
}
