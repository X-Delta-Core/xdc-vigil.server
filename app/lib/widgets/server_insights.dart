// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:66ff96f933b4ca25 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../core/models.dart';
import '../ui/charts.dart';
import '../ui/glass.dart';
import '../update/updater.dart';
import '../version.dart';

enum InsightTab {
  performance('Desempenho', Icons.speed_rounded),
  sites('Sites', Icons.public_rounded),
  processes('Processos', Icons.memory_rounded),
  system('Sistema', Icons.dns_rounded);

  const InsightTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Everything Keel tells Vigil about one server, in tabs: performance (history with ranges, CPU, memory, disk,
/// network, load, volumes), sites (search and filter), processes (search and sort) and system (machine,
/// updates). Shared by the phone/tablet server page and the desktop panel. Whatever Keel does not report is shown
/// as an honest empty state, never as a made-up number.
class ServerInsights extends StatefulWidget {
  const ServerInsights({super.key, required this.summary, required this.stale, this.initialTab = InsightTab.performance});

  final Summary summary;
  final bool stale;
  final InsightTab initialTab;

  @override
  State<ServerInsights> createState() => _ServerInsightsState();
}

class _ServerInsightsState extends State<ServerInsights> {
  late InsightTab _tab = widget.initialTab;
  String _copyLabel = 'Copiar resumo';

  Future<void> _copy() async {
    final s = widget.summary;
    final report = [
      s.name,
      if (widget.stale) 'Últimos dados disponíveis · servidor sem contacto',
      if (s.os.isNotEmpty) s.os,
      if (s.version.isNotEmpty) 'Keel ${s.version}',
      'CPU ${s.cpu.round()}% · Memória ${s.memory.percent.round()}% · Disco ${s.diskPercent.round()}%',
      'Rede · Receção ${formatRate(s.rx)} · Envio ${formatRate(s.tx)}',
      '${s.sitesPublished}/${s.sitesTotal} sites publicados · ${s.alerts} alertas',
    ].join('\n');
    try {
      await Clipboard.setData(ClipboardData(text: report));
      Haptics.confirm();
      if (mounted) setState(() => _copyLabel = 'Resumo copiado');
    } on PlatformException {
      if (mounted) setState(() => _copyLabel = 'Falha ao copiar · tentar de novo');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final s = widget.summary;
    final health = s.health;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GlassCard(
        label: healthSentence(s),
        tint: health == Health.ok ? null : t.health(health),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            StatusBadge(
              health: widget.stale ? Health.unknown : health,
              label: widget.stale ? 'Últimos dados' : switch (health) { Health.ok => 'Saudável', Health.warn => 'Atenção', Health.critical => 'Crítico', Health.unknown => 'Sem dados' },
            ),
            const Spacer(),
            Flexible(child: Text('ligado há ${formatUptime(s.uptime)}', textAlign: TextAlign.end, style: VigilType.caption.copyWith(color: t.muted))),
          ]),
          const SizedBox(height: 10),
          Text(healthSentence(s), style: VigilType.headline.copyWith(color: t.text, fontSize: 16)),
        ]),
      ),
      const SizedBox(height: 14),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final tab in InsightTab.values) ...[
            GlassChip(label: tab.label, icon: tab.icon, selected: _tab == tab, onTap: () => setState(() => _tab = tab)),
            const SizedBox(width: 8),
          ],
        ]),
      ),
      const SizedBox(height: 12),
      AnimatedSwitcher(
        duration: reducedMotion(context) ? Duration.zero : const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: SlideTransition(position: Tween(begin: const Offset(0, .03), end: Offset.zero).animate(animation), child: child)),
        child: KeyedSubtree(
          key: ValueKey(_tab),
          child: switch (_tab) {
            InsightTab.performance => PerformancePane(summary: s),
            InsightTab.sites => SitesPane(summary: s),
            InsightTab.processes => ProcessesPane(summary: s),
            InsightTab.system => SystemPane(summary: s, onCopy: _copy, copyLabel: _copyLabel),
          },
        ),
      ),
    ]);
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, required this.value, this.sub, this.percent, this.spark, this.sparkColour});
  final IconData icon;
  final String title;
  final String value;
  final String? sub;
  final double? percent;
  final List<double>? spark;
  final Color? sparkColour;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final hot = (percent ?? 0) >= 85;
    return GlassCard(
      label: '$title $value${sub == null ? '' : ', $sub'}',
      padding: const EdgeInsets.all(14),
      tint: hot ? t.warn : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 16, color: hot ? t.warn : t.accent),
          const SizedBox(width: 6),
          Expanded(child: Text(title.toUpperCase(), overflow: TextOverflow.ellipsis, style: VigilType.overline.copyWith(color: t.muted, fontSize: 10.5))),
        ]),
        const SizedBox(height: 6),
        Text(value, style: VigilType.title.copyWith(color: t.text, fontSize: 21)),
        if (sub != null) Text(sub!, style: VigilType.caption.copyWith(color: t.muted)),
        if (spark != null && spark!.length > 1) ...[const SizedBox(height: 6), Sparkline(values: spark!, colour: sparkColour ?? t.accent)],
      ]),
    );
  }
}

