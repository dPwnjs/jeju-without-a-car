// 관리자 화면(web app/admin/page.tsx 를 옮김): 넘겨받은 고객이 개발자 없이 여행지 · 드라마 · 사용자를 관리합니다.
// 챗봇 계정 줄의 「관리자」 링크로 들어옵니다. 링크를 숨기는 것은 편의일 뿐, 서버가 주소마다 관리자인지 다시 막습니다.
import 'package:flutter/material.dart';

import '../admin.dart';
import '../app_scope.dart';
import '../controllers/admin_controller.dart';
import '../i18n_scope.dart';
import '../models/place.dart';
import '../theme.dart';
import '../widgets/chat_login.dart';
import '../widgets/state_views.dart';
import 'admin_drama_form_screen.dart';
import 'admin_spot_form_screen.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final access = scope.admin;
    final t = context.tr;
    return Scaffold(
      appBar: AppBar(title: Text(t.t('admin.title'))),
      body: SafeArea(
        top: false,
        child: CenteredBody(
          child: ListenableBuilder(
            listenable: access,
            builder: (context, _) => switch (access.kind) {
              AccessKind.signedOut => ListView(padding: const EdgeInsets.all(16), children: [
                  Text(t.t('admin.login.title'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(t.t('admin.login.why'), style: TextStyle(color: context.palette.stone)),
                  const SizedBox(height: 12),
                  ChatLogin(auth: scope.auth),
                ]),
              AccessKind.checking => LoadingView(message: t.t('admin.checking')),
              AccessKind.error => ErrorView(message: t.t(access.errorKey ?? 'admin.error.failed'), onRetry: access.retry),
              AccessKind.notAdmin => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.t('admin.notAdmin')),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: scope.auth.signOut, child: Text(t.t('admin.signOut'))),
                  ]),
                ),
              AccessKind.admin => _AdminBody(email: access.email),
            },
          ),
        ),
      ),
    );
  }
}

class _AdminBody extends StatefulWidget {
  const _AdminBody({required this.email});
  final String email;

  @override
  State<_AdminBody> createState() => _AdminBodyState();
}

class _AdminBodyState extends State<_AdminBody> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final email = widget.email;
    final t = context.tr;
    final c = context.palette;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 8, 4),
        child: Row(children: [
          Expanded(child: Text(t.t('admin.signedInAs', {'email': email}), style: TextStyle(fontSize: 13, color: c.stone))),
          TextButton(onPressed: AppScope.of(context).auth.signOut, child: Text(t.t('admin.signOut'))),
        ]),
      ),
      // 탭(web 과 같은 이름). AI 탭은 다음 단위에서 더합니다.
      // IndexedStack: 탭을 오가도 검색어 · 거르기 · 불러온 목록이 남게(web 은 숨김으로 둠)
      Container(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
        padding: const EdgeInsetsDirectional.only(start: 8),
        child: Row(children: [
          for (final (i, key) in ['admin.tabs.spots', 'admin.tabs.dramas', 'admin.tabs.users'].indexed)
            InkWell(
              key: Key('admin-tab-$i'),
              onTap: () => setState(() => _tab = i),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: _tab == i ? c.tangerine : Colors.transparent, width: 3)),
                ),
                child: Text(t.t(key), style: TextStyle(fontWeight: FontWeight.w600, color: _tab == i ? c.basalt : c.stone)),
              ),
            ),
        ]),
      ),
      Expanded(child: IndexedStack(index: _tab, children: [const AdminSpotsView(), const AdminDramasView(), AdminUsersView(myEmail: email)])),
    ]);
  }
}

/// 폼을 열고, 저장하면 목록에서 그 줄만 바꿔 끼우거나(수정) 맨 앞에 넣음(추가). 다시 받지 않습니다.
Future<void> openSpotForm(BuildContext context, AdminSpotsController ctl, [AdminSpot? spot]) async {
  final saved = await Navigator.of(context).push<AdminSpot>(MaterialPageRoute(builder: (_) => AdminSpotFormScreen(spot: spot)));
  if (saved == null) return;
  if (spot == null) {
    ctl.list.prepend(saved);
  } else {
    ctl.list.replace(saved);
  }
}

/// 여행지 탭: 추가 · 수정 · 검색 · 상태/지역 거르기 · 더 보기 · 숨김/다시 보이기 · 번역.
class AdminSpotsView extends StatefulWidget {
  const AdminSpotsView({super.key});

  @override
  State<AdminSpotsView> createState() => _AdminSpotsViewState();
}

