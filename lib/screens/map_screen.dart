import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../core/licenses.dart';
import '../core/map_geometry.dart';
import '../core/marker_cluster.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../data/world_map.dart';
import '../l10n/strings.dart';
import '../models/filter_query.dart';
import '../models/locomotive.dart';
import '../state/app_state.dart';
import '../widgets/atlas_icon.dart';
import '../widgets/common.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/loco_row.dart';
import 'detail_screen.dart';

/// 지도 탭 — 남아 있는 차량이 지금 있는 곳을 찍는다.
///
/// 레이어 순서: 바다색 배경 → 육지 폴리곤 → (선택) 온라인 타일 → 마커.
/// 기본은 앱에 든 육지 폴리곤만 쓴다. 설정에서 '온라인 지도'를 켜면 타일이 위에 올라간다.
///
/// **상하는 막히고 좌우는 끝없이 돈다.**
/// - 상하: `CameraConstraint.containLatitude()` — 세계(±85.05°)의 위아래 끝이 화면 안으로
///   들어오지 못한다. 최소 줌은 세계의 세로가 화면 높이에 꼭 맞는 값(`MapGeometry.worldFitZoom`)
///   이라, 가장 멀리 축소하면 상하로는 전혀 움직이지 않고 좌우로만 돈다.
/// - 좌우: flutter_map 8 의 멀티 월드 — 경도 180° 를 넘으면 반대편으로 이어지고,
///   타일·육지 폴리곤·마커가 옆 세계에도 그려진다(따로 복제하지 않는다).
/// - 회전은 끈다. 기울어진 화면에서는 위도 제한이 귀퉁이를 못 막고, 이 앱에 회전은 필요 없다.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final query = context.select<AppState, FilterQuery>((a) => a.query);
    final items = context.read<AppState>().repo!.withLocation(query);
    final p = context.phrases;
    final places = KeepText(
      p.places(items.length),
      style: AtlasType.text(13, 18, tabular: true, color: context.colors.faint),
    );
    // 글자를 크게 쓰면 곳 수를 제목 아래로 내린다
    final below = MediaQuery.textScalerOf(context).scale(13) > 17;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TabHeader(
            title: context.t(Msg.tabMap),
            trailing: [
              if (!below) ...[places, const SizedBox(width: 8)],
              TextTap(
                p.filterButton(query.activeCount),
                strong: query.activeCount > 0,
                onTap: () => showFilterSheet(context),
              ),
            ],
          ),
          LineBelow(
            child: below
                ? Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 10), child: places)
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: ClipRect(
              child: LayoutBuilder(builder: (context, box) => _Map(items: items, size: box.biggest)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Map extends StatefulWidget {
  const _Map({required this.items, required this.size});
  final List<Locomotive> items;
  final Size size;

  @override
  State<_Map> createState() => _MapState();
}

class _MapState extends State<_Map> with SingleTickerProviderStateMixin {
  final _map = MapController();
  late final _zoom = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
  Animation<double>? _zooming;
  String? _selected;
  WorldMap? _world;

  /// 이 화면 거리(px) 안의 마커끼리 묶는다.
  static const double _clusterRadiusPx = 28;

  /// 묶은 표시 둘이 이보다 가까우면 위의 것이 밑의 숫자나 핀을 가려서 하나로 합친다. 테두리까지 숫자 표시는
  /// 지름이 28, 핀은 16 이다.
  static const double _clusterMergePx = 22;
  static const double _maxZoom = 12;

  /// 마커를 누를 수 있는 칸. 그림(12~24px)보다 넓다.
  static const double _touch = 36;

  /// 지도 자료의 남극은 남위 84.7° 에서 곧게 닫혀 있다. 지도 아래 끝에 바다 띠와 그 선이 남지 않게 육지색으로 덮는다.
  /// 이웃한 두 점의 경도 차이가 180° 를 넘으면 반대쪽으로 이어지므로 90° 마다 점을 둔다.
  static final _southCap = [
    for (var lon = -180.0; lon <= 180; lon += 90) LatLng(-84.65, lon),
    for (var lon = 180.0; lon >= -180; lon -= 90) LatLng(-MapGeometry.maxLatitude, lon),
  ];

  double get _minZoom => MapGeometry.worldFitZoom(widget.size.height);

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() {
      if (_zooming case final z?) _map.move(_map.camera.center, z.value);
    });
    WorldMap.load().then((w) {
      if (mounted) setState(() => _world = w);
    });
  }

  @override
  void dispose() {
    _zoom.dispose();
    _map.dispose();
    super.dispose();
  }

  static LatLng _latLngOf(double x, double y, double zoom) {
    final ll = MapProjection.unproject(x, y, zoom);
    return LatLng(ll.lat, ll.lon);
  }

  /// 확대·축소 단추 — 지금 가운데에서 한 단계.
  void _step(double by) {
    final from = _map.camera.zoom;
    _zooming = Tween(begin: from, end: (from + by).clamp(_minZoom, _maxZoom))
        .animate(CurvedAnimation(parent: _zoom, curve: Curves.easeOut));
    _zoom.forward(from: 0);
  }

  /// 묶음을 누르면 그 자리로 확대한다 — 구성원이 화면의 60% 안에 들어오는 줌, 최소 +1, 최대 [_maxZoom].
  /// 가장 크게 확대해도 한 묶음으로 남을 것(같은 박물관에 있는 차량)은 목록에서 고른다.
  void _openCluster(MarkerCluster<Locomotive> cluster, double zoom) {
    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    final w = MapGeometry.worldSizePx(zoom);
    for (final l in cluster.members) {
      final p = MapProjection.project(l.location!.lat!, l.location!.lon!, zoom);
      // 순환 경계를 넘는 묶음: 중심 기준으로 가까운 쪽에 놓고 잰다
      var dx = p.x - cluster.x;
      dx = ((dx + w / 2) % w + w) % w - w / 2;
      minX = math.min(minX, dx);
      maxX = math.max(maxX, dx);
      minY = math.min(minY, p.y);
      maxY = math.max(maxY, p.y);
    }
    final spread = math.max(maxX - minX, maxY - minY);
    if (spread * math.pow(2, _maxZoom - zoom) <= _clusterRadiusPx || zoom >= _maxZoom - 0.01) {
      _pickFrom(cluster.members);
      return;
    }
    final room = 0.6 * widget.size.shortestSide;
    final wanted = zoom + math.log(room / spread) / math.ln2;
    _map.move(
      _latLngOf(cluster.x, cluster.y, zoom),
      math.min(_maxZoom, math.max(zoom + 1, wanted)),
    );
  }

  /// 같은 자리에 있는 여러 량 — 시트에서 하나를 고르면 그 항목을 연다.
  Future<void> _pickFrom(List<Locomotive> members) async {
    final picked = await showAtlasSheet<Locomotive>(
      context,
      fit: true,
      builder: (context) => _SamePlace(members),
    );
    if (picked != null && mounted) await DetailScreen.push(context, picked.id);
  }

  Marker _pin(BuildContext context, Locomotive l) => Marker(
        point: LatLng(l.location!.lat!, l.location!.lon!),
        width: _touch,
        height: _touch,
        child: Semantics(
          button: true,
          label: [
            l.nameOf(context.lang),
            context.t(_PinKind.of(l.status).label),
            l.location!.nameOf(context.lang),
          ].join(', '),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _selected = l.id),
            child: Center(
              child: _PinMark(_PinKind.of(l.status), size: _selected == l.id ? 18 : 12, ring: 2),
            ),
          ),
        ),
      );

  Marker _clusterMarker(BuildContext context, MarkerCluster<Locomotive> k, double zoom) {
    final c = context.colors;
    return Marker(
      point: _latLngOf(k.x, k.y, zoom),
      width: _touch,
      height: _touch,
      child: Semantics(
        button: true,
        label: context.phrases.cluster(k.count),
        excludeSemantics: true,
        onTap: () => _openCluster(k, zoom),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _openCluster(k, zoom),
          child: Center(
            child: Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.ink,
                shape: BoxShape.circle,
                border: Border.all(color: c.bg, width: 2),
              ),
              child: Text(
                '${k.count}',
                textScaler: TextScaler.noScaling,
                style: AtlasType.text(12, 16, weight: FontWeight.w700, tabular: true, color: c.onInk),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final online = context.select<AppState, bool>((a) => a.onlineTiles);
    final selected = widget.items.where((l) => l.id == _selected).firstOrNull;

    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            // 최소 줌에서는 세로 위치가 하나뿐(위도 0 중심)이라 처음부터 거기서 시작한다
            initialCenter: const LatLng(0, MapGeometry.homeLongitude),
            initialZoom: _minZoom,
            minZoom: _minZoom,
            maxZoom: _maxZoom,
            backgroundColor: c.sea,
            backgroundGridOptions: null, // 8.4 부터 배경에 격자를 기본으로 그린다
            cameraConstraint: const CameraConstraint.containLatitude(),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onTap: (_, __) => setState(() => _selected = null),
          ),
          children: [
            if (_world case final world?)
              PolygonLayer(
                polygons: [
                  for (final ring in world.rings)
                    Polygon(points: ring, color: c.land, borderColor: c.coast, borderStrokeWidth: 0.5),
                  Polygon(points: _southCap, color: c.land),
                ],
              ),
            // 온라인 타일은 설정에서 켰을 때만 올린다(기본 꺼짐). 지켜야 할 것은 RELEASE.md 의 '지도 타일'에 있다.
            //
            // 타일 레이어는 배경을 칠하지 않으므로, 아직 안 온 자리에는 폴리곤 밑그림이 비쳐 보인다.
            if (online)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: appId,
              ),
            // 마커 — 카메라가 움직일 때마다 지금 줌의 화면 거리로 다시 묶는다. 고른 량은 묶지 않고
            // 늘 낱개로 위에 그린다(아래 줄이 가리키는 마커가 숫자 속으로 사라지지 않게).
            Builder(
              builder: (context) {
                final zoom = MapCamera.of(context).zoom;
                final clusters = clusterMarkers<Locomotive>(
                  widget.items.where((l) => l.id != selected?.id),
                  (l) => MapProjection.project(l.location!.lat!, l.location!.lon!, zoom),
                  radiusPx: _clusterRadiusPx,
                  mergePx: _clusterMergePx,
                  worldWidthPx: MapGeometry.worldSizePx(zoom),
                );
                return MarkerLayer(
                  markers: [
                    for (final k in clusters)
                      k.isSingle ? _pin(context, k.members.single) : _clusterMarker(context, k, zoom),
                    if (selected != null) _pin(context, selected),
                  ],
                );
              },
            ),
          ],
        ),
        if (widget.items.isEmpty)
          Positioned(
            left: 12,
            top: 12,
            right: 68,
            child: Align(
              alignment: Alignment.topLeft,
              child: _Panel(
                child: EmptyNote(
                  context.t(Msg.noPlaces),
                  action: context.t(Msg.resetFilter),
                  onAction: context.read<AppState>().clearFilters,
                  padding: const EdgeInsets.all(12),
                ),
              ),
            ),
          ),
        Positioned(right: 12, top: 12, child: _ZoomButtons(onStep: _step)),
        Positioned(
          left: 12,
          right: 10,
          bottom: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Flexible(child: _Legend()),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    // 공개 지도 타일을 쓸 때는 출처를 적어야 한다(ODbL)
                    child: Text(
                      online ? '© OpenStreetMap' : 'Natural Earth',
                      textScaler: TextScaler.noScaling,
                      style: AtlasType.text(10, 12, color: c.faint),
                    ),
                  ),
                ],
              ),
              if (selected != null)
                Padding(
                  padding: const EdgeInsets.only(right: 2, bottom: 12),
                  child: _Panel(child: _Picked(selected)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 지도 위에 얹는 상자 — 바탕색, 1px 테두리, 모서리 8. 그림자는 없다.
class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
        color: context.colors.bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: context.colors.chipEdge),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: const EdgeInsets.all(1), child: child),
      );
}

