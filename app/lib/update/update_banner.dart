// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:02f4eabc0ff80056 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';
import '../version.dart';
import 'updater.dart';

String _mb(int bytes) => (bytes / 1e6).toStringAsFixed(1).replaceAll('.', ',');
String _hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// iOS, a sandboxed macOS build or a release without a file for this platform: the store or the release page.
bool _storeOnly(Updater u) => !canSelfInstall() || u.offer?.downloadUrl == null || u.offer?.signed == false;

/// A prototype published without a release signature: announced, downloaded by hand, never installed by the app.
bool _unsigned(Updater u) => u.offer?.signed == false;

/// What the main button does now, or null when there is nothing to press.
({String label, IconData icon, VoidCallback action})? _primary(Updater u) {
  final offer = u.offer;
  if (u.busy || u.phase == UpdatePhase.checking) return null;
  if (offer != null) {
    if (_storeOnly(u)) return (label: Platform.isIOS ? 'Abrir na App Store' : 'Transferir', icon: Icons.open_in_new_rounded, action: u.openStore);
    return switch (u.phase) {
      UpdatePhase.failed => (label: 'Tentar de novo', icon: Icons.refresh_rounded, action: u.install),
      UpdatePhase.needsPermission || UpdatePhase.waitingInstaller => (label: 'Instalar', icon: Icons.install_mobile_rounded, action: u.install),
      _ => (label: 'Atualizar agora', icon: Icons.download_rounded, action: u.install),
    };
  }
  return null;
}

/// Compact card at the top of the fleet (phone) while an update is available, installing, or just installed.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key, required this.updater});
  final Updater updater;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: updater,
        builder: (context, _) {
          final u = updater;
          if (u.updatedFrom != null) {
            return _BannerShell(
              icon: Icons.check_circle_rounded,
              colour: VigilColors.ok,
              title: 'Atualizado para $appVersion',
              subtitle: 'A versão ${u.updatedFrom} foi substituída e verificada.',
              trailing: IconButton(
                tooltip: 'Fechar',
                onPressed: u.dismissUpdated,
                icon: const Icon(Icons.close_rounded, size: 20, color: VigilColors.muted),
              ),
            );
          }
          final offer = u.offer;
          final show = offer != null &&
              (u.phase == UpdatePhase.available ||
                  u.busy ||
                  u.phase == UpdatePhase.failed ||
                  u.phase == UpdatePhase.needsPermission ||
                  u.phase == UpdatePhase.waitingInstaller);
          if (!show) return const SizedBox.shrink();
          final p = _primary(u);
          return _BannerShell(
            icon: u.phase == UpdatePhase.failed ? Icons.error_outline_rounded : Icons.system_update_alt_rounded,
            colour: u.phase == UpdatePhase.failed ? VigilColors.critical : VigilColors.gold,
            title: 'Vigil ${offer.version}',
            subtitle: _statusLine(u),
            trailing: p == null
                ? null
                : FilledButton(
                    onPressed: p.action,
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 16)),
                    child: Text(p.label == 'Atualizar agora' ? 'Atualizar' : p.label),
                  ),
            progress: u.busy ? (u.phase == UpdatePhase.downloading ? (u.progress ?? 0) : -1) : null,
          );
        },
      );
}

String _statusLine(Updater u) {
  final offer = u.offer;
  return switch (u.phase) {
    UpdatePhase.downloading => offer == null || offer.assetSize <= 0
        ? 'A transferir…'
        : 'A transferir ${_mb(u.received)} de ${_mb(offer.assetSize)} MB · ${((u.progress ?? 0) * 100).round()} %',
    UpdatePhase.verifying => 'A verificar a assinatura e o ficheiro…',
    UpdatePhase.installing => Platform.isAndroid ? 'A abrir o instalador do Android…' : 'A instalar · o Vigil fecha e volta a abrir sozinho',
    UpdatePhase.needsPermission || UpdatePhase.waitingInstaller => u.message ?? '',
    UpdatePhase.failed => u.message ?? 'A atualização falhou.',
    _ when u.updateReady => 'Atualização verificada e pronta a instalar.',
    _ when _unsigned(u) => 'Protótipo sem assinatura: transfira e instale à mão (a app não o instala sozinha).',
    _ => _storeOnly(u)
        ? (Platform.isIOS ? 'Disponível na App Store / TestFlight.' : 'Transfira a nova versão na página de versões.')
        : 'Nova versão disponível · ${offer != null && offer.assetSize > 0 ? '${_mb(offer.assetSize)} MB · ' : ''}assinada pela X Delta Core',
  };
}

class _BannerShell extends StatelessWidget {
  const _BannerShell({required this.icon, required this.colour, required this.title, required this.subtitle, this.trailing, this.progress});
  final IconData icon;
  final Color colour;
  final String title;
  final String subtitle;
  final Widget? trailing;