/// Two columns on phones and four on wide windows; each cell as tall as its content.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final cols = box.maxWidth >= 720 ? 4 : (box.maxWidth >= 420 ? 3 : 2);
        const gap = 10.0;
        final w = (box.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [for (final c in children) SizedBox(width: w, child: c)]);
      });
}

class PerformancePane extends StatelessWidget {
  const PerformancePane({super.key, required this.summary});
  final Summary summary;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final s = summary;
    final h = s.history;
    final load = s.load;
    final cores = s.host.cores;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GlassCard(child: HistoryChart(history: h)),
      const SizedBox(height: 12),
      _TileGrid(children: [
        _Tile(
          icon: Icons.developer_board_rounded,
          title: 'CPU',
          value: '${s.cpu.round()} %',
          sub: cores > 0 ? '$cores ${cores == 1 ? 'núcleo' : 'núcleos'}' : 'núcleos não reportados',
          percent: s.cpu,
          spark: [for (final p in h) p.cpu],
        ),
        _Tile(
          icon: Icons.memory_rounded,
          title: 'Memória',
          value: '${s.memory.percent.round()} %',
          sub: '${formatBytes(s.memory.used)} de ${formatBytes(s.memory.total)}',
          percent: s.memory.percent,
          spark: [for (final p in h) p.memory],
          sparkColour: t.info,
        ),
        _Tile(
          icon: Icons.storage_rounded,
          title: 'Disco',
          value: '${s.disk.percent.round()} %',
          sub: '${formatBytes(s.disk.used)} de ${formatBytes(s.disk.total)}',
          percent: s.disk.percent,
          spark: [for (final p in h) p.disk],
          sparkColour: t.ok,
        ),
        _Tile(
          icon: Icons.swap_vert_rounded,
          title: 'Rede',
          value: formatRate(s.rx + s.tx),
          sub: '↓ ${formatRate(s.rx)} · ↑ ${formatRate(s.tx)}',
        ),
        _Tile(
          icon: Icons.align_vertical_bottom_rounded,
          title: 'Carga média',
          value: load.isEmpty ? '—' : load.first.toStringAsFixed(2),
          sub: load.isEmpty ? 'não disponível neste sistema' : '1 / 5 / 15 min: ${load.map((v) => v.toStringAsFixed(2)).join(' · ')}',
        ),
        if (s.swap != null)
          _Tile(icon: Icons.layers_rounded, title: 'Swap', value: '${s.swap!.percent.round()} %', sub: '${formatBytes(s.swap!.used)} de ${formatBytes(s.swap!.total)}', percent: s.swap!.percent),
        if (s.diskRead != null && s.diskWrite != null)
          _Tile(icon: Icons.save_alt_rounded, title: 'E/S de disco', value: formatRate(s.diskRead! + s.diskWrite!), sub: 'ler ${formatRate(s.diskRead!)} · escrever ${formatRate(s.diskWrite!)}'),
      ]),
      if (s.perCpu.length > 1) ...[
        const GlassOverline('Núcleos'),
        GlassCard(child: _Cores(values: s.perCpu)),
      ],
      if (s.host.disks.isNotEmpty) ...[
        const GlassOverline('Volumes'),
        GlassCard(
          child: Column(children: [
            for (var i = 0; i < s.host.disks.length; i++) ...[
              if (i > 0) const SizedBox(height: 14),
              UsageBar(
                label: '${s.host.disks[i].mount}${s.host.disks[i].filesystem.isEmpty ? '' : ' · ${s.host.disks[i].filesystem}'}',
                percent: s.host.disks[i].percent,
                detail: '${formatBytes(s.host.disks[i].used)} de ${formatBytes(s.host.disks[i].total)}',
                colour: t.ok,
              ),
            ],
          ]),
        ),
      ],
      const GlassOverline('Temperaturas'),
      const EmptyNote(
        icon: Icons.thermostat_rounded,
        title: 'Temperaturas não reportadas',
        text: 'O Keel não envia sensores de temperatura ao Vigil. Quando enviar, aparecem aqui.',
      ),
    ]);
  }
}