class _AdminSpotsViewState extends State<AdminSpotsView> {
  AdminSpotsController? _ctl;
  final _q = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _ctl ??= AdminSpotsController(scope.api, scope.auth.getToken);
  }

  @override
  void dispose() {
    _ctl?.dispose();
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctl = _ctl!;
    final t = context.tr;
    return ListenableBuilder(
      listenable: ctl,
      builder: (context, _) => AdminListSection<AdminSpot>(
        list: ctl.list,
        query: _q,
        addLabel: t.t('admin.spots.add'),
        onAdd: () => openSpotForm(context, ctl),
        searchHint: t.t('admin.search.spots'),
        filters: [
          _Filter<HiddenChoice>(
            label: t.t('admin.filter.status'),
            value: ctl.shown,
            options: {
              HiddenChoice.all: t.t('admin.filter.all'),
              HiddenChoice.visible: t.t('admin.spots.visible'),
              HiddenChoice.hidden: t.t('admin.spots.hidden'),
            },
            onChanged: ctl.setShown,
          ),
          _Filter<String>(
            label: t.t('admin.filter.area'),
            value: ctl.area,
            options: {'all': t.t('admin.filter.all'), 'jeju': t.t('area.jeju'), 'seogwipo': t.t('area.seogwipo')},
            onChanged: ctl.setArea,
          ),
        ],
        row: (s) => _SpotRow(spot: s, ctl: ctl),
      ),
    );
  }
}

/// 커서 목록 화면 한 벌(web AdminList): 추가 단추 · 검색 · 거르기 · 불러오는 중/오류/결과 없음 · 줄들 · 더 보기.
class AdminListSection<T> extends StatelessWidget {
  const AdminListSection({
    super.key,
    required this.list,
    required this.query,
    this.addLabel = '',
    this.onAdd,
    required this.searchHint,
    required this.filters,
    required this.row,
  });
  final CursorListController<T> list;
  final TextEditingController query;
  final String addLabel, searchHint;
  final VoidCallback? onAdd; // 없으면 추가 단추를 안 그림(사용자 탭)
  final List<Widget> filters;
  final Widget Function(T) row;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final c = context.palette;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (onAdd != null) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton(onPressed: onAdd, child: Text('+ $addLabel')),
          ),
          const SizedBox(height: 12),
        ],
        Row(children: [
          Expanded(
            child: TextField(
              key: const Key('admin-search'),
              controller: query,
              maxLength: 100,
              textInputAction: TextInputAction.search,
              onSubmitted: list.search,
              decoration: InputDecoration(hintText: searchHint, counterText: '', isDense: true, border: const OutlineInputBorder()),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(onPressed: () => list.search(query.text), child: Text(t.t('admin.search'))),
        ]),
        const SizedBox(height: 8),
        if (filters.isNotEmpty) Wrap(spacing: 16, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: filters),
        const SizedBox(height: 8),
        if (list.status == ListStatus.loading) const LoadingView(),
        if (list.status == ListStatus.error) ErrorView(message: t.t(list.errorKey ?? 'admin.error.failed'), onRetry: list.reload),
        if (list.status == ListStatus.ready && list.items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Text(t.t('admin.empty'), textAlign: TextAlign.center, style: TextStyle(color: c.stone)),
          ),
        if (list.status == ListStatus.ready && list.items.isNotEmpty) ...[
          DecoratedBox(
            decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              for (final (i, item) in list.items.indexed) ...[
                if (i > 0) Divider(height: 1, color: c.line),
                row(item),
              ],
            ]),
          ),
          if (list.moreStatus == MoreStatus.error)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(t.t(list.errorKey ?? 'admin.error.failed'), textAlign: TextAlign.center, style: TextStyle(color: c.tangerine)),
            ),
          if (list.hasMore)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: OutlinedButton(
                  onPressed: list.moreStatus == MoreStatus.loading ? null : list.loadMore,
                  child: Text(t.t(list.moreStatus == MoreStatus.loading ? 'admin.loadingMore' : 'admin.more')),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _Filter<V> extends StatelessWidget {
  const _Filter({required this.label, required this.value, required this.options, required this.onChanged});
  final String label;
  final V value;
  final Map<V, String> options;
  final ValueChanged<V> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text(label, style: TextStyle(fontSize: 14, color: context.palette.stone)),
      const SizedBox(width: 8),
      DropdownButton<V>(
        value: value,
        items: [for (final e in options.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
        onChanged: (v) => v == null ? null : onChanged(v),
      ),
    ]);
  }
}