class _ZoomButtons extends StatelessWidget {
  const _ZoomButtons({required this.onStep});
  final ValueChanged<double> onStep;

  @override
  Widget build(BuildContext context) => _Panel(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconTap(
              label: context.t(Msg.zoomIn),
              onTap: () => onStep(1),
              child: const AtlasIcon(AtlasIcons.plus, size: 18),
            ),
            SizedBox(width: 44, height: 1, child: ColoredBox(color: context.colors.hairline)),
            IconTap(
              label: context.t(Msg.zoomOut),
              onTap: () => onStep(-1),
              child: const AtlasIcon(AtlasIcons.minus, size: 18),
            ),
          ],
        ),
      );
}

/// 고른 한 량. 누르면 항목을 연다.
class _Picked extends StatelessWidget {
  const _Picked(this.l);
  final Locomotive l;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => DetailScreen.push(context, l.id),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
              child: Row(
                children: [
                  LocoThumb(l),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KeepText(l.nameOf(context.lang), style: AtlasType.name(17, 23, color: c.ink)),
                        KeepText(l.location!.nameOf(context.lang),
                            style: AtlasType.text(13, 18, color: c.faint)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AtlasIcon(AtlasIcons.chevron, size: 16, color: c.faint),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 같은 자리에 있는 여러 량의 목록. 머리는 장소 이름이고, 이름이 서로 다르면 몇 량인지 적는다.
class _SamePlace extends StatelessWidget {
  const _SamePlace(this.members);
  final List<Locomotive> members;

  @override
  Widget build(BuildContext context) {
    final places = {for (final l in members) l.location!.nameOf(context.lang)};
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(0, 14, 0, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Semantics(
                header: true,
                child: KeepText(
                  places.length == 1 ? places.single : context.phrases.locomotives(members.length),
                  style: AtlasType.name(17, 24, color: context.colors.ink),
                ),
              ),
            ),
            for (final l in members) LocoRow(loco: l, right: 20, onTap: () => Navigator.of(context).pop(l)),
          ],
        ),
      ),
    );
  }
}

