import 'dart:async';
import 'dart:convert';
import 'dart:typed_data' show BytesBuilder;
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:firefly_core/firefly_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:record/record.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firefly_core/fieldwork.dart';
import 'client.dart';
import 'link.dart';
import 'export_native.dart' if (dart.library.js_interop) 'export_web.dart';

part 'controller.dart';
part 'living.dart';
part 'universe.dart';
part 'investigate.dart';
part 'command.dart';
part 'studio.dart';
part 'rescue.dart';
part 'blackout.dart';
part 'design.dart';
part 'lobby.dart';
part 'lab.dart';
part 'board.dart';
part 'stars.dart';
part 'showcase.dart';
part 'art.dart';
part 'transfer.dart';
part 'landfall.dart';
part 'director.dart';

final messenger = GlobalKey<ScaffoldMessengerState>();
final flight = ChangeNotifierProvider((ref) => Flight());
void notice(String message) {
  messenger.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([Local.open(), initializeClient()]);
  runApp(const ProviderScope(child: Firefly()));
}

class Firefly extends ConsumerWidget {
  const Firefly({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(flight);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Firefly · Mystery Planet',
      scaffoldMessengerKey: messenger,
      theme: ThemeData(
        brightness: Brightness.dark,
        dividerColor: line,
        expansionTileTheme: const ExpansionTileThemeData(
          shape: Border(),
          collapsedShape: Border(),
          iconColor: ice,
          collapsedIconColor: muted,
          childrenPadding: EdgeInsets.only(bottom: 8),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            textStyle: face(13, weight: 650),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            minimumSize: const Size(38, 34),
          ),
        ),
        chipTheme: ChipThemeData(
          side: const BorderSide(color: line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          labelStyle: face(13),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
        ),

        fontFamily: 'DM Sans',
        fontFamilyFallback: const ['Hindi'],
        scaffoldBackgroundColor: ink,
        useMaterial3: true,
        colorScheme: const ColorScheme.dark(
          primary: gold,
          secondary: ice,
          surface: panel,
          onPrimary: ink,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: ink.withValues(alpha: .62),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        ),
        iconButtonTheme: const IconButtonThemeData(
          style: ButtonStyle(
            minimumSize: WidgetStatePropertyAll(Size.square(46)),
          ),
        ),
      ),
      home: Builder(
        builder: (ctx) {
          Widget screen = switch (app.page) {
            'judge' => JudgeEntry(app),
            'showcase' => Showcase(app),
            'host' => Setup(app),
            'join' => Join(app),
            'offline' => Transfer(app),
            'lab' => Lab(app, key: ValueKey(app.job?['ticket'])),
            'board' =>
              app.room['water'] != null
                  ? WaterLab(app)
                  : app.room['planet'] != null
                  ? Discovery(app)
                  : Board(app),
            _ => Lobby(app),
          };
          return PopScope(
            canPop: app.page == 'home',
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop) app.back();
            },
            child: Scaffold(
              body: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration: Duration(
                        milliseconds: MediaQuery.disableAnimationsOf(ctx)
                            ? 0
                            : 340,
                      ),
                      transitionBuilder: (w, a) =>
                          FadeTransition(opacity: a, child: w),
                      child: AbsorbPointer(
                        absorbing: app.busy,
                        child: KeyedSubtree(
                          key: ValueKey('${app.page}-${app.room['planet']}'),
                          child: screen,
                        ),
                      ),
                    ),
                  ),
                  if (app.busy && app.page == 'board')
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: LinearProgressIndicator(minHeight: 3),
                    ),
                  if (app.busy && app.page != 'board')
                    const Positioned.fill(
                      child: ColoredBox(
                        color: Color(0x99061021),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