class _Cores extends StatelessWidget {
  const _Cores({required this.values});
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return Semantics(
      label: 'Uso por núcleo: ${[for (var i = 0; i < values.length; i++) 'núcleo ${i + 1} ${values[i].round()} %'].join(', ')}',
      child: ExcludeSemantics(
        child: SizedBox(
          height: 64,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final v in values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1.5),
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: (v / 100).clamp(.04, 1),
                          child: DecoratedBox(decoration: BoxDecoration(color: v >= 85 ? t.warn : t.accent, borderRadius: BorderRadius.circular(3))),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

String siteStatus(SiteSummary site) => switch (site.restartStatus) {
      'queued' => 'Reinício em fila',
      'running' => 'A reiniciar',
      'success' => 'Reinício concluído',
      'failed' => 'Reinício falhou',
      _ => site.published ? 'Publicado' : 'Por publicar',
    };

class SitesPane extends StatefulWidget {
  const SitesPane({super.key, required this.summary});
  final Summary summary;

  @override
  State<SitesPane> createState() => _SitesPaneState();
}

class _SitesPaneState extends State<SitesPane> {
  String _query = '';
  int _filter = 0; // 0 all, 1 published, 2 unpublished

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final all = widget.summary.sites;
    final shown = [
      for (final s in all)
        if (s.name.toLowerCase().contains(_query) && (_filter == 0 || (_filter == 1) == s.published)) s,
    ];
    final published = all.where((s) => s.published).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _SearchBox(hint: 'Procurar sites', onChanged: (v) => setState(() => _query = v.trim().toLowerCase())),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 4, children: [
        GlassChip(label: 'Todos', count: all.length, selected: _filter == 0, onTap: () => setState(() => _filter = 0)),
        GlassChip(label: 'Publicados', count: published, selected: _filter == 1, onTap: () => setState(() => _filter = 1)),
        GlassChip(label: 'Por publicar', count: all.length - published, selected: _filter == 2, onTap: () => setState(() => _filter = 2)),
      ]),
      const SizedBox(height: 12),
      if (all.isEmpty)
        const EmptyNote(icon: Icons.public_off_rounded, title: 'Sem sites', text: 'Este servidor não tem projetos no Keel.')
      else if (shown.isEmpty)
        const EmptyNote(icon: Icons.search_off_rounded, title: 'Nenhum site corresponde', text: 'Mude a pesquisa ou o filtro.')
      else
        for (final site in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              radius: 18,
              label: '${site.name}, ${siteStatus(site)}',
              child: Row(children: [
                Icon(site.published ? Icons.public_rounded : Icons.language_outlined, size: 20, color: site.published ? t.ok : t.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(site.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: VigilType.callout.copyWith(color: t.text, fontWeight: FontWeight.w800)),
                    if (site.deployedAt != null)
                      Text(
                        'Último deploy · ${MaterialLocalizations.of(context).formatShortDate(DateTime.fromMillisecondsSinceEpoch((site.deployedAt! * 1000).round()))}',
                        style: VigilType.caption.copyWith(color: t.muted),
                      ),
                  ]),
                ),
                const SizedBox(width: 8),
                Text(siteStatus(site), style: VigilType.caption.copyWith(color: t.muted, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
      const GlassOverline('Visitas e tráfego'),
      const EmptyNote(
        icon: Icons.query_stats_rounded,
        title: 'Visitas não reportadas',
        text: 'A API que o Keel dá ao Vigil só inclui o estado e o último deploy de cada site. Pedidos, visitantes únicos, códigos de estado, páginas mais vistas, tempo de resposta e disponibilidade ficam no painel do Keel (Abrir Keel).',
      ),
    ]);
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return GlassSurface(
      radius: 24,
      shadow: false,
      child: SizedBox(
        height: 48,
        child: Row(children: [
          const SizedBox(width: 16),
          Icon(Icons.search_rounded, size: 20, color: t.muted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              style: VigilType.body.copyWith(color: t.text),
              cursorColor: t.accent,
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: VigilType.body.copyWith(color: t.muted),
              ),
            ),
          ),
          const SizedBox(width: 16),
        ]),
      ),
    );
  }
}