/// 마커의 모양 — 보존 상태를 색이 아니라 모양으로 가른다.
enum _PinKind {
  working(Msg.working),
  display(Msg.staticDisplay),
  restoration(Msg.underRestoration),
  replica(Msg.replica);

  const _PinKind(this.label);
  final Msg label;

  static _PinKind of(LocoStatus s) => switch (s) {
        LocoStatus.operational || LocoStatus.operable => working,
        LocoStatus.restoration => restoration,
        LocoStatus.replica => replica,
        LocoStatus.static_ || LocoStatus.scrapped => display,
      };
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _Panel(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, k) in _PinKind.values.indexed)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _PinMark(k, size: 10),
                        const SizedBox(width: 8),
                        Flexible(
                          child: KeepText(context.t(k.label),
                              style: AtlasType.text(12, 16, color: context.colors.sub)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

/// 마커 하나 — 채움(운행 가능), 빈 원(정태 보존), 반만 채움(복원 중), 빈 마름모(복제품).
/// [ring] 은 지도에서 배경과 떨어뜨리는 바탕색 테.
class _PinMark extends StatelessWidget {
  const _PinMark(this.kind, {required this.size, this.ring = 0});
  final _PinKind kind;
  final double size;
  final double ring;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size + ring * 2),
        painter: _PinPainter(kind, size, ring, context.colors.ink, context.colors.bg),
      );
}

