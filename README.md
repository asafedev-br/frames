# Frames

Leitor gratuito e de código aberto de quadrinhos, mangás e webtoons para **Android, Windows e Linux**. Sem anúncios e sem cadastro; os arquivos ficam no seu aparelho.

**[Baixar a versão mais recente](https://github.com/asafedev-br/frames/releases/latest)** · [Apoiar no Ko-fi](https://ko-fi.com/asafedevbr) · [Relatar um problema](https://github.com/asafedev-br/frames/issues)

![Passeio pelo Frames](docs/frames-tour.gif)

[Ver o vídeo em MP4](docs/frames-tour.mp4)

## O que ele faz

- Abre CBZ, CBR, CB7, CBT, PDF, EPUB e pastas de imagens.
- Modos de leitura: ocidental, mangá (da direita para a esquerda) e rolagem contínua para webtoon.
- Organiza por bibliotecas e séries (uma pasta vira uma série quando os nomes dos arquivos não batem), e lembra em que página você parou. Só lê as pastas: nada é copiado, movido ou apagado.
- Organiza sem tocar nos arquivos: coleções com a ordem de leitura que você quiser, séries renomeadas ou juntas, edições corrigidas, cópias repetidas e a lista do que falta.
- Leitura confortável: quadro a quadro, lupa, corte de margens, cor da página, páginas que passam sozinhas, tempo que falta, volta ao lugar depois de um salto e, no Android, virar com os botões de volume.
- Favoritas, calendário de leitura e conquistas, guardados só no aparelho.
- Oito temas: Frames, iOS, Pixel Style, Quadrinhos, Banca, Cinema e Prancheta mudam o layout inteiro; Nanquim dá ao Frames cara de mangá.
- No Windows, o Explorer mostra a capa do quadrinho no lugar do ícone.
- Claro, escuro, preto e cor de destaque à escolha.
- Português, inglês e espanhol.

## Telas

| Continuar lendo | Modo escuro |
|---|---|
| ![Início](docs/inicio-frames.jpg) | ![Modo escuro](docs/inicio-escuro.jpg) |
| **Tema Quadrinhos** | **Tema Pixel Style** |
| ![Tema Quadrinhos](docs/biblioteca-quadrinhos.jpg) | ![Tema Pixel Style](docs/biblioteca-pixel.jpg) |
| **Tema iOS** | **Leitura** |
| ![Tema iOS](docs/biblioteca-ios.jpg) | ![Leitura](docs/leitor.jpg) |

Em telas estreitas:

<img src="docs/estreito-frames.jpg" width="260" alt="Tela estreita, tema Frames"> <img src="docs/estreito-pixel.jpg" width="260" alt="Tela estreita, tema Pixel Style">

Os quadrinhos das imagens são de demonstração, desenhados para este projeto. As telas foram capturadas na versão Linux.

## Instalar

| Sistema | Arquivo | Como |
|---|---|---|
| Android (ARM 64 bits) | `frames-android.apk` | Abra o arquivo e permita a instalação. |
| Windows | `frames-instalar.exe` | Abra o arquivo. O instalador ainda não é assinado, e o Windows ou o antivírus podem avisar. |
| Linux (x64) | `frames-linux-x64.tar.gz` | Extraia e rode `./instalar.sh`. Para CBR, CB7 e RAR, instale o `libarchive-tools`. |

## Privacidade

O Frames não coleta nem envia dados seus. A única conexão que ele faz é consultar o GitHub para saber se há versão nova (e baixá-la): no Windows e no Android ele pergunta antes, na primeira abertura; em qualquer sistema você pode procurar pelo botão nas Configurações. O GitHub recebe o que recebe de qualquer acesso, como o endereço IP ([política do GitHub](https://docs.github.com/pt/site-policy/privacy-policies/github-general-privacy-statement)). Os links de apoio abrem no seu navegador só quando você toca neles.

## Code signing policy

Os arquivos publicados **ainda não são assinados**.

- Autor, revisor e aprovador: [asafedev-br](https://github.com/asafedev-br).
- Contribuições de outras pessoas passam por revisão antes de entrar.
- O instalador do Windows pode ser compilado a partir do código pelo [GitHub Actions](.github/workflows/windows.yml).
- Privacidade: a seção acima.

## Compilar

Com o [Flutter](https://docs.flutter.dev/get-started/install) instalado:

```sh
flutter pub get
flutter test
flutter build windows --release   # ou: linux, apk
```

Instalador do Windows (Inno Setup 6): `ISCC.exe installer\frames.iss`.

## Licença

GPL-3.0. Fontes sob OFL e ícones Phosphor sob MIT, com os textos em `assets/`.
