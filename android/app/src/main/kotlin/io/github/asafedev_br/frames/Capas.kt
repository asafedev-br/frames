package io.github.asafedev_br.frames

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import java.io.File
import java.io.InputStream
import java.security.MessageDigest
import java.util.zip.ZipFile
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Capas feitas com os decodificadores do Android: a imagem já sai pequena da
 * leitura, sem passar inteira pela memória.
 */
object Capas {
    val extensoes = setOf("cbz", "zip", "cbr", "rar", "cb7", "7z", "cbt", "tar", "pdf", "epub")
    private val imagem = Regex("""\.(jpe?g|png|webp|gif|bmp|avif)$""", RegexOption.IGNORE_CASE)

    /** Grava a página [indice] reduzida em [destino]; falso se não deu. */
    fun reduzir(origem: File, destino: File, indice: Int, largura: Int): Boolean {
        val pequena = abrir(origem, indice, largura) ?: return false
        try {
            destino.parentFile?.mkdirs()
            // Grava ao lado e renomeia: app fechado no meio não deixa capa cortada.
            val parcial = File.createTempFile("capa", ".parcial", destino.parentFile)
            val gravou = parcial.outputStream().use {
                pequena.compress(Bitmap.CompressFormat.JPEG, 88, it)
            }
            if (gravou && parcial.renameTo(destino)) return true
            parcial.delete()
            return false
        } finally {
            pequena.recycle()
        }
    }

    /** A capa no cache do app, feita na primeira vez. Nula se não abre. */
    @Synchronized
    fun guardada(context: Context, origem: File, largura: Int): File? {
        val chave = MessageDigest.getInstance("SHA-1")
            .digest("${origem.path}|${origem.lastModified()}|$largura".toByteArray())
            .take(10).joinToString("") { "%02x".format(it) }
        val destino = File(File(context.cacheDir, "miniaturas"), "$chave.jpg")
        if (destino.length() > 0) return destino
        return if (reduzir(origem, destino, 0, largura)) destino else null
    }

    private fun abrir(origem: File, indice: Int, largura: Int): Bitmap? {
        if (origem.isDirectory) {
            val paginas = origem.walkTopDown().filter { it.isFile && serve(it.path) }
                .sortedWith { a, b -> natural(a.path, b.path) }.toList()
            val pagina = paginas.getOrNull(indice) ?: return null
            return decodificar(largura) { pagina.inputStream() }
        }
        val inicio = ByteArray(265)
        origem.inputStream().use { it.read(inicio) }
        fun comeca(vararg marca: Int) = marca.indices.all { inicio[it] == marca[it].toByte() }
        return when {
            comeca('%'.code, 'P'.code, 'D'.code, 'F'.code) -> pdf(origem, indice, largura)
            comeca('R'.code, 'a'.code, 'r'.code, '!'.code) ||
                comeca(0x37, 0x7a, 0xbc, 0xaf) ||
                String(inicio, 257, 5, Charsets.ISO_8859_1) == "ustar" ->
                compactado(origem, indice, largura)
            else -> zip(origem, indice, largura)
        }
    }

    private fun zip(origem: File, indice: Int, largura: Int): Bitmap? {
        // Nome fora do UTF-8 derruba a abertura no padrão.
        val zip = try {
            ZipFile(origem)
        } catch (e: IllegalArgumentException) {
            ZipFile(origem, Charsets.ISO_8859_1)
        }
        return zip.use { z ->
            val paginas = z.entries().asSequence()
                .filter { !it.isDirectory && serve(it.name) }
                .sortedWith { a, b -> natural(a.name, b.name) }.toList()
            val pagina = paginas.getOrNull(indice) ?: return null
            decodificar(largura) { z.getInputStream(pagina) }
        }
    }

    private fun compactado(origem: File, indice: Int, largura: Int): Bitmap? {
        val paginas = Compactados.listar(origem.path).withIndex()
            .filter { serve(it.value) }
            .sortedWith { a, b -> natural(a.value, b.value) }
        val pagina = paginas.getOrNull(indice) ?: return null
        val bytes = Compactados.ler(origem.path, pagina.index) ?: return null
        return decodificar(largura) { bytes.inputStream() }
    }

    private fun pdf(origem: File, indice: Int, largura: Int): Bitmap? =
        ParcelFileDescriptor.open(origem, ParcelFileDescriptor.MODE_READ_ONLY).use { fd ->
            PdfRenderer(fd).use { pdf ->
                if (indice >= pdf.pageCount) return null
                pdf.openPage(indice).use { pagina ->
                    val altura = (largura.toFloat() * pagina.height / pagina.width).roundToInt()
                    val saida = Bitmap.createBitmap(
                        largura, altura.coerceIn(1, largura * 4), Bitmap.Config.ARGB_8888,
                    )
                    saida.eraseColor(Color.WHITE)
                    pagina.render(saida, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                    saida
                }
            }
        }

    /** Lê as medidas primeiro e decodifica já perto do tamanho pedido. */
    private fun decodificar(largura: Int, fluxo: () -> InputStream): Bitmap? {
        val opcoes = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        fluxo().buffered().use { BitmapFactory.decodeStream(it, null, opcoes) }
        if (opcoes.outWidth <= 0) return null
        var passo = 1
        while (opcoes.outWidth / (passo * 2) >= largura) passo *= 2
        val perto = fluxo().buffered().use {
            BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = passo })
        } ?: return null
        if (perto.width <= largura) return perto
        val altura = max(1, (perto.height.toFloat() * largura / perto.width).roundToInt())
        val pequena = Bitmap.createScaledBitmap(perto, largura, altura, true)
        if (pequena != perto) perto.recycle()
        return pequena
    }

    private fun serve(nome: String) =
        imagem.containsMatchIn(nome) && !nome.contains("__MACOSX") &&
            !nome.substringAfterLast('/').substringAfterLast('\\').startsWith("._")

    private val acentos = Regex("\\p{Mn}+")

    private fun liso(texto: String): String {
        val baixo = texto.lowercase()
        if (baixo.all { it.code < 128 }) return baixo
        return acentos.replace(java.text.Normalizer.normalize(baixo, java.text.Normalizer.Form.NFD), "")
    }

    /** A mesma ordem do lado Dart: "pag2" antes de "pag10". */
    fun natural(a: String, b: String): Int {
        val x = liso(a)
        val y = liso(b)
        fun digito(c: Char) = c in '0'..'9'
        var i = 0
        var j = 0
        while (i < x.length && j < y.length) {
            val nx = digito(x[i])
            val ny = digito(y[j])
            var fi = i + 1
            var fj = j + 1
            while (fi < x.length && digito(x[fi]) == nx) fi++
            while (fj < y.length && digito(y[fj]) == ny) fj++
            var p = i
            var q = j
            if (nx && ny) {
                while (p < fi - 1 && x[p] == '0') p++
                while (q < fj - 1 && y[q] == '0') q++
                if (fi - p != fj - q) return (fi - p).compareTo(fj - q)
            }
            while (p < fi && q < fj) {
                val d = x[p++].compareTo(y[q++])
                if (d != 0) return d
            }
            if (fi - p != fj - q) return (fi - p).compareTo(fj - q)
            i = fi
            j = fj
        }
        return (x.length - i).compareTo(y.length - j)
    }
}