class _PinPainter extends CustomPainter {
  const _PinPainter(this.kind, this.d, this.ring, this.ink, this.bg);
  final _PinKind kind;
  final double d;
  final double ring;
  final Color ink;
  final Color bg;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final fill = Paint()..color = ink;
    final hollow = Paint()..color = bg;
    if (kind == _PinKind.replica) {
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(math.pi / 4);
      final side = d * 0.9;
      Rect square(double s) => Rect.fromCenter(center: Offset.zero, width: s, height: s);
      canvas
        ..drawRect(square(side + ring * 2), hollow)
        ..drawRect(square(side), fill)
        ..drawRect(square(side - 4), hollow)
        ..restore();
      return;
    }
    final r = d / 2;
    canvas
      ..drawCircle(center, r + ring, hollow)
      ..drawCircle(center, r, fill);
    if (kind == _PinKind.working) return;
    canvas.drawCircle(center, r - 2, hollow);
    if (kind == _PinKind.restoration) {
      canvas.drawArc(Rect.fromCircle(center: center, radius: r - 1.5), math.pi / 2, math.pi, true, fill);
    }
  }

  @override
  bool shouldRepaint(_PinPainter old) =>
      old.kind != kind || old.d != d || old.ring != ring || old.ink != ink || old.bg != bg;
}