class ProcessesPane extends StatefulWidget {
  const ProcessesPane({super.key, required this.summary});
  final Summary summary;

  @override
  State<ProcessesPane> createState() => _ProcessesPaneState();
}

class _ProcessesPaneState extends State<ProcessesPane> {
  String _query = '';
  bool _byMemory = false;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final s = widget.summary;
    final list = [for (final p in s.processes) if (p.name.toLowerCase().contains(_query) || '${p.pid}'.contains(_query)) p]
      ..sort((a, b) => _byMemory ? b.memory.compareTo(a.memory) : b.cpu.compareTo(a.cpu));
    final maxCpu = s.processes.isEmpty ? 1.0 : s.processes.map((p) => p.cpu).reduce((a, b) => a > b ? a : b).clamp(1, 1000).toDouble();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (s.processCount != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text('${s.processCount} processos em execução; o Keel envia os ${s.processes.length} que mais recursos usam.', style: VigilType.caption.copyWith(color: t.muted)),
        ),
      _SearchBox(hint: 'Procurar por nome ou PID', onChanged: (v) => setState(() => _query = v.trim().toLowerCase())),
      const SizedBox(height: 10),
      Wrap(spacing: 8, children: [
        GlassChip(label: 'Por CPU', selected: !_byMemory, onTap: () => setState(() => _byMemory = false)),
        GlassChip(label: 'Por memória', selected: _byMemory, onTap: () => setState(() => _byMemory = true)),
      ]),
      const SizedBox(height: 12),
      if (s.processes.isEmpty)
        const EmptyNote(icon: Icons.memory_rounded, title: 'Sem processos', text: 'O Keel não enviou a lista de processos.')
      else if (list.isEmpty)
        const EmptyNote(icon: Icons.search_off_rounded, title: 'Nenhum processo corresponde', text: 'Mude a pesquisa.')
      else
        for (final p in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              radius: 18,
              label: '${p.name}, PID ${p.pid}, CPU ${p.cpu.toStringAsFixed(1)} %, ${formatBytes(p.memory)}',
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: Text(p.name, overflow: TextOverflow.ellipsis, style: VigilType.callout.copyWith(color: t.text, fontWeight: FontWeight.w800))),
                  Text('${p.cpu.toStringAsFixed(1)} % CPU', style: VigilType.caption.copyWith(color: t.textSoft, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: Stack(children: [
                    Container(height: 5, color: t.track),
                    FractionallySizedBox(widthFactor: (p.cpu / maxCpu).clamp(0, 1), child: Container(height: 5, color: t.accent)),
                  ]),
                ),
                const SizedBox(height: 6),
                Text('PID ${p.pid} · ${formatBytes(p.memory)}', style: VigilType.caption.copyWith(color: t.muted)),
              ]),
            ),
          ),
      const GlassOverline('Contentores'),
      const EmptyNote(
        icon: Icons.view_in_ar_rounded,
        title: 'Contentores não reportados',
        text: 'O Keel não envia a lista de contentores ao Vigil. Está no painel do Keel.',
      ),
    ]);
  }
}