class _SpotRow extends StatelessWidget {
  const _SpotRow({required this.spot, required this.ctl});
  final AdminSpot spot;
  final AdminSpotsController ctl;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final c = context.palette;
    final p = spot.place;
    final translated = ctl.translated[spot.id];
    final error = ctl.rowError?.id == spot.id ? ctl.rowError!.key : null;
    return Opacity(
      opacity: spot.hidden ? 0.7 : 1,
      child: Padding(
        key: Key('spot-${spot.id}'),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Text.rich(TextSpan(children: [
                // 관리자 주소는 영어 원문 · 한국어 이름을 그대로 줍니다(번역 안 덮음).
                TextSpan(text: p.nameEn, style: TextStyle(fontWeight: FontWeight.w600, color: c.basalt)),
                const TextSpan(text: ' '),
                TextSpan(text: p.nameKo, locale: const Locale('ko'), style: TextStyle(color: c.stone)),
              ])),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: spot.hidden ? c.basalt : c.mist, borderRadius: BorderRadius.circular(99)),
              child: Text(t.t(spot.hidden ? 'admin.spots.hidden' : 'admin.spots.visible'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: spot.hidden ? c.mist : c.sea)),
            ),
          ]),
          Text('${p.id} · ${t.t(p.area == 'jeju' ? 'area.jeju' : 'area.seogwipo')}', style: TextStyle(fontSize: 13, color: c.stone)),
          if (translated != null)
            Text(t.tn('admin.spots.translated', translated), style: TextStyle(fontSize: 13, color: c.sea)),
          if (error != null) Text(t.t(error), style: TextStyle(fontSize: 13, color: c.tangerine)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton(onPressed: () => openSpotForm(context, ctl, spot), child: Text(t.t('admin.spots.edit'))),
            OutlinedButton(
              onPressed: ctl.translating != null ? null : () => ctl.translate(spot),
              child: Text(t.t(ctl.translating == spot.id ? 'admin.spots.translating' : 'admin.spots.translate')),
            ),
            OutlinedButton(
              onPressed: ctl.busy == spot.id ? null : () => ctl.toggleHidden(spot),
              child: Text(t.t(spot.hidden ? 'admin.spots.show' : 'admin.spots.hide')),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// 드라마 폼을 열고, 저장하면 그 줄만 바꿔 끼우거나(수정) 맨 앞에 넣음(추가).
Future<void> openDramaForm(BuildContext context, AdminDramasController ctl, [AdminDrama? drama]) async {
  final saved = await Navigator.of(context).push<AdminDrama>(MaterialPageRoute(builder: (_) => AdminDramaFormScreen(drama: drama)));
  if (saved == null) return;
  if (drama == null) {
    ctl.list.prepend(saved);
  } else {
    ctl.list.replace(saved);
  }
}

/// 드라마 탭: 추가 · 수정 · 검색 · 상태 거르기 · 숨김/다시 보이기. 촬영지 연결은 여행지 폼에서 합니다(여행지마다 여러 개).
class AdminDramasView extends StatefulWidget {
  const AdminDramasView({super.key});

  @override
  State<AdminDramasView> createState() => _AdminDramasViewState();
}

class _AdminDramasViewState extends State<AdminDramasView> {
  AdminDramasController? _ctl;
  final _q = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _ctl ??= AdminDramasController(scope.api, scope.auth.getToken);
  }

  @override
  void dispose() {
    _ctl?.dispose();
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctl = _ctl!;
    final t = context.tr;
    return ListenableBuilder(
      listenable: ctl,
      builder: (context, _) => AdminListSection<AdminDrama>(
        list: ctl.list,
        query: _q,
        addLabel: t.t('admin.dramas.add'),
        onAdd: () => openDramaForm(context, ctl),
        searchHint: t.t('admin.search.dramas'),
        filters: [
          _Filter<HiddenChoice>(
            label: t.t('admin.filter.status'),
            value: ctl.shown,
            options: {
              HiddenChoice.all: t.t('admin.filter.all'),
              HiddenChoice.visible: t.t('admin.spots.visible'),
              HiddenChoice.hidden: t.t('admin.spots.hidden'),
            },
            onChanged: ctl.setShown,
          ),
        ],
        row: (d) => _DramaRow(drama: d, ctl: ctl),
      ),
    );
  }
}

class _DramaRow extends StatelessWidget {
  const _DramaRow({required this.drama, required this.ctl});
  final AdminDrama drama;
  final AdminDramasController ctl;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final c = context.palette;
    final d = drama;
    final error = ctl.rowError?.id == d.id ? ctl.rowError!.key : null;
    return Opacity(
      opacity: d.hidden ? 0.7 : 1,
      child: Padding(
        key: Key('drama-${d.id}'),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Text.rich(TextSpan(children: [
                TextSpan(text: d.titleEn, style: TextStyle(fontWeight: FontWeight.w600, color: c.basalt)),
                const TextSpan(text: ' '),
                TextSpan(text: d.titleKo, locale: const Locale('ko'), style: TextStyle(color: c.stone)),
              ])),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: d.hidden ? c.basalt : c.mist, borderRadius: BorderRadius.circular(99)),
              child: Text(t.t(d.hidden ? 'admin.spots.hidden' : 'admin.spots.visible'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: d.hidden ? c.mist : c.sea)),
            ),
          ]),
          Text('${d.id} · ${t.t('admin.dramas.places', {'n': '${d.places}'})}', style: TextStyle(fontSize: 13, color: c.stone)),
          if (error != null) Text(t.t(error), style: TextStyle(fontSize: 13, color: c.tangerine)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton(onPressed: () => openDramaForm(context, ctl, d), child: Text(t.t('admin.spots.edit'))),
            OutlinedButton(
              onPressed: ctl.busy == d.id ? null : () => ctl.toggleHidden(d),
              child: Text(t.t(d.hidden ? 'admin.spots.show' : 'admin.spots.hide')),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// 사용자 탭(web AdminUsers): 이메일 검색 · 이용 정지/해제. 자기 계정은 「나」 표시만 하고 단추를 두지 않습니다.
class AdminUsersView extends StatefulWidget {
  const AdminUsersView({super.key, required this.myEmail});
  final String myEmail;

  @override
  State<AdminUsersView> createState() => _AdminUsersViewState();
}

class _AdminUsersViewState extends State<AdminUsersView> {
  AdminUsersController? _ctl;
  final _q = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _ctl ??= AdminUsersController(scope.api, scope.auth.getToken);
  }

  @override
  void dispose() {
    _ctl?.dispose();
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctl = _ctl!;
    return ListenableBuilder(
      listenable: ctl,
      builder: (context, _) => AdminListSection<AdminUser>(
        list: ctl.list,
        query: _q,
        searchHint: context.tr.t('admin.search.users'),
        filters: const [],
        row: (u) => _UserRow(user: u, ctl: ctl, me: u.email.toLowerCase() == widget.myEmail.toLowerCase()),
      ),
    );
  }
}

/// 날짜는 언어와 상관없이 2026-12-07 꼴(앱에 intl 이 없어서. web 은 Intl 로 고른 언어 꼴).
String adminDate(DateTime d) {
  final l = d.toLocal();
  return '${l.year}-${'${l.month}'.padLeft(2, '0')}-${'${l.day}'.padLeft(2, '0')}';
}

class _UserRow extends StatelessWidget {
  const _UserRow({required this.user, required this.ctl, required this.me});
  final AdminUser user;
  final AdminUsersController ctl;
  final bool me;

  Future<void> _toggle(BuildContext context) async {
    final t = context.tr;
    if (!user.suspended) {
      // 정지는 그 사람이 바로 로그인 못 하게 되므로 한 번 더 묻습니다(해제는 바로).
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(t.t('admin.users.confirmSuspend', {'email': user.email})),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.t('admin.form.cancel'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t.t('admin.users.suspend'))),
          ],
        ),
      );
      if (ok != true) return;
    }
    await ctl.toggleSuspended(user);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final c = context.palette;
    final u = user;
    final error = ctl.rowError?.id == u.id ? ctl.rowError!.key : null;
    final seen = u.lastSignInAt == null
        ? t.t('admin.users.never')
        : t.t('admin.users.lastSignIn', {'date': adminDate(u.lastSignInAt!)});
    return Padding(
      key: Key('user-${u.id}'),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              // 이메일은 늘 왼쪽→오른쪽 글자
              Text(u.email, textDirection: TextDirection.ltr, style: TextStyle(fontWeight: FontWeight.w600, color: c.basalt)),
              if (me)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: c.mist, borderRadius: BorderRadius.circular(6)),
                  child: Text(t.t('admin.users.you'), style: TextStyle(fontSize: 12, color: c.stone)),
                ),
            ]),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: u.suspended ? c.tangerine : c.mist, borderRadius: BorderRadius.circular(99)),
            child: Text(t.t(u.suspended ? 'admin.users.suspended' : 'admin.users.active'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: u.suspended ? Colors.white : c.sea)),
          ),
        ]),
        Text('${t.t('admin.users.joined', {'date': adminDate(u.createdAt)})} · $seen', style: TextStyle(fontSize: 13, color: c.stone)),
        if (error != null) Text(t.t(error), style: TextStyle(fontSize: 13, color: c.tangerine)),
        if (!me) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: ctl.busy == u.id ? null : () => _toggle(context),
            child: Text(t.t(u.suspended ? 'admin.users.unsuspend' : 'admin.users.suspend')),
          ),
        ],
      ]),
    );
  }
}
