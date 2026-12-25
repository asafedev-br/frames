import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Mão aberta, e fechada enquanto arrasta.
///
/// O Windows não traz esses cursores e o Flutter cai na seta, então eles são
/// desenhados aqui e registrados no motor. Nas outras plataformas valem os do
/// sistema.
MouseCursor cursorDaMao({required bool fechada}) {
  if (defaultTargetPlatform != TargetPlatform.windows) {
    return fechada ? SystemMouseCursors.grabbing : SystemMouseCursors.grab;
  }
  return fechada ? _Mao.fechada : _Mao.aberta;
}

class _Mao extends MouseCursor {
  const _Mao(this.nome, {required this.apertada});

  static const aberta = _Mao('nexus_mao_aberta', apertada: false);
  static const fechada = _Mao('nexus_mao_fechada', apertada: true);

  final String nome;
  final bool apertada;
  static final _registros = <String, Future<void>>{};

  Future<void> registrar() => _registros[nome] ??= _criar();

  Future<void> _criar() async {
    final escala = ui.PlatformDispatcher.instance.views.first.devicePixelRatio;
    final lado = (32 * escala).round();
    final imagem = await desenharMao(fechada: apertada, lado: lado);
    final dados = await imagem.toByteData();
    imagem.dispose();
    final pontos = dados!.buffer.asUint8List();
    // O Windows espera azul antes do vermelho.
    for (var i = 0; i < pontos.length; i += 4) {
      final vermelho = pontos[i];
      pontos[i] = pontos[i + 2];
      pontos[i + 2] = vermelho;
    }
    await SystemChannels.mouseCursor.invokeMethod<void>(
      'createCustomCursor/windows',
      <String, Object>{
        'name': nome,
        'buffer': pontos,
        'hotX': lado / 2,
        'hotY': lado / 2,
        'width': lado,
        'height': lado,
      },
    );
  }

  @override
  MouseCursorSession createSession(int device) => _Sessao(this, device);

  @override
  String get debugDescription => nome;
}

class _Sessao extends MouseCursorSession {
  _Sessao(_Mao super.cursor, super.device);

  bool _encerrada = false;

  @override
  Future<void> activate() async {
    final mao = cursor as _Mao;
    await mao.registrar();
    if (_encerrada) return;
    await SystemChannels.mouseCursor.invokeMethod<void>(
      'setCustomCursor/windows',
      <String, Object>{'name': mao.nome},
    );
  }

  @override
  void dispose() => _encerrada = true;
}

/// Luva branca de contorno fino, numa grade de 32 por 32. Um só contorno,
/// para não sobrar emenda entre dedos, palma e polegar.
Future<ui.Image> desenharMao({required bool fechada, required int lado}) {
  final gravador = ui.PictureRecorder();
  final tela = Canvas(gravador)..scale(lado / 32);

  const x = [9.6, 13.4, 17.2, 21.0, 24.8];
  final topos = fechada
      ? const [11.6, 10.8, 11.4, 12.8]
      : const [6.2, 4.4, 5.6, 8.6];
  const ponta = Radius.circular(1.9);

  final mao = Path()..moveTo(x[0], 19);
  for (var i = 0; i < 4; i++) {
    mao
      ..lineTo(x[i], topos[i] + 1.9)
      ..arcToPoint(Offset(x[i + 1], topos[i] + 1.9), radius: ponta);
  }
  mao
    ..lineTo(x[4], 19.5)
    ..cubicTo(x[4], 25, 22, 28, 17.6, 28)
    ..cubicTo(13.8, 28, 11.8, 26.4, 9.4, 23.2);
  if (fechada) {
    mao
      ..cubicTo(7.6, 20.8, 6.8, 19.4, 6.8, 17.6)
      ..cubicTo(6.8, 15.6, 8.4, 15, x[0], 15.8);
  } else {
    mao
      ..lineTo(5.6, 18.4)
      ..cubicTo(4.2, 16.4, 6.4, 14.4, 8.2, 16.2)
      ..lineTo(x[0], 17.8);
  }
  mao.close();

  // A metade de dentro do traço some sob o preenchimento.
  final traco = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF151515);
  tela
    ..drawPath(mao, traco)
    ..drawPath(mao, Paint()..color = const Color(0xFFFFFFFF));

  // Separação entre os dedos.
  traco.strokeWidth = .9;
  for (var i = 1; i < 4; i++) {
    final alto = topos[i] > topos[i - 1] ? topos[i] : topos[i - 1];
    tela.drawLine(Offset(x[i], alto + 2), Offset(x[i], 16.5), traco);
  }

  return gravador.endRecording().toImage(lado, lado);
}
