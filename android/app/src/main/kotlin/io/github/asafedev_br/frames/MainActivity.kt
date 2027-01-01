package io.github.asafedev_br.frames

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.Settings
import android.widget.Toast
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

private const val PEDIR_ACESSO = 4101
private const val PEDIR_LEITURA = 4102
private const val ESCOLHER_PASTA = 4103
private const val ESCOLHER_ARQUIVO = 4104
private const val ABRIR_ATALHO = "io.github.asafedev_br.frames.ABRIR"

class MainActivity : FlutterActivity() {
    private val fundo = Executors.newFixedThreadPool(3)

    /** As capas têm fila própria e cedem a vez para a leitura. */
    private val capas = Executors.newFixedThreadPool(3) { tarefa ->
        Thread {
            android.os.Process.setThreadPriority(android.os.Process.THREAD_PRIORITY_BACKGROUND)
            tarefa.run()
        }
    }
    private var canal: MethodChannel? = null

    /** Arquivo pedido antes de o Dart estar ouvindo. */
    private var pendente: Uri? = null
    private var pronto = false

    /** Resposta do seletor que está na tela. */
    private var escolha: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Voltar pelos recentes repete o intent antigo: não reabre o arquivo.
        if (savedInstanceState == null &&
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0
        ) {
            pendente = pedido(intent)
        }
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val uri = pedido(intent) ?: return
        if (!pronto) {
            pendente = uri
            return
        }
        emFundo({ Recebidos.caminho(applicationContext, uri) }) { path ->
            if (path != null) canal?.invokeMethod("abrir", path)
        }
    }

    private fun pedido(intent: Intent): Uri? =
        when (intent.action) {
            Intent.ACTION_VIEW -> intent.data
            ABRIR_ATALHO -> intent.getStringExtra("caminho")?.let { Uri.fromFile(java.io.File(it)) }
            else -> null
        }

    /** Os botões de volume viram a página enquanto a leitura pede. */
    private var volume = false

    override fun dispatchKeyEvent(evento: android.view.KeyEvent): Boolean {
        val sentido = when (evento.keyCode) {
            android.view.KeyEvent.KEYCODE_VOLUME_DOWN -> 1
            android.view.KeyEvent.KEYCODE_VOLUME_UP -> -1
            else -> 0
        }
        if (!volume || sentido == 0) return super.dispatchKeyEvent(evento)
        // Segurar o botão não dispara uma rajada de páginas.
        if (evento.action == android.view.KeyEvent.ACTION_DOWN && evento.repeatCount == 0) {
            canal?.invokeMethod("volume", sentido)
        }
        return true
    }

    override fun onStop() {
        super.onStop()
        Documentos.avisar(applicationContext)
    }

    /** Falso quando a tela de início não aceita atalhos. */
    private fun fixar(caminho: String, titulo: String, capa: String?): Boolean {
        if (Build.VERSION.SDK_INT < 26) return false
        val atalhos = getSystemService(android.content.pm.ShortcutManager::class.java) ?: return false
        if (!atalhos.isRequestPinShortcutSupported) return false
        val icone = capa?.let(android.graphics.BitmapFactory::decodeFile)
            ?.let { android.graphics.drawable.Icon.createWithAdaptiveBitmap(quadrado(it)) }
            ?: android.graphics.drawable.Icon.createWithResource(this, R.mipmap.ic_launcher)
        val atalho = android.content.pm.ShortcutInfo.Builder(this, "obra:${caminho.hashCode()}")
            .setShortLabel(titulo)
            .setIcon(icone)
            .setIntent(
                Intent(this, MainActivity::class.java).setAction(ABRIR_ATALHO)
                    .putExtra("caminho", caminho),
            ).build()
        return atalhos.requestPinShortcut(atalho, null)
    }

    /** O alto da capa num quadrado: o recorte do ícone come as bordas. */
    private fun quadrado(capa: android.graphics.Bitmap): android.graphics.Bitmap {
        val lado = 432
        val saida = android.graphics.Bitmap.createBitmap(
            lado, lado, android.graphics.Bitmap.Config.ARGB_8888,
        )
        val corte = minOf(capa.width, capa.height)
        android.graphics.Canvas(saida).drawBitmap(
            capa,
            android.graphics.Rect((capa.width - corte) / 2, 0, (capa.width + corte) / 2, corte),
            android.graphics.Rect(0, 0, lado, lado),
            android.graphics.Paint(android.graphics.Paint.FILTER_BITMAP_FLAG),
        )
        return saida
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "frames/android")
        canal!!.setMethodCallHandler(::atender)
    }

    private fun atender(chamada: MethodCall, resposta: MethodChannel.Result) {
        when (chamada.method) {
            "inicial" -> {
                pronto = true
                val uri = pendente
                pendente = null
                if (uri == null) resposta.success(null)
                else emFundo({ Recebidos.caminho(applicationContext, uri) }, resposta::success)
            }
            "listar" -> {
                val origem = chamada.argument<String>("origem")!!
                emFundo({ Compactados.listar(origem) }, resposta::success)
            }
            "extrair" -> {
                val origem = chamada.argument<String>("origem")!!
                val destino = chamada.argument<String>("destino")!!
                val indices = chamada.argument<List<Int>>("indices")?.toSet()
                emFundo({ Compactados.extrair(origem, destino, indices) }, resposta::success)
            }
            "parar" -> {
                Compactados.parar(chamada.arguments as String)
                resposta.success(null)
            }
            "reduzir" -> {
                val origem = java.io.File(chamada.argument<String>("origem")!!)
                val destino = java.io.File(chamada.argument<String>("destino")!!)
                val indice = chamada.argument<Int>("indice")!!
                val largura = chamada.argument<Int>("largura")!!
                capas.execute {
                    val feita = try {
                        Capas.reduzir(origem, destino, indice, largura)
                    } catch (e: Exception) {
                        android.util.Log.w("Frames", e)
                        false
                    } catch (e: OutOfMemoryError) {
                        false
                    }
                    runOnUiThread { resposta.success(feita) }
                }
            }
            "volume" -> {
                volume = chamada.arguments as Boolean
                resposta.success(null)
            }
            "acesa" -> {
                val marca = android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                if (chamada.arguments as Boolean) window.addFlags(marca) else window.clearFlags(marca)
                resposta.success(null)
            }
            "fixar" -> resposta.success(
                fixar(
                    chamada.argument<String>("caminho")!!,
                    chamada.argument<String>("titulo")!!,
                    chamada.argument<String>("capa"),
                ),
            )
            "escolherPasta", "escolherArquivo" -> {
                if (escolha != null) return resposta.success(null)
                escolha = resposta
                if (chamada.method == "escolherArquivo") {
                    abrirSeletor(
                        Intent(Intent.ACTION_OPEN_DOCUMENT)
                            .addCategory(Intent.CATEGORY_OPENABLE)
                            .setType("*/*"),
                        ESCOLHER_ARQUIVO,
                    )
                } else {
                    pedirAcesso()
                }
            }
            "abrirLink" -> try {
                val endereco = android.net.Uri.parse(chamada.arguments as String)
                startActivity(android.content.Intent(android.content.Intent.ACTION_VIEW, endereco))
                resposta.success(null)
            } catch (e: android.content.ActivityNotFoundException) {
                resposta.error("sem_navegador", e.message, null)
            }
            else -> resposta.notImplemented()
        }
    }

    /** Falha vira aviso na tela e resposta vazia. */
    private fun <T> emFundo(trabalho: () -> T, depois: (T?) -> Unit) {
        fundo.execute {
            val saida = try {
                trabalho()
            } catch (e: Exception) {
                android.util.Log.w("Frames", e)
                null
            } catch (e: OutOfMemoryError) {
                null
            }
            runOnUiThread {
                if (saida == null) avisar("Não consegui ler o arquivo.")
                depois(saida)
            }
        }
    }

    // Ler uma pasta de quadrinhos pede acesso aos arquivos: sem ele o Android
    // esconde CBZ e CBR de quem lista a pasta.

    private fun temAcesso() =
        if (Build.VERSION.SDK_INT >= 30) Environment.isExternalStorageManager()
        else checkSelfPermission(Manifest.permission.READ_EXTERNAL_STORAGE) ==
            PackageManager.PERMISSION_GRANTED

    private fun pedirAcesso() {
        if (temAcesso()) return escolherPasta()
        if (Build.VERSION.SDK_INT < 30) {
            requestPermissions(arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE), PEDIR_LEITURA)
            return
        }
        avisar("Ligue o acesso a todos os arquivos para o Frames ler suas pastas e volte.")
        try {
            startActivityForResult(
                Intent(
                    Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                    Uri.parse("package:$packageName"),
                ),
                PEDIR_ACESSO,
            )
        } catch (e: android.content.ActivityNotFoundException) {
            abrirSeletor(Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION), PEDIR_ACESSO)
        }
    }

    private fun escolherPasta() =
        abrirSeletor(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), ESCOLHER_PASTA)

    private fun abrirSeletor(intent: Intent, codigo: Int) {
        try {
            startActivityForResult(intent, codigo)
        } catch (e: android.content.ActivityNotFoundException) {
            avisar("Este aparelho não tem seletor de arquivos.")
            responder(null)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode != PEDIR_LEITURA) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        } else if (temAcesso()) {
            escolherPasta()
        } else {
            semAcesso()
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        val uri = data?.data?.takeIf { resultCode == RESULT_OK }
        when (requestCode) {
            PEDIR_ACESSO -> if (temAcesso()) escolherPasta() else semAcesso()
            ESCOLHER_PASTA -> {
                val path = uri?.let(::caminhoDaPasta)
                if (uri != null && path == null) {
                    avisar("Não dá para ler essa pasta. Escolha uma no armazenamento do aparelho.")
                }
                responder(path)
            }
            ESCOLHER_ARQUIVO ->
                if (uri == null) responder(null)
                else emFundo({ Recebidos.caminho(applicationContext, uri) }) { responder(it) }
            else -> super.onActivityResult(requestCode, resultCode, data)
        }
    }

    private fun caminhoDaPasta(uri: Uri): String? {
        val id = DocumentsContract.getTreeDocumentId(uri)
        val interno = Environment.getExternalStorageDirectory().path
        val downloads = "$interno/${Environment.DIRECTORY_DOWNLOADS}"
        val path = when (uri.authority) {
            "com.android.externalstorage.documents" -> {
                val volume = id.substringBefore(':')
                val resto = id.substringAfter(':', "")
                val base = when (volume) {
                    "primary" -> interno
                    "home" -> "$interno/${Environment.DIRECTORY_DOCUMENTS}"
                    else -> "/storage/$volume" // cartão SD ou pendrive
                }
                if (resto.isEmpty()) base else "$base/$resto"
            }
            "com.android.providers.downloads.documents" -> when {
                id == "downloads" -> downloads
                id.startsWith("raw:") -> id.removePrefix("raw:")
                else -> null
            }
            else -> null
        }
        return path?.takeIf { java.io.File(it).isDirectory }
    }

    private fun semAcesso() {
        avisar("Sem acesso aos arquivos, a pasta não pode ser lida.")
        responder(null)
    }

    private fun responder(valor: String?) {
        escolha?.success(valor)
        escolha = null
    }

    private fun avisar(texto: String) = Toast.makeText(this, texto, Toast.LENGTH_LONG).show()
}
