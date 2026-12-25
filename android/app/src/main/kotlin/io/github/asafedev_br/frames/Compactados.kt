package io.github.asafedev_br.frames

import java.io.File
import java.io.FileOutputStream
import java.nio.ByteBuffer
import me.zhanghai.android.libarchive.Archive
import me.zhanghai.android.libarchive.ArchiveEntry
import me.zhanghai.android.libarchive.ArchiveException

/** RAR, 7Z e TAR pela libarchive, no lugar do bsdtar que o Android não tem. */
object Compactados {
    private val interessa =
        Regex("""(\.(jpe?g|png|webp|gif|bmp|avif)|(^|/)comicinfo\.xml)$""", RegexOption.IGNORE_CASE)

    fun listar(origem: String): List<String> {
        val nomes = mutableListOf<String>()
        percorrer(origem) { _, entrada, _ -> nomes.add(nome(entrada)) }
        return nomes
    }

    /** Falso quando algum pedaço não saiu; o que saiu fica. */
    fun extrair(origem: String, destino: String, indices: Set<Int>?): Boolean {
        var inteiro = true
        val buffer = ByteBuffer.allocateDirect(1 shl 16)
        try {
            percorrer(origem) { arquivo, entrada, i ->
                val nome = nome(entrada)
                if (ArchiveEntry.filetype(entrada) != ArchiveEntry.AE_IFREG ||
                    !interessa.containsMatchIn(nome) ||
                    (indices != null && i !in indices)
                ) return@percorrer
                // Nada de ".." nem caminho absoluto: tudo fica dentro do destino.
                val partes = nome.split('/', '\\').filter { it.isNotEmpty() && it != "." && it != ".." }
                if (partes.isEmpty()) return@percorrer
                val saida = File(destino, partes.joinToString("/"))
                try {
                    saida.parentFile?.mkdirs()
                    FileOutputStream(saida).channel.use { canal ->
                        while (true) {
                            buffer.clear()
                            Archive.readData(arquivo, buffer)
                            buffer.flip()
                            if (!buffer.hasRemaining()) break
                            while (buffer.hasRemaining()) canal.write(buffer)
                        }
                    }
                } catch (e: ArchiveException) {
                    inteiro = false
                    saida.delete()
                } catch (e: java.io.IOException) {
                    inteiro = false
                    saida.delete()
                }
            }
        } catch (e: ArchiveException) {
            inteiro = false
        }
        return inteiro
    }

    private fun nome(entrada: Long): String =
        ArchiveEntry.pathnameUtf8(entrada)
            ?: ArchiveEntry.pathname(entrada)?.toString(Charsets.UTF_8)
            ?: ""

    private fun percorrer(origem: String, cada: (Long, Long, Int) -> Unit) {
        val arquivo = Archive.readNew()
        try {
            Archive.setCharset(arquivo, "UTF-8".toByteArray())
            Archive.readSupportFilterAll(arquivo)
            Archive.readSupportFormatAll(arquivo)
            Archive.readOpenFileName(arquivo, origem.toByteArray(), 1L shl 16)
            var i = 0
            while (true) {
                val entrada = Archive.readNextHeader(arquivo)
                if (entrada == 0L) break
                cada(arquivo, entrada, i++)
            }
        } finally {
            Archive.readFree(arquivo)
        }
    }
}
