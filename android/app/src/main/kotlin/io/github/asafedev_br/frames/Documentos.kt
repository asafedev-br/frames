package io.github.asafedev_br.frames

import android.content.Context
import android.content.res.AssetFileDescriptor
import android.database.Cursor
import android.database.MatrixCursor
import android.graphics.Point
import android.os.CancellationSignal
import android.os.ParcelFileDescriptor
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.provider.DocumentsContract.Root
import android.provider.DocumentsProvider
import java.io.File
import java.io.FileNotFoundException
import org.json.JSONObject

/**
 * As pastas da biblioteca dentro do app Arquivos do Android, com a capa de
 * cada quadrinho no lugar do ícone. Só leitura, e só o que está na biblioteca.
 */
class Documentos : DocumentsProvider() {
    override fun onCreate() = true

    private val contexto: Context get() = context!!

    private fun pastas(): List<File> = try {
        val guardado = contexto
            .getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getString("flutter.bibliotecas", null)
        val lista = JSONObject(guardado ?: "{}").optJSONArray("lista")
        buildList {
            for (i in 0 until (lista?.length() ?: 0)) {
                val dela = lista!!.getJSONObject(i).getJSONArray("pastas")
                for (j in 0 until dela.length()) add(File(dela.getString(j)).canonicalFile)
            }
        }.distinct().filter { it.isDirectory }
    } catch (e: org.json.JSONException) {
        emptyList()
    }

    /** O caminho vem de fora: nada que saia das pastas da biblioteca. */
    private fun arquivo(id: String): File {
        val alvo = File(id).canonicalFile
        if (pastas().none { alvo == it || alvo.path.startsWith(it.path + File.separator) }) {
            throw FileNotFoundException(id)
        }
        return alvo
    }

    override fun queryRoots(projection: Array<out String>?): Cursor {
        val saida = MatrixCursor(projection ?: RAIZ)
        if (pastas().isEmpty()) return saida
        saida.newRow()
            .add(Root.COLUMN_ROOT_ID, INICIO)
            .add(Root.COLUMN_DOCUMENT_ID, INICIO)
            .add(Root.COLUMN_TITLE, "Frames")
            .add(Root.COLUMN_ICON, R.mipmap.ic_launcher)
            .add(Root.COLUMN_FLAGS, Root.FLAG_LOCAL_ONLY or Root.FLAG_SUPPORTS_IS_CHILD)
            .add(Root.COLUMN_MIME_TYPES, "*/*")
        return saida
    }

    override fun queryDocument(id: String, projection: Array<out String>?): Cursor {
        val saida = MatrixCursor(projection ?: DOCUMENTO)
        if (id == INICIO) {
            saida.newRow()
                .add(Document.COLUMN_DOCUMENT_ID, INICIO)
                .add(Document.COLUMN_DISPLAY_NAME, "Frames")
                .add(Document.COLUMN_MIME_TYPE, Document.MIME_TYPE_DIR)
                .add(Document.COLUMN_FLAGS, Document.FLAG_DIR_PREFERS_GRID)
        } else {
            incluir(saida, arquivo(id))
        }
        return saida
    }

    override fun queryChildDocuments(
        pai: String,
        projection: Array<out String>?,
        ordem: String?,
    ): Cursor {
        val saida = MatrixCursor(projection ?: DOCUMENTO)
        val filhos = if (pai == INICIO) pastas() else {
            arquivo(pai).listFiles().orEmpty().filter {
                !it.name.startsWith(".") &&
                    (it.isDirectory || it.extension.lowercase() in Capas.extensoes)
            }
        }
        filhos.sortedWith { a, b -> Capas.natural(a.name, b.name) }.forEach { incluir(saida, it) }
        return saida
    }

    private fun incluir(saida: MatrixCursor, f: File) {
        val pasta = f.isDirectory
        saida.newRow()
            .add(Document.COLUMN_DOCUMENT_ID, f.path)
            .add(Document.COLUMN_DISPLAY_NAME, f.name)
            .add(Document.COLUMN_SIZE, if (pasta) null else f.length())
            .add(Document.COLUMN_LAST_MODIFIED, f.lastModified())
            .add(Document.COLUMN_MIME_TYPE, if (pasta) Document.MIME_TYPE_DIR else tipo(f))
            .add(
                Document.COLUMN_FLAGS,
                if (pasta) Document.FLAG_DIR_PREFERS_GRID else Document.FLAG_SUPPORTS_THUMBNAIL,
            )
    }

    private fun tipo(f: File) = when (f.extension.lowercase()) {
        "cbz", "zip" -> "application/vnd.comicbook+zip"
        "cbr", "rar" -> "application/vnd.comicbook-rar"
        "cb7", "7z" -> "application/x-cb7"
        "cbt", "tar" -> "application/x-cbt"
        "pdf" -> "application/pdf"
        "epub" -> "application/epub+zip"
        else -> "application/octet-stream"
    }

    override fun isChildDocument(pai: String, id: String): Boolean = try {
        val alvo = arquivo(id)
        pai == INICIO || alvo.path.startsWith(arquivo(pai).path + File.separator)
    } catch (e: FileNotFoundException) {
        false
    }

    override fun openDocument(id: String, modo: String, sinal: CancellationSignal?): ParcelFileDescriptor {
        if (modo != "r") throw FileNotFoundException("só leitura")
        return ParcelFileDescriptor.open(arquivo(id), ParcelFileDescriptor.MODE_READ_ONLY)
    }

    override fun openDocumentThumbnail(
        id: String,
        tamanho: Point,
        sinal: CancellationSignal?,
    ): AssetFileDescriptor {
        val capa = try {
            Capas.guardada(contexto, arquivo(id), 360)
        } catch (e: FileNotFoundException) {
            throw e
        } catch (e: Exception) {
            null
        } catch (e: OutOfMemoryError) {
            null
        } ?: throw FileNotFoundException("sem capa")
        val aberto = ParcelFileDescriptor.open(capa, ParcelFileDescriptor.MODE_READ_ONLY)
        return AssetFileDescriptor(aberto, 0, AssetFileDescriptor.UNKNOWN_LENGTH)
    }

    companion object {
        private const val INICIO = "inicio"

        private val RAIZ = arrayOf(
            Root.COLUMN_ROOT_ID, Root.COLUMN_DOCUMENT_ID, Root.COLUMN_TITLE,
            Root.COLUMN_ICON, Root.COLUMN_FLAGS, Root.COLUMN_MIME_TYPES,
        )
        private val DOCUMENTO = arrayOf(
            Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME, Document.COLUMN_SIZE,
            Document.COLUMN_LAST_MODIFIED, Document.COLUMN_MIME_TYPE, Document.COLUMN_FLAGS,
        )

        /** As pastas da biblioteca podem ter mudado. */
        fun avisar(context: Context) {
            val autoridade = "${context.packageName}.documentos"
            context.contentResolver.notifyChange(DocumentsContract.buildRootsUri(autoridade), null)
        }
    }
}
