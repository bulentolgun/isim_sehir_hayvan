// ==========================================
// BÖLÜM 1: KÜTÜPHANELER VE İÇE AKTARMALAR (IMPORTS)
// ==========================================
import 'package:flutter/material.dart';
import '../database/database_manifest.dart';
import '../l10n/app_localizations.dart';
import '../services/game_leaderboard.dart';
import '../widgets/game_ui_text.dart';
import '../widgets/leaderboard_player_rank_banner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ==========================================
// BÖLÜM 2: BİR KELİME BİR İŞLEM LİDERLİK TABLOSU SAYFASI
// ==========================================
class KelimeIslemLeaderboardPage extends StatefulWidget {
  final String oyuncuAdi;
  final String language;

  const KelimeIslemLeaderboardPage({
    super.key,
    required this.oyuncuAdi,
    this.language = 'tr',
  });

  @override
  State<KelimeIslemLeaderboardPage> createState() =>
      _KelimeIslemLeaderboardPageState();
}
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================

// ==========================================
// BÖLÜM 3: SIRALAMA SEKMELERİ VE CANLI FIRESTORE LİSTESİ
// ==========================================
class _KelimeIslemLeaderboardPageState
    extends State<KelimeIslemLeaderboardPage> {
  static const Color purple = Color(0xFF00897B);
  static const Color ink = Color(0xFF0F3D3E);

  String _seciliSiralama = 'toplamPuan';

  GameUiText get _ui => GameUiText.of(context);
  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  Widget _siraRozeti(int sira) {
    if (sira == 1) {
      return const CircleAvatar(
        radius: 19,
        backgroundColor: Color(0xFFFFF3C4),
        child: Text('🥇', style: TextStyle(fontSize: 20)),
      );
    }
    if (sira == 2) {
      return const CircleAvatar(
        radius: 19,
        backgroundColor: Color(0xFFF1F5F9),
        child: Text('🥈', style: TextStyle(fontSize: 20)),
      );
    }
    if (sira == 3) {
      return const CircleAvatar(
        radius: 19,
        backgroundColor: Color(0xFFFFEDD5),
        child: Text('🥉', style: TextStyle(fontSize: 20)),
      );
    }
    return CircleAvatar(
      radius: 19,
      backgroundColor: const Color(0xFFF3E8FF),
      child: Text(
        '$sira',
        style: const TextStyle(
          fontWeight: FontWeight.w900,
          color: purple,
          fontSize: 13,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = DatabaseLanguage.fromCode(
      Localizations.localeOf(context).languageCode,
    );
    final collection = GameLeaderboard.kelimeIslem.scores(language);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F6FF),
      appBar: AppBar(
        title: Text(
          '${_l10n.kelimeIslemLeaderboardTitle} · ${language.label}',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF00A884),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE5D7FF)),
                  ),
                  child: Row(
                    children: [
                      _sekmeButonu('toplamPuan', _l10n.kelimeIslemOverall),
                      const SizedBox(width: 6),
                      _sekmeButonu('pvpPuan', _l10n.kelimeIslemPvp),
                      const SizedBox(width: 6),
                      _sekmeButonu('soloPuan', _ui.solo),
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    key: ValueKey('${language.name}_$_seciliSiralama'),
                    stream: collection
                        .orderBy(_seciliSiralama, descending: true)
                        .limit(100)
                        .snapshots(),
                    builder: (context, snapshot) {
                      final docs = snapshot.data?.docs;
                      return Column(
                        children: [
                          LeaderboardPlayerRankBanner(
                            collection: collection,
                            playerName: widget.oyuncuAdi,
                            scoreField: _seciliSiralama,
                            language: language,
                            accentColor: purple,
                            darkColor: ink,
                            lightColor: const Color(0xFFE0F7F4),
                            pointsSuffix: _ui.points,
                            topDocs: docs,
                          ),
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                if (snapshot.connectionState ==
                                        ConnectionState.waiting &&
                                    docs == null) {
                                  return const Center(
                                    child: CircularProgressIndicator(
                                        color: purple),
                                  );
                                }

                                if (snapshot.hasError) {
                                  return Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Text(
                                        _l10n.kelimeIslemLeaderboardError,
                                        style: const TextStyle(
                                            color: Colors.redAccent),
                                      ),
                                    ),
                                  );
                                }

                                final list = docs ?? [];
                                if (list.isEmpty) {
                                  return Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.emoji_events_outlined,
                                            size: 64, color: purple),
                                        const SizedBox(height: 12),
                                        Text(
                                          _l10n.kelimeIslemEmptyLeaderboard,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.grey.shade700,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }

                                return ListView.builder(
                                  padding:
                                      const EdgeInsets.fromLTRB(14, 4, 14, 24),
                                  itemCount: list.length,
                                  itemBuilder: (context, index) {
                                    final data = list[index].data() as Map;
                                    final String ad =
                                        (data['kullanici_adi'] ??
                                                list[index].id)
                                            .toString();
                                    final int puan =
                                        (data[_seciliSiralama] as num?)
                                                ?.toInt() ??
                                            0;
                                    final int solo =
                                        (data['soloPuan'] as num?)?.toInt() ??
                                            0;
                                    final int pvp =
                                        (data['pvpPuan'] as num?)?.toInt() ?? 0;
                                    final int kazanilan =
                                        (data['kazanilanMac'] as num?)
                                                ?.toInt() ??
                                            0;
                                    final bool benimKartim = ad.toLowerCase() ==
                                        widget.oyuncuAdi.trim().toLowerCase();

                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 9),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 11),
                                      decoration: BoxDecoration(
                                        color: benimKartim
                                            ? const Color(0xFFF3E8FF)
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: benimKartim
                                              ? purple
                                              : const Color(0xFFEDE4FF),
                                          width: benimKartim ? 2 : 1.2,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x0D6D28D9),
                                            blurRadius: 10,
                                            offset: Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        children: [
                                          _siraRozeti(index + 1),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        ad,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 15.5,
                                                          fontWeight:
                                                              FontWeight.w900,
                                                          color: benimKartim
                                                              ? purple
                                                              : ink,
                                                        ),
                                                      ),
                                                    ),
                                                    if (benimKartim) ...[
                                                      const SizedBox(width: 6),
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 7,
                                                                vertical: 2),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: purple,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(8),
                                                        ),
                                                        child: Text(
                                                          _l10n.youText
                                                              .toUpperCase(),
                                                          style:
                                                              const TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 10,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  '${_l10n.kelimeIslemSoloShort}: $solo  •  PvP: $pvp  •  🏆 $kazanilan',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    color: Colors.grey.shade600,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF7F3FF),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                  color:
                                                      const Color(0xFFD7C3FA)),
                                            ),
                                            child: Text(
                                              '$puan',
                                              style: const TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w900,
                                                color: purple,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sekmeButonu(String alanAdi, String etiket) {
    final bool secili = _seciliSiralama == alanAdi;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _seciliSiralama = alanAdi),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: secili ? purple : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Text(
            etiket,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: secili ? Colors.white : ink,
            ),
          ),
        ),
      ),
    );
  }
}
// ============================================================================
// BÖLÜM 3 SONU
// ============================================================================
// DOSYA SONU