  /// null: no bar; -1: indeterminate; 0..1: determinate.
  final double? progress;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: VigilColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colour.withValues(alpha: 0.35)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: colour.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, size: 20, color: colour),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(subtitle, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: VigilColors.muted, height: 1.35)),
                ]),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ]),
          ),
          if (progress != null)
            LinearProgressIndicator(
              value: progress! < 0 ? null : progress,
              minHeight: 3,
              color: colour,
              backgroundColor: VigilColors.line,
            ),
        ]),
      );
}

/// The whole update section (phone Definições, desktop Definições, the "Atualizações" sheet): version, state,
/// the three steps while installing, and the actions: Atualizar agora, Procurar atualizações, versão anterior.
class UpdatePanel extends StatefulWidget {
  const UpdatePanel({super.key, required this.updater, this.background = VigilColors.surface});
  final Updater updater;
  final Color background;

  @override
  State<UpdatePanel> createState() => _UpdatePanelState();
}

class _UpdatePanelState extends State<UpdatePanel> {
  bool _canRollback = false;
  bool _confirmRollback = false;

  @override
  void initState() {
    super.initState();
    widget.updater.canRollback().then((v) {
      if (mounted) setState(() => _canRollback = v);
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.updater,
        builder: (context, _) {
          final u = widget.updater;
          final offer = u.offer;
          final (chip, chipColour) = switch (u.phase) {
            UpdatePhase.checking => ('A procurar…', VigilColors.muted),
            UpdatePhase.upToDate => ('Atualizado', VigilColors.ok),
            UpdatePhase.downloading || UpdatePhase.verifying || UpdatePhase.installing => ('A atualizar', VigilColors.gold),
            UpdatePhase.failed => (offer == null ? 'Sem resposta' : 'Falhou', VigilColors.critical),
            _ when offer != null => ('Nova versão', VigilColors.gold),
            _ => ('', VigilColors.muted),
          };
          final p = _primary(u);
          return Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: widget.background, borderRadius: BorderRadius.circular(20), border: Border.all(color: VigilColors.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const VigilMark(size: 40),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('XDC Vigil', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    SizedBox(height: 2),
                    Text('Versão $appVersion', style: TextStyle(fontFamily: monoFamily, fontSize: 12, color: VigilColors.muted)),
                  ]),
                ),
                if (chip.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: chipColour.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                    child: Text(chip, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: chipColour)),
                  ),
              ]),
              const SizedBox(height: 16),
              ..._body(u),
              if (u.installationNotice != null) Muted(u.installationNotice!),
              if (u.supportsAutomatic)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(Platform.isAndroid ? 'Preparar atualizações automaticamente' : 'Instalar atualizações automaticamente'),
                  subtitle: Platform.isAndroid ? const Text('A confirmação é feita no instalador do Android.') : null,
                  value: u.automatic,
                  onChanged: (value) async {
                    try {
                      await u.setAutomatic(value);
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Não foi possível guardar a preferência de atualização.')),
                        );
                      }
                    }
                  },
                ),
              const SizedBox(height: 16),
              if (p != null) ...[
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: p.action,
                    icon: Icon(p.icon, size: 20),
                    label: Text(p.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (!u.busy)
                SizedBox(
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: u.phase == UpdatePhase.checking ? null : () => u.check(quiet: false),
                    icon: u.phase == UpdatePhase.checking
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: VigilColors.gold))
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(u.phase == UpdatePhase.checking ? 'A procurar…' : 'Procurar atualizações'),
                  ),
                ),
              const SizedBox(height: 4),
              Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
                TextButton.icon(
                  onPressed: () => launchUrl(Uri.parse(releasesPage), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.article_outlined, size: 16),
                  label: const Text('Notas das versões'),
                ),
                if (_canRollback && !u.busy)
                  _confirmRollback
                      ? Row(mainAxisSize: MainAxisSize.min, children: [
                          TextButton(onPressed: () => setState(() => _confirmRollback = false), child: const Text('Cancelar')),
                          TextButton(
                            style: TextButton.styleFrom(foregroundColor: VigilColors.critical),
                            onPressed: u.rollback,
                            child: const Text('Voltar e reiniciar'),
                          ),
                        ])
                      : TextButton.icon(
                          onPressed: () => setState(() => _confirmRollback = true),
                          style: TextButton.styleFrom(foregroundColor: VigilColors.muted),
                          icon: const Icon(Icons.history_rounded, size: 16),
                          label: const Text('Voltar à versão anterior'),
                        ),
              ]),
            ]),
          );
        },
      );

  List<Widget> _body(Updater u) {
    final offer = u.offer;
    const soft = TextStyle(fontSize: 13, color: Color(0xFFC6CCC8), height: 1.45);
    if (u.updatedFrom != null && offer == null) {
      return [_Line(Icons.check_circle_rounded, VigilColors.ok, 'Atualizado da versão ${u.updatedFrom} para $appVersion.')];
    }
    if (offer == null) {
      return [
        switch (u.phase) {
          UpdatePhase.upToDate => _Line(Icons.verified_rounded, VigilColors.ok,
              'Tem a versão mais recente${u.lastChecked == null ? '' : ' · verificado às ${_hm(u.lastChecked!)}'}.'),
          UpdatePhase.failed => _Line(Icons.error_outline_rounded, VigilColors.critical, u.message ?? 'Não foi possível verificar.'),
          UpdatePhase.checking => const _Line(Icons.travel_explore_rounded, VigilColors.muted, 'A procurar uma versão nova assinada…'),
          _ when u.lastError != null => _Line(Icons.cloud_off_rounded, VigilColors.warn, 'A última verificação não correu: ${u.lastError}'),
          _ => _Line(Icons.schedule_rounded, VigilColors.muted,
              u.lastChecked == null ? 'O Vigil procura atualizações ao abrir e a cada 6 horas.' : 'Última verificação às ${_hm(u.lastChecked!)}.'),
        },
        const SizedBox(height: 10),
        Text(
          Platform.isIOS
              ? 'No iPhone as atualizações chegam pela App Store ou pelo TestFlight.'
              : 'Cada versão é assinada pela X Delta Core e verificada no aparelho antes de instalar.',
          style: const TextStyle(fontSize: 12, color: VigilColors.muted, height: 1.4),
        ),
      ];
    }
    final step = switch (u.phase) {
      UpdatePhase.downloading => 0,
      UpdatePhase.verifying => 1,
      UpdatePhase.installing || UpdatePhase.waitingInstaller => 2,
      _ => -1,
    };
    return [
      Text.rich(TextSpan(children: [
        const TextSpan(text: 'Versão ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        TextSpan(text: offer.version, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: VigilColors.gold)),
        if (offer.assetSize > 0) TextSpan(text: '   ${_mb(offer.assetSize)} MB', style: const TextStyle(fontSize: 12.5, color: VigilColors.muted)),
      ])),
      Text('Atualizar de $appVersion para ${offer.version}', style: const TextStyle(fontSize: 12.5, color: VigilColors.muted)),
      if (u.notes != null && u.notes!.isNotEmpty && u.phase != UpdatePhase.failed) ...[
        const SizedBox(height: 12),
        const Text('NOVIDADES', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: VigilColors.gold)),
        const SizedBox(height: 4),
        Text(u.notes!, maxLines: 8, overflow: TextOverflow.ellipsis, style: soft),
      ],
      const SizedBox(height: 6),
      if (step >= 0) ...[
        const SizedBox(height: 6),
        _Steps(current: step, progress: u.phase == UpdatePhase.downloading ? u.progress : null),
        const SizedBox(height: 10),
        Text(_statusLine(u), style: soft),
      ] else if (u.phase == UpdatePhase.failed)
        _Line(Icons.error_outline_rounded, VigilColors.critical, u.message ?? 'A atualização falhou. Nada foi alterado.')
      else if (u.phase == UpdatePhase.needsPermission)
        _Line(Icons.admin_panel_settings_outlined, VigilColors.warn, u.message ?? '')
      else
        Text(
          _unsigned(u)
              ? 'Esta versão foi publicada sem assinatura da X Delta Core, por isso o Vigil não a instala sozinho. '
                  'Transfira o ficheiro, instale-o por cima e os seus dados e emparelhamentos mantêm-se.'
              : _storeOnly(u)
              ? (Platform.isIOS ? 'Disponível na App Store / TestFlight.' : 'Transfira a nova versão na página de versões.')
              : Platform.isAndroid
                  ? 'O Vigil transfere e verifica a versão; o Android pede-lhe confirmação para instalar.'
                  : 'O Vigil transfere e verifica a versão, e abre a janela do instalador: fecha, instala e volta a abrir sozinho '
                      '(cerca de 10 segundos). Guarde o que estiver a fazer: o Vigil fecha durante a atualização. '
                      'Se a nova versão não arrancar, volta automaticamente à atual e os seus dados ficam intactos.',
          style: soft,
        ),
    ];
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.colour, this.text);
  final IconData icon;
  final Color colour;
  final String text;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 18, color: colour)),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13, height: 1.4))),
      ]);
}

/// Transferir · Verificar · Instalar, with the download progress on the first step.
class _Steps extends StatelessWidget {
  const _Steps({required this.current, this.progress});
  final int current;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    const labels = ['Transferir', 'Verificar', 'Instalar'];
    return Row(children: [
      for (var i = 0; i < labels.length; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: i < current ? 1 : (i > current ? 0 : (i == 0 ? progress : null)),
                minHeight: 5,
                color: i < current ? VigilColors.ok : VigilColors.gold,
                backgroundColor: VigilColors.line,
              ),
            ),
            const SizedBox(height: 6),
            Row(children: [
              if (i < current) const Icon(Icons.check_rounded, size: 13, color: VigilColors.ok),
              if (i < current) const SizedBox(width: 3),
              Text(labels[i],
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: i == current ? VigilColors.text : (i < current ? VigilColors.ok : VigilColors.muted))),
            ]),
          ]),
        ),
      ],
    ]);
  }
}

/// "Atualizações" as a bottom sheet (desktop settings button and phone shortcuts).
Future<void> showAboutUpdates(BuildContext context, Updater updater) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: VigilColors.background,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [UpdatePanel(updater: updater)]),
        ),
      ),
    );