class SystemPane extends StatelessWidget {
  const SystemPane({super.key, required this.summary, required this.onCopy, required this.copyLabel});
  final Summary summary;
  final VoidCallback onCopy;
  final String copyLabel;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final s = summary;
    final updater = AppScope.of(context).updater;
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Semantics(
            label: '$k: $v',
            child: ExcludeSemantics(
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 110, child: Text(k, style: VigilType.callout.copyWith(color: t.muted))),
                Expanded(child: Text(v, style: VigilType.callout.copyWith(color: t.text, fontWeight: FontWeight.w700))),
              ]),
            ),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GlassCard(
        child: Column(children: [
          row('Sistema', s.os.isEmpty ? 'não reportado' : s.os),
          if (s.host.kernel.isNotEmpty) row('Kernel', s.host.kernel),
          if (s.host.arch.isNotEmpty) row('Arquitetura', s.host.arch),
          if (s.host.cpuName.isNotEmpty) row('Processador', s.host.cpuName),
          if (s.host.cores > 0) row('Núcleos', '${s.host.cores}'),
          row('Keel', s.version.isEmpty ? 'não reportado' : s.version),
          row('Ligado há', formatUptime(s.uptime)),
          row('Sites', '${s.sitesPublished} de ${s.sitesTotal} publicados'),
        ]),
      ),
      const GlassOverline('Atualizações'),
      ListenableBuilder(
        listenable: updater,
        builder: (context, _) {
          final (icon, title, text, colour) = switch (updater.phase) {
            UpdatePhase.available => (Icons.system_update_alt_rounded, 'Nova versão ${updater.offer?.version ?? ''}', updater.offer?.signed == false ? 'Protótipo sem assinatura: transfira em Definições › Atualizações e instale à mão.' : 'Assinatura verificada com a chave da X Delta Core. Instale em Definições › Atualizações.', t.accent),
            UpdatePhase.upToDate => (Icons.verified_rounded, 'Vigil $appVersion está atualizado', 'Última verificação assinada ${updater.lastChecked == null ? 'agora' : 'às ${TimeOfDay.fromDateTime(updater.lastChecked!).format(context)}'}.', t.ok),
            UpdatePhase.failed => (Icons.error_outline_rounded, 'Verificação falhou', updater.message ?? 'Tente de novo mais tarde.', t.crit),
            _ => (Icons.verified_outlined, 'Vigil $appVersion', updater.enabled ? 'Atualizações assinadas ativas; ainda sem resultado de verificação.' : 'Esta versão não verifica atualizações (sem chave de lançamento ou modo demonstração).', t.muted),
          };
          return GlassCard(
            label: '$title. $text',
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 24, color: colour),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: VigilType.headline.copyWith(color: t.text, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(text, style: VigilType.callout.copyWith(color: t.muted)),
                ]),
              ),
            ]),
          );
        },
      ),
      const SizedBox(height: 10),
      const EmptyNote(
        icon: Icons.inventory_2_outlined,
        title: 'Atualizações do servidor não reportadas',
        text: 'O Keel não envia ao Vigil os pacotes nem as atualizações do sistema pendentes deste servidor. Veja-as no painel do Keel.',
      ),
      const SizedBox(height: 12),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: GlassButton(label: copyLabel, icon: Icons.copy_rounded, compact: true, onTap: onCopy),
      ),
    ]);
  }
}
