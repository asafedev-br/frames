import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'acervo/acervo.dart';
import 'aparencia.dart';
import 'arquivos/android.dart';
import 'arquivos/ios.dart';
import 'atualizacao.dart';
import 'biblioteca/inicio.dart';
import 'estilos/textos.dart';
import 'leitor/leitor.dart';
import 'novidades.dart';
import 'tema.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isAndroid) instalarSeletorAndroid();
  if (Platform.isIOS) await prepararIOS();
  // As capas são decodificadas no tamanho exibido e as páginas do leitor
  // saem daqui assim que viram cópia própria: não precisa de mais.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 144 << 20;
  final aparencia = Aparencia();
  await aparencia.carregar();
  await aparencia.ouvirSistema();
  runApp(
    NexusReader(
      initialPath: args.isEmpty ? null : args.first,
      aparencia: aparencia,
    ),
  );
}

class NexusReader extends StatefulWidget {
  const NexusReader({super.key, this.initialPath, this.aparencia});

  /// Arquivo pedido pelo sistema: abre direto na leitura.
  final String? initialPath;

  /// Já carregada por [main]; nula nos testes.
  final Aparencia? aparencia;

  @override
  State<NexusReader> createState() => _NexusReaderState();
}

class _NexusReaderState extends State<NexusReader> with WidgetsBindingObserver {
  final _acervo = Acervo();
  late final Aparencia _aparencia =
      widget.aparencia ?? (Aparencia()..carregar());

  final _navegador = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    usarIdioma(_aparencia.texto('idioma'));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final contexto = _navegador.currentState?.overlay?.context;
      if (contexto == null) return;
      // Primeiro o que mudou; depois a pergunta sobre versões novas.
      unawaited(
        mostrarNovidades(contexto).then((_) async {
          if (contexto.mounted) await atualizarNaAbertura(contexto);
        }),
      );
    });
    if (!Platform.isAndroid) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(ouvirArquivosDoSistema(_abrirDoSistema)),
    );
  }

  /// O aparelho trocou de idioma.
  @override
  void didChangeLocales(List<Locale>? locales) =>
      setState(() => usarIdioma(_aparencia.texto('idioma')));

  String _idiomaNaTela = '';

  /// Os textos não dependem do contexto: quando o idioma muda, tudo o que
  /// está montado é redesenhado, sem perder o estado.
  void _atualizarIdioma() {
    final antes = _idiomaNaTela;
    _idiomaNaTela = idiomaAtual;
    if (antes.isEmpty || antes == idiomaAtual) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void redesenhar(Element e) {
        e.markNeedsBuild();
        e.visitChildren(redesenhar);
      }

      context.visitChildElements(redesenhar);
    });
  }

  /// Arquivo vindo de outro app: a leitura entra por cima da biblioteca, no
  /// lugar do que estiver aberto.
  void _abrirDoSistema(String path) {
    _navegador.currentState
      ?..popUntil((rota) => rota.isFirst)
      ..push(
        MaterialPageRoute<void>(
          builder: (rota) => Theme(
            data: temaDoLeitor(Estilo.de(rota)),
            child: Leitor(initialPath: path, acervo: _acervo),
          ),
        ),
      );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _acervo.dispose();
    _aparencia.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inicial = widget.initialPath;
    return ComAparencia(
      aparencia: _aparencia,
      child: ListenableBuilder(
        listenable: _aparencia,
        builder: (context, _) {
          _atualizarIdioma();
          return MaterialApp(
            locale: Locale(idiomaAtual),
            supportedLocales: const [Locale('pt'), Locale('en'), Locale('es')],
            localizationsDelegates: const [
              ...GlobalMaterialLocalizations.delegates,
              ...GlobalCupertinoLocalizations.delegates,
            ],
            navigatorKey: _navegador,
            title: 'Frames',
            debugShowCheckedModeBanner: false,
            theme: _aparencia.temaClaro,
            darkTheme: _aparencia.temaEscuro,
            themeMode: _aparencia.themeMode,
            // A troca de tema vale na hora: misturar dois temas no meio do
            // caminho quebra os estilos de texto.
            themeAnimationStyle: AnimationStyle.noAnimation,
            // O relógio do celular acompanha o tema do app, que pode não ser o
            // do sistema.
            builder: (context, filho) => AnnotatedRegion<SystemUiOverlayStyle>(
              value: Theme.of(context).brightness == Brightness.dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              child: filho!,
            ),
            home: inicial == null
                ? Inicio(acervo: _acervo)
                : Leitor(initialPath: inicial, acervo: _acervo),
          );
        },
      ),
    );
  }
}
