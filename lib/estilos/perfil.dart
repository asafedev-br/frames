/// O perfil: foto e nome, com a janelinha que abre ao passar o mouse (no
/// telefone, ao tocar). Vale para todos os temas.
library;

import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import '../aparencia.dart';
import '../tema.dart';
import 'textos.dart';

/// A foto redonda, ou a inicial do nome.
class AvatarDoPerfil extends StatelessWidget {
  const AvatarDoPerfil({super.key, required this.aparencia, this.tamanho = 36});

  final Aparencia aparencia;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final nome = aparencia.texto('apelido').trim();
    final foto = aparencia.texto('perfil');
    final inicial = Text(
      nome.isEmpty ? 'F' : nome.characters.first.toUpperCase(),
      textScaler: TextScaler.noScaling,
      style: letra(tamanho * .44, 800).copyWith(color: cores.onPrimary),
    );
    return Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(shape: BoxShape.circle, color: cores.primary),
      child: foto.isEmpty
          ? inicial
          : Image.file(
              File(foto),
              width: tamanho,
              height: tamanho,
              fit: BoxFit.cover,
              // Foto de celular decodificada inteira ocupava dezenas de MB.
              cacheHeight:
                  (tamanho * MediaQuery.devicePixelRatioOf(context) * 2)
                      .round(),
              errorBuilder: (_, _, _) => inicial,
            ),
    );
  }
}

/// Envolve o gatilho ([child]). Não fecha enquanto o mouse estiver nele ou na
/// janelinha, nem enquanto o nome estiver sendo digitado.
class PerfilFlutuante extends StatefulWidget {
  const PerfilFlutuante({
    super.key,
    required this.aparencia,
    required this.child,
  });

  final Aparencia aparencia;
  final Widget child;

  @override
  State<PerfilFlutuante> createState() => _PerfilFlutuanteState();
}

class _PerfilFlutuanteState extends State<PerfilFlutuante> {
  static const _largura = 280.0;

  final _portal = OverlayPortalController();
  final _campo = FocusNode();
  late final _nome = TextEditingController();
  final _grupo = Object();
  Timer? _fecha;
  bool _sobre = false;
  bool _escolhendo = false;
  String? _falha;

  Aparencia get a => widget.aparencia;

  @override
  void initState() {
    super.initState();
    _campo.addListener(_talvezFechar);
  }

  @override
  void dispose() {
    _fecha?.cancel();
    _campo.dispose();
    _nome.dispose();
    super.dispose();
  }

  void _abrir() {
    _fecha?.cancel();
    if (_portal.isShowing) return;
    _nome.text = a.texto('apelido');
    _portal.show();
  }

  void _fechar() {
    _fecha?.cancel();
    if (_portal.isShowing) _portal.hide();
  }

  void _entrar() {
    _sobre = true;
    _abrir();
  }

  void _sair() {
    _sobre = false;
    _talvezFechar();
  }

  /// Uma folga para o mouse atravessar do gatilho até a janelinha.
  void _talvezFechar() {
    _fecha?.cancel();
    if (_sobre || _campo.hasFocus || _escolhendo) return;
    _fecha = Timer(const Duration(milliseconds: 250), _fechar);
  }

  Future<void> _foto() async {
    _escolhendo = true;
    try {
      final tipos = XTypeGroup(
        label: Textos.imagens,
        extensions: ['jpg', 'jpeg', 'png', 'webp'],
      );
      final arquivo = await openFile(acceptedTypeGroups: [tipos]);
      if (arquivo != null) await a.guardarFoto('perfil', arquivo.path);
      _falha = null;
    } on Exception catch (e) {
      _falha = '${Textos.fotoFalhou}: $e';
    } finally {
      _escolhendo = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final nome = a.texto('apelido').trim();
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: _janela,
      child: TapRegion(
        groupId: _grupo,
        onTapOutside: (_) => _fechar(),
        child: MouseRegion(
          onEnter: (_) => _entrar(),
          onExit: (_) => _sair(),
          child: Semantics(
            button: true,
            label: tr('Seu perfil: {0}', [
              nome.isEmpty ? tr('sem nome') : nome,
            ]),
            excludeSemantics: true,
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: _abrir,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }

  Widget _janela(BuildContext overlay) {
    final gatilho = context.findRenderObject() as RenderBox?;
    final tela = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (gatilho == null || tela == null || !gatilho.hasSize) {
      return const SizedBox.shrink();
    }
    final onde = gatilho.localToGlobal(Offset.zero, ancestor: tela);
    final livre = MediaQuery.of(context);
    final largura = _largura.clamp(0.0, tela.size.width - 24);
    final esquerda = onde.dx.clamp(12.0, tela.size.width - largura - 12);
    // Abre para o lado que tem mais espaço.
    final paraCima = onde.dy > tela.size.height / 2;
    return Positioned(
      left: esquerda,
      width: largura,
      top: paraCima ? null : onde.dy + gatilho.size.height + 6,
      bottom: paraCima
          ? (tela.size.height - onde.dy + 6).clamp(
              livre.viewInsets.bottom + 8,
              tela.size.height,
            )
          : null,
      child: TapRegion(
        groupId: _grupo,
        child: MouseRegion(
          onEnter: (_) => _entrar(),
          onExit: (_) => _sair(),
          child: ListenableBuilder(
            listenable: a,
            builder: (context, _) => _corpo(context),
          ),
        ),
      ),
    );
  }

  Widget _corpo(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final temFoto = a.texto('perfil').isNotEmpty;
    return Material(
      color: cores.surfaceContainer,
      elevation: 8,
      shadowColor: const Color(0x80000000),
      borderRadius: BorderRadius.circular(Raio.folha),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: AvatarDoPerfil(aparencia: a, tamanho: 72)),
            const SizedBox(height: 14),
            TextField(
              controller: _nome,
              focusNode: _campo,
              maxLength: 24,
              textInputAction: TextInputAction.done,
              onChanged: (v) => a.mudar('apelido', v),
              onSubmitted: (_) {
                _campo.unfocus();
                _fechar();
              },
              // O toque na própria janelinha não tira o foco.
              onTapOutside: (_) {},
              style: letra(15, 600),
              decoration: InputDecoration(
                labelText: Textos.seuNome,
                counterText: '',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(Raio.botao)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => unawaited(_foto()),
              child: Text(temFoto ? Textos.trocarFoto : Textos.escolherFoto),
            ),
            if (temFoto)
              TextButton(
                onPressed: () => a.mudar('perfil', ''),
                style: TextButton.styleFrom(foregroundColor: cores.error),
                child: Text(Textos.removerFoto),
              ),
            if (_falha != null)
              Text(_falha!, style: letra(12, 500).copyWith(color: cores.error)),
          ],
        ),
      ),
    );
  }
}
