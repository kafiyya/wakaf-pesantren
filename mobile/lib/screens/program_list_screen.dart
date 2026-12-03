import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../widgets/common.dart';
import '../widgets/program_card.dart';

class ProgramListScreen extends StatefulWidget {
  final int? categoryId;
  final String? title;
  const ProgramListScreen({super.key, this.categoryId, this.title});
  @override
  State<ProgramListScreen> createState() => _ProgramListScreenState();
}

class _ProgramListScreenState extends State<ProgramListScreen> {
  int? _cat;
  String _q = '';
  String _status = 'aktif';
  Timer? _debounce;
  late Future<List<Program>> _f;

  @override
  void initState() {
    super.initState();
    _cat = widget.categoryId;
    _f = _fetch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<List<Program>> _fetch() async {
    final d = await Api.get('programs', {'category_id': _cat, 'q': _q, 'status': _status});
    return asList(d).map((e) => Program(e)).toList();
  }

  void _reload() => setState(() => _f = _fetch());

  @override
  Widget build(BuildContext context) {
    final cats = context.watch<AppState>().categories;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? 'Program Wakaf')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            decoration: deco('Cari program', prefix: const Icon(Icons.search)),
            onChanged: (v) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 450), () {
                _q = v.trim();
                _reload();
              });
            },
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _chip('Aktif', _status == 'aktif', () {
                _status = 'aktif';
                _reload();
              }),
              _chip('Tercapai/Selesai', _status == 'selesai', () {
                _status = 'selesai';
                _reload();
              }),
              if (widget.categoryId == null) ...[
                const VerticalDivider(indent: 10, endIndent: 10),
                _chip('Semua kategori', _cat == null, () {
                  _cat = null;
                  _reload();
                }),
                ...cats.map((c) => _chip('${c['nama']}', _cat == toI(c['id']), () {
                      _cat = toI(c['id']);
                      _reload();
                    })),
              ],
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              _reload();
              try {
                await _f;
              } catch (_) {}
            },
            child: FutureView<List<Program>>(
              future: _f,
              onRetry: _reload,
              builder: (list) => list.isEmpty
                  ? ListView(children: const [SizedBox(height: 80), EmptyView('Program tidak ditemukan.')])
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: list.length,
                      itemBuilder: (_, i) => ProgramCard(list[i]),
                    ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
      );
}
