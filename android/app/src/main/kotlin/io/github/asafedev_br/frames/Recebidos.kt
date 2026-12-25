package io.github.asafedev_br.frames

import android.content.Context
import android.net.Uri
import android.provider.OpenableColumns
import android.system.Os
import java.io.File
import java.io.IOException
import java.security.MessageDigest

/** Transforma o endereço que outro app mandou num caminho que o Flutter lê. */
object Recebidos {
    private const val TETO = 1_500_000_000L

    private val extensoes =
        setOf("cbz", "zip", "cbr", "rar", "cb7", "7z", "cbt", "tar", "pdf", "epub")

    private val porTipo = mapOf(
        "application/pdf" to "pdf",
        "application/epub+zip" to "epub",
        "application/vnd.comicbook-rar" to "cbr",
        "application/x-cbr" to "cbr",
    )

    fun caminho(context: Context, uri: Uri): String {
        if (uri.scheme == "file") {
            val path = uri.path
            if (path != null && legivel(File(path))) return path
        }
        var nome: String? = null
        var tamanho = -1L
        if (uri.scheme == "content") {
            context.contentResolver.query(uri, null, null, null, null)?.use { c ->
                if (c.moveToFirst()) {
                    val n = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    val t = c.getColumnIndex(OpenableColumns.SIZE)
                    if (n >= 0) nome = c.getString(n)
                    if (t >= 0 && !c.isNull(t)) tamanho = c.getLong(t)
                }
            }
        }
        var limpo = (nome ?: uri.lastPathSegment ?: "quadrinho")
            .substringAfterLast('/').replace('\u0000', '_')
        if (limpo.substringAfterLast('.', "").lowercase() !in extensoes) {
            limpo += "." + (porTipo[context.contentResolver.getType(uri)] ?: "cbz")
        }
        while (limpo.toByteArray().size > 200) limpo = limpo.drop(1)

        // Se o arquivo está no aparelho e já dá para ler, usa o original: o
        // progresso é o mesmo da biblioteca e nada é copiado.
        original(context, uri, limpo)?.let { return it }

        val raiz = File(context.cacheDir, "recebidos")
        // A pasta sai do nome e do tamanho: o mesmo arquivo volta ao mesmo
        // caminho e retoma de onde parou.
        if (tamanho >= 0) {
            val pronto = File(File(raiz, chave(limpo, tamanho)), limpo)
            if (pronto.isFile && pronto.length() == tamanho) {
                pronto.parentFile?.setLastModified(System.currentTimeMillis())
                return pronto.path
            }
        }
        raiz.mkdirs()
        val parcial = File.createTempFile("parcial", null, raiz)
        try {
            val entrada = context.contentResolver.openInputStream(uri)
                ?: throw IOException("sem leitura")
            entrada.use { e -> parcial.outputStream().use { e.copyTo(it, 1 shl 16) } }
            val destino = File(File(raiz, chave(limpo, parcial.length())), limpo)
            destino.parentFile?.mkdirs()
            if (!parcial.renameTo(destino)) throw IOException("sem espaço")
            enxugar(raiz, destino.parentFile!!)
            return destino.path
        } finally {
            parcial.delete()
        }
    }

    private fun original(context: Context, uri: Uri, nome: String): String? = try {
        context.contentResolver.openFileDescriptor(uri, "r")?.use { fd ->
            val real = Os.readlink("/proc/self/fd/${fd.fd}")
            val arquivo = File(real)
            if (real.startsWith("/storage/") && arquivo.name == nome && legivel(arquivo)) real else null
        }
    } catch (e: Exception) {
        null
    }

    private fun legivel(arquivo: File) = try {
        arquivo.inputStream().use { it.read() }
        true
    } catch (e: Exception) {
        false
    }

    private fun chave(nome: String, tamanho: Long) =
        MessageDigest.getInstance("SHA-1").digest("$nome|$tamanho".toByteArray())
            .take(8).joinToString("") { "%02x".format(it) }

    /** As cópias mais antigas saem quando o total passa do teto. */
    private fun enxugar(raiz: File, atual: File) {
        var total = 0L
        val pastas = raiz.listFiles { f -> f.isDirectory } ?: return
        for (pasta in pastas.sortedByDescending { if (it == atual) Long.MAX_VALUE else it.lastModified() }) {
            total += pasta.listFiles()?.sumOf { it.length() } ?: 0L
            if (total > TETO && pasta != atual) pasta.deleteRecursively()
        }
    }
}
