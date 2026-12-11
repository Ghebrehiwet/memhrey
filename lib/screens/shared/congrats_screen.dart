// lib/screens/shared/congrats_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/progress_provider.dart';

/// Store links for the QR codes and share message. Change in one place.
const String _appStoreLink = 'https://apps.apple.com/us/app/memhrey-learn-tigrigna/id6822137388';
const String _playStoreLink = 'https://play.google.com/store/apps/details?id=com.brhantech.memhrey';

/// Facebook shows a preview for one link only, so it gets the download page,
/// which has both store buttons.
const String _facebookLink = 'https://wishallthebest.com/memhrey-learn-tigrigna/';

/// True when the text contains any Ge'ez / Ethiopic letter.
bool _hasEthiopic(String s) =>
    s.runes.any((r) => (r >= 0x1200 && r <= 0x139F) || (r >= 0x2D80 && r <= 0x2DDF) || (r >= 0xAB00 && r <= 0xAB2F));

class CongratsScreen extends StatefulWidget {
  const CongratsScreen({super.key});

  @override
  State<CongratsScreen> createState() => _CongratsScreenState();
}

class _CongratsScreenState extends State<CongratsScreen> {
  late ConfettiController _confetti;

  // The certificate is built once and reused, so the print dialog never has
  // to rebuild it (rebuilding on every option change caused the crash).
  Uint8List? _certBytes;
  String? _certKey;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 8));
    _confetti.play();
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  // ── Share text ───────────────────────────────────────────────────────────
  String _shareText(String name, int xp) =>
      '🎉 ሕጂ 4 ደረጃታት ናይ መምህረይ ትግርኛ ትምህርቲ ኣፕ ወዲአ!\n'
      'I just completed all 4 levels of the Memhrey Tigrigna Learning App!\n'
      '👤 $name\n'
      '⭐ $xp XP\n'
      '🗓 ${DateFormat('MMMM d, yyyy').format(DateTime.now())}\n'
      '🍎 iPhone/iPad: $_appStoreLink\n'
      '▶️ Android: $_playStoreLink\n'
      '#Tigrigna #Memhrey #ትግርኛ';

  /// iPad needs to know where the share popover points from, or it crashes.
  Rect _originOf(BuildContext ctx) {
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return const Rect.fromLTWH(0, 0, 1, 1);
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _shareAchievement(BuildContext btnCtx, String name, int xp) async {
    await Share.share(_shareText(name, xp),
        subject: 'I completed Memhrey Tigrigna!',
        sharePositionOrigin: _originOf(btnCtx));
  }

  Future<void> _openUrl(Uri url) async {
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _shareToFacebook(String name, int xp) => _openUrl(Uri.parse(
      'https://www.facebook.com/sharer/sharer.php?u=${Uri.encodeComponent(_facebookLink)}'
      '&quote=${Uri.encodeComponent(_shareText(name, xp))}'));

  Future<void> _shareToTwitter(String name, int xp) => _openUrl(Uri.parse(
      'https://twitter.com/intent/tweet?text=${Uri.encodeComponent(_shareText(name, xp))}'));

  Future<void> _shareToWhatsApp(String name, int xp) => _openUrl(
      Uri.parse('https://wa.me/?text=${Uri.encodeComponent(_shareText(name, xp))}'));

  // ── Certificate PDF ──────────────────────────────────────────────────────
  Future<Uint8List> _certificate(String name, int xp) async {
    final key = '$name|$xp';
    if (_certBytes != null && _certKey == key) return _certBytes!;

    final tiFont = pw.Font.ttf(await rootBundle.load('assets/fonts/AbyssinicaSIL-Regular.ttf'));

    // Your signature, printed on every certificate. If the image is missing
    // the certificate still works, with a blank signature line.
    pw.MemoryImage? signature;
    try {
      final sigData = await rootBundle.load('assets/images/signature.png');
      signature = pw.MemoryImage(sigData.buffer.asUint8List());
    } catch (e) {
      debugPrint('Signature image not found: $e');
    }
    final serif = pw.Font.times();
    final serifBold = pw.Font.timesBold();
    final serifItalic = pw.Font.timesItalic();
    final serifBoldItalic = pw.Font.timesBoldItalic();

    final indigo = PdfColor.fromHex('#2A1B6B');
    final purple = PdfColor.fromHex('#3B2FD0');
    final gold = PdfColor.fromHex('#C9A227');
    final goldDark = PdfColor.fromHex('#9A7A12');
    final teal = PdfColor.fromHex('#1F6E68');
    final ink = PdfColor.fromHex('#1F1A3D');
    final soft = PdfColor.fromHex('#55507A');
    final paper = PdfColor.fromHex('#FFFEFB');
    final cream = PdfColor.fromHex('#FFF9E8');

    // Ge'ez text uses AbyssinicaSIL; English uses Times. Each style falls back
    // to the other font, so mixed text (and any name) always renders.
    pw.TextStyle ti(double size, PdfColor color) =>
        pw.TextStyle(font: tiFont, fontFallback: [serifBold], fontSize: size, color: color);
    pw.TextStyle en(double size, PdfColor color, {pw.Font? font, double spacing = 0}) =>
        pw.TextStyle(font: font ?? serif, fontFallback: [tiFont], fontSize: size, color: color, letterSpacing: spacing);

    final displayName = name.trim().isEmpty ? 'Student' : name.trim();
    final nameStyle = _hasEthiopic(displayName)
        ? pw.TextStyle(font: tiFont, fontFallback: [serifBoldItalic], fontSize: 38, color: purple)
        : pw.TextStyle(font: serifBoldItalic, fontFallback: [tiFont], fontSize: 44, color: purple);
    final date = DateFormat('MMMM d, yyyy').format(DateTime.now());
    final xpText = NumberFormat.decimalPattern().format(xp);

    pw.Widget corner(String letter) => pw.Text(letter, style: ti(18, gold));
    pw.Widget level(String tiName, String enName) => pw.Container(
          margin: const pw.EdgeInsets.symmetric(horizontal: 4),
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: pw.BoxDecoration(
            color: cream,
            border: pw.Border.all(color: PdfColor.fromHex('#D9CFA0'), width: 1),
            borderRadius: pw.BorderRadius.circular(12),
          ),
          child: pw.RichText(
            text: pw.TextSpan(children: [
              pw.TextSpan(text: tiName, style: ti(9.5, indigo)),
              pw.TextSpan(text: '  ·  $enName', style: en(9, soft)),
            ]),
          ),
        );
    pw.Widget signLine(String value, String label, {pw.ImageProvider? image}) => pw.SizedBox(
          width: 170,
          child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
            if (image != null)
              pw.SizedBox(height: 48, child: pw.Image(image, fit: pw.BoxFit.contain))
            else
              pw.Text(value, style: en(12.5, ink, font: serifBold)),
            pw.SizedBox(height: image != null ? 0 : 3),
            pw.Container(height: 1, color: ink),
            pw.SizedBox(height: 3),
            pw.Text(label, style: ti(8.5, soft)),
          ]),
        );

    final doc = pw.Document(title: 'Memhrey Certificate – $displayName', author: 'Memhrey');
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.letter.landscape,
      margin: pw.EdgeInsets.zero,
      build: (ctx) => pw.Container(
        color: PdfColors.white,
        padding: const pw.EdgeInsets.all(20),
        child: pw.Container(
          decoration: pw.BoxDecoration(color: paper, border: pw.Border.all(color: indigo, width: 7)),
          padding: const pw.EdgeInsets.all(10),
          child: pw.Container(
            decoration: pw.BoxDecoration(border: pw.Border.all(color: gold, width: 1.8)),
            padding: const pw.EdgeInsets.all(4),
            child: pw.Container(
              decoration: pw.BoxDecoration(border: pw.Border.all(color: gold, width: 0.6)),
              child: pw.Stack(children: [
                pw.Positioned(left: 10, top: 6, child: corner('ሀ')),
                pw.Positioned(right: 10, top: 6, child: corner('ለ')),
                pw.Positioned(left: 10, bottom: 6, child: corner('ሐ')),
                pw.Positioned(right: 10, bottom: 6, child: corner('መ')),
                pw.Padding(
                  padding: const pw.EdgeInsets.fromLTRB(50, 18, 50, 14),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text('ሀ  ሁ  ሂ  ሃ  ሄ  ህ  ሆ', style: ti(10, gold)),
                      pw.SizedBox(height: 3),
                      pw.Text('መምህረይ · MEMHREY', style: ti(8, PdfColor.fromHex('#5B4FA8'))),
                      pw.SizedBox(height: 8),
                      pw.Text('CERTIFICATE OF COMPLETION', style: en(27, indigo, font: serifBold, spacing: 2)),
                      pw.SizedBox(height: 4),
                      pw.Text('ናይ ምዝዛም ምስክር ወረቐት', style: ti(14, goldDark)),
                      pw.SizedBox(height: 12),
                      pw.Text('Brhan Tech certifies that', style: en(13, soft, font: serifItalic)),
                      pw.SizedBox(height: 4),
                      pw.SizedBox(
                        width: 600,
                        child: pw.FittedBox(
                          fit: pw.BoxFit.scaleDown,
                          child: pw.Text(displayName, style: nameStyle, maxLines: 1),
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Container(width: 380, height: 1.5, color: gold),
                      pw.SizedBox(height: 8),
                      pw.Text('has successfully completed the', style: en(12.5, soft, font: serifItalic)),
                      pw.SizedBox(height: 4),
                      pw.Text('TIGRIGNA LANGUAGE LEARNING PROGRAM', style: en(17, teal, font: serifBold, spacing: 1)),
                      pw.SizedBox(height: 2),
                      pw.Text('ቋንቋ ትግርኛ ምምሃር ፕሮግራም', style: ti(12, teal)),
                      pw.SizedBox(height: 10),
                      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
                        level('ፊደላት', 'Alphabets'),
                        level('ቃላት', 'Words'),
                        level('ምሉእ ሓሳባት', 'Sentences'),
                        level('ሕጡብ ጽሑፋት', 'Paragraphs'),
                      ]),
                      pw.SizedBox(height: 8),
                      pw.Text('$xpText XP earned  ·  4 of 4 levels completed', style: en(10.5, ink, font: serifBold)),
                      pw.Spacer(),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          signLine(date, 'ዕለት · Date'),
                          pw.Container(
                            width: 84,
                            height: 84,
                            decoration: pw.BoxDecoration(
                              shape: pw.BoxShape.circle,
                              color: gold,
                              border: pw.Border.all(color: goldDark, width: 2),
                            ),
                            alignment: pw.Alignment.center,
                            child: pw.Container(
                              width: 66,
                              height: 66,
                              decoration: pw.BoxDecoration(
                                shape: pw.BoxShape.circle,
                                border: pw.Border.all(color: PdfColors.white, width: 1, style: pw.BorderStyle.dashed),
                              ),
                              alignment: pw.Alignment.center,
                              child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
                                pw.Text('መምህረይ', style: ti(11, indigo)),
                                pw.Text('MEMHREY', style: en(6.5, indigo, font: serifBold, spacing: 1)),
                              ]),
                            ),
                          ),
                          signLine(' ', 'ፌርማ · Signature', image: signature),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text('Memhrey – Learn Tigrigna · Brhan Tech', style: en(7.5, soft)),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    ));

    final bytes = await doc.save(); // saved exactly once
    _certBytes = bytes;
    _certKey = key;
    return bytes;
  }

  String _fileName(String name) {
    final safe = name.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '').replaceAll(RegExp(r'\s+'), '_');
    return 'Memhrey_Certificate_${safe.isEmpty ? 'Student' : safe}.pdf';
  }

  Future<void> _run(Future<void> Function() job) async {
    if (_working) return; // ignore double taps while busy
    setState(() => _working = true);
    try {
      await job();
    } catch (e) {
      debugPrint('Certificate error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not open the certificate: $e'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  /// Save to Files, AirDrop, email, WhatsApp… (the system share sheet).
  Future<void> _saveCertificate(BuildContext btnCtx, String name, int xp) {
    final origin = _originOf(btnCtx); // read before any await
    return _run(() async {
      final bytes = await _certificate(name, xp);
      await Printing.sharePdf(bytes: bytes, filename: _fileName(name), bounds: origin);
    });
  }

  /// Print dialog. dynamicLayout: false + the finished bytes means changing
  /// paper size or orientation no longer rebuilds the PDF (the crash).
  Future<void> _printCertificate(String name, int xp) => _run(() async {
        final bytes = await _certificate(name, xp);
        await Printing.layoutPdf(
          name: _fileName(name),
          format: PdfPageFormat.letter.landscape,
          dynamicLayout: false,
          onLayout: (_) async => bytes,
        );
      });

  // ── UI ───────────────────────────────────────────────────────────────────
  void _goHome() => Navigator.of(context).popUntil((r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    final name = context.watch<ProgressProvider>().studentName;
    final xp = context.watch<ProgressProvider>().totalXP;

    return Scaffold(
      backgroundColor: const Color(0xFF1A0A3C),
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // ── Always-visible top bar with Home ──────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                  child: Row(
                    children: [
                      Flexible(
                        child: TextButton.icon(
                        onPressed: _goHome,
                        icon: const Icon(Icons.home_rounded, color: Colors.white),
                        label: const Text('መበገሲ - Home',
                            style: TextStyle(fontFamily: 'AbyssinicaSIL', color: Colors.white, fontSize: 15)),
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.12),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                      )),
                      const Spacer(),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    child: Column(
                      children: [
                        const Text('🏆', style: TextStyle(fontSize: 80))
                            .animate()
                            .scale(duration: 800.ms, curve: Curves.elasticOut)
                            .then()
                            .shake(),
                        const SizedBox(height: 16),
                        const Text(
                          'እንቋዕ ሓጎሰኩም!',
                          style: TextStyle(
                            fontFamily: 'AbyssinicaSIL',
                            color: Colors.amber,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ).animate().fadeIn(delay: 300.ms).slideY(begin: -0.3),
                        const SizedBox(height: 8),
                        const Text('Congratulations!', style: TextStyle(color: Colors.white70, fontSize: 18))
                            .animate()
                            .fadeIn(delay: 400.ms),
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF7C4DFF), Color(0xFF5C35CC)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.amber, width: 2),
                            boxShadow: [
                              BoxShadow(color: Colors.amber.withOpacity(0.3), blurRadius: 20, spreadRadius: 2)
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(name.isEmpty ? 'Student' : name,
                                  style: const TextStyle(
                                    fontFamily: 'AbyssinicaSIL',
                                    color: Colors.amber,
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center),
                              const SizedBox(height: 8),
                              const Text(
                                'ቋንቋ ትግርኛ መሊኽኩም ኣለኹም\nYou have mastered the Tigrigna Language!\n\nኣብ ኣርባዕተ ደረጃታት ትምህርቲ ብትግሃት ሰሪሕኩም።\nYou worked diligently on four levels of education!',
                                style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(child: _statItem('✅', '4', 'ደረጃታት - Levels')),
                                  Expanded(child: _statItem('⭐', '$xp', 'ሽልማት - XP Earned')),
                                  Expanded(child: _statItem('🎯', '100%', 'ተዛዚሙ - Complete')),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                    4,
                                    (i) => Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 4),
                                          child: Text(['🔤', '📝', '💬', '📖'][i], style: const TextStyle(fontSize: 28))
                                              .animate(delay: (i * 150 + 500).ms)
                                              .scale(duration: 400.ms, curve: Curves.elasticOut),
                                        )),
                              ),
                            ],
                          ),
                        ).animate().slideY(begin: 0.3, delay: 500.ms, duration: 700.ms, curve: Curves.easeOut),
                        const SizedBox(height: 28),

                        // ── Certificate: save/share + print ──────────────────
                        Builder(
                          builder: (btnCtx) => ElevatedButton.icon(
                            onPressed: _working ? null : () => _saveCertificate(btnCtx, name, xp),
                            icon: _working
                                ? const SizedBox(
                                    width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Icon(Icons.download_rounded),
                            label: const Text('ምስክር ወረቐት - Download Certificate',
                                textAlign: TextAlign.center, style: TextStyle(fontSize: 16)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amber,
                              foregroundColor: Colors.black,
                              minimumSize: const Size(double.infinity, 56),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                              elevation: 8,
                            ),
                          ),
                        ).animate().scale(delay: 900.ms, duration: 500.ms, curve: Curves.elasticOut),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _working ? null : () => _printCertificate(name, xp),
                          icon: const Icon(Icons.print_rounded, color: Colors.amber),
                          label: const Text('ሕተም - Print', style: TextStyle(color: Colors.amber, fontSize: 15)),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                            side: const BorderSide(color: Colors.amber),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // ── Share section ───────────────────────────────────
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Column(
                            children: [
                              const Text('ንካልኦት ኣካፍል ወይ ሓብር - Share your achievement!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontFamily: 'AbyssinicaSIL', color: Colors.white70, fontSize: 13)),
                              const SizedBox(height: 16),
                              const Row(
                                children: [
                                  Expanded(child: _StoreQr(link: _appStoreLink, label: 'App Store', sub: 'iPhone · iPad')),
                                  SizedBox(width: 12),
                                  Expanded(child: _StoreQr(link: _playStoreLink, label: 'Google Play', sub: 'Android')),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Text('ንምውራድ ስካን ግበሩ · Scan to get Memhrey',
                                  style: TextStyle(fontFamily: 'AbyssinicaSIL', color: Colors.white54, fontSize: 11)),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: Builder(
                                      builder: (btnCtx) => _SocialBtn(
                                          icon: Icons.share,
                                          label: 'Share',
                                          color: Colors.blueAccent,
                                          onTap: () => _shareAchievement(btnCtx, name, xp)),
                                    ),
                                  ),
                                  Expanded(
                                    child: _SocialBtn(
                                        emoji: '📘',
                                        label: 'Facebook',
                                        color: const Color(0xFF1877F2),
                                        onTap: () => _shareToFacebook(name, xp)),
                                  ),
                                  Expanded(
                                    child: _SocialBtn(
                                        emoji: '🐦',
                                        label: 'Twitter',
                                        color: const Color(0xFF1DA1F2),
                                        onTap: () => _shareToTwitter(name, xp)),
                                  ),
                                  Expanded(
                                    child: _SocialBtn(
                                        emoji: '💬',
                                        label: 'WhatsApp',
                                        color: const Color(0xFF25D366),
                                        onTap: () => _shareToWhatsApp(name, xp)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ).animate().fadeIn(delay: 1000.ms),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: _goHome,
                          child: const Text('ናብ መበገሲ ቦታ ንድሕሪት ተመለስ - Back to Home',
                              style: TextStyle(color: Colors.white54)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: IgnorePointer(
              child: ConfettiWidget(
                confettiController: _confetti,
                blastDirectionality: BlastDirectionality.explosive,
                numberOfParticles: 50,
                colors: const [
                  Colors.red,
                  Colors.blue,
                  Colors.green,
                  Colors.orange,
                  Colors.purple,
                  Colors.pink,
                  Colors.yellow
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statItem(String emoji, String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

/// One QR code with its store name underneath.
class _StoreQr extends StatelessWidget {
  final String link, label, sub;
  const _StoreQr({required this.link, required this.label, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Scales with the space available (max 140 px), so two codes always
        // fit side by side, even on small phones.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 140),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: AspectRatio(
              aspectRatio: 1,
              child: QrImageView(data: link, version: QrVersions.auto, backgroundColor: Colors.white, padding: EdgeInsets.zero),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
        Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ],
    );
  }
}

class _SocialBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  final IconData? icon;
  final String? emoji;

  const _SocialBtn({required this.label, required this.color, required this.onTap, this.icon, this.emoji});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: color.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3))],
            ),
            child: Center(
              child: emoji != null
                  ? Text(emoji!, style: const TextStyle(fontSize: 22))
                  : Icon(icon, color: Colors.white, size: 22),
            ),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(color: Colors.white54, fontSize: 10),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}