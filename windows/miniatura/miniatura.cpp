// Capa dos quadrinhos como miniatura no Explorer.
//
// CBZ, CBR, CB7, CBT e EPUB são lidos com a libarchive que vem no Windows
// (archiveint.dll); PDF, com a pdfium.dll que já acompanha o Frames. O arquivo
// só é lido, nunca alterado.

#define NOMINMAX
#include <windows.h>

#include <shlwapi.h>
#include <thumbcache.h>
#include <wincodec.h>

#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <mutex>
#include <new>
#include <string>
#include <vector>

namespace {

// {6C1F6E0A-3B8D-4E57-A2C4-9D0F5B7E21A8}, o mesmo do instalador.
const CLSID kClsid = {0x6c1f6e0a,
                      0x3b8d,
                      0x4e57,
                      {0xa2, 0xc4, 0x9d, 0x0f, 0x5b, 0x7e, 0x21, 0xa8}};

HMODULE g_modulo = nullptr;
long g_vivos = 0;

// Uma página maior que isto não é capa: protege o processo do Explorer.
constexpr size_t kMaiorImagem = 80u << 20;

// ---------------------------------------------------------------- libarchive

struct archive;
struct archive_entry;
using LeLido = SSIZE_T (*)(archive*, void*, const void**);
using LePula = long long (*)(archive*, void*, long long, int);

struct Libarchive {
  archive* (*novo)();
  int (*formatos)(archive*);
  int (*filtros)(archive*);
  int (*ler)(archive*, LeLido);
  int (*seek)(archive*, LePula);
  int (*dados_do_leitor)(archive*, void*);
  int (*abrir)(archive*);
  int (*proximo)(archive*, archive_entry**);
  SSIZE_T (*dados)(archive*, void*, size_t);
  int (*fechar)(archive*);
  const wchar_t* (*nome_w)(archive_entry*);
  const char* (*nome_utf8)(archive_entry*);
  const char* (*nome)(archive_entry*);
  bool ok = false;

  Libarchive() {
    HMODULE m = LoadLibraryExW(L"archiveint.dll", nullptr,
                               LOAD_LIBRARY_SEARCH_SYSTEM32);
    if (!m) return;
    ok = true;
    auto pegar = [&](auto& f, const char* n) {
      f = reinterpret_cast<std::remove_reference_t<decltype(f)>>(
          GetProcAddress(m, n));
      if (!f) ok = false;
    };
    pegar(novo, "archive_read_new");
    pegar(formatos, "archive_read_support_format_all");
    pegar(filtros, "archive_read_support_filter_all");
    pegar(ler, "archive_read_set_read_callback");
    pegar(seek, "archive_read_set_seek_callback");
    pegar(dados_do_leitor, "archive_read_set_callback_data");
    pegar(abrir, "archive_read_open1");
    pegar(proximo, "archive_read_next_header");
    pegar(dados, "archive_read_data");
    pegar(fechar, "archive_read_free");
    pegar(nome_w, "archive_entry_pathname_w");
    pegar(nome_utf8, "archive_entry_pathname_utf8");
    pegar(nome, "archive_entry_pathname");
  }
};

struct Fluxo {
  IStream* stream;
  std::vector<uint8_t> bloco = std::vector<uint8_t>(64 * 1024);
};

SSIZE_T Ler(archive*, void* dado, const void** saida) {
  auto* f = static_cast<Fluxo*>(dado);
  ULONG lidos = 0;
  if (FAILED(f->stream->Read(f->bloco.data(),
                             static_cast<ULONG>(f->bloco.size()), &lidos)))
    return -1;
  *saida = f->bloco.data();
  return static_cast<SSIZE_T>(lidos);
}

long long Pular(archive*, void* dado, long long onde, int de) {
  auto* f = static_cast<Fluxo*>(dado);
  LARGE_INTEGER p;
  p.QuadPart = onde;
  ULARGE_INTEGER fim{};
  // SEEK_SET, SEEK_CUR e SEEK_END têm os valores de STREAM_SEEK_*.
  if (FAILED(f->stream->Seek(p, static_cast<DWORD>(de), &fim))) return -30;
  return static_cast<long long>(fim.QuadPart);
}

std::wstring Largo(const char* s, UINT pagina) {
  int n = MultiByteToWideChar(pagina, 0, s, -1, nullptr, 0);
  if (n <= 1) return L"";
  std::wstring w(n, L'\0');
  MultiByteToWideChar(pagina, 0, s, -1, &w[0], n);
  w.resize(n - 1);
  return w;
}

std::wstring NomeDe(const Libarchive& a, archive_entry* e) {
  if (const wchar_t* w = a.nome_w(e)) return w;
  if (const char* u = a.nome_utf8(e)) return Largo(u, CP_UTF8);
  if (const char* c = a.nome(e)) return Largo(c, CP_ACP);
  return L"";
}

bool EhPagina(const std::wstring& nome) {
  if (nome.find(L"__MACOSX/") == 0) return false;
  size_t barra = nome.find_last_of(L"/\\");
  const wchar_t* base =
      nome.c_str() + (barra == std::wstring::npos ? 0 : barra + 1);
  if (base[0] == L'.' && base[1] == L'_') return false;
  const wchar_t* ext = PathFindExtensionW(base);
  for (const wchar_t* e : {L".jpg", L".jpeg", L".png", L".webp", L".gif",
                           L".bmp", L".avif"}) {
    if (_wcsicmp(ext, e) == 0) return true;
  }
  return false;
}

/// A primeira página na ordem natural, como o Frames faz. No EPUB, uma imagem
/// chamada "cover" ou "capa" passa na frente.
std::vector<uint8_t> CapaDoPacote(IStream* stream) {
  static const Libarchive a;
  std::vector<uint8_t> melhor;
  if (!a.ok) return melhor;
  Fluxo fluxo{stream};
  archive* r = a.novo();
  if (!r) return melhor;
  a.formatos(r);
  a.filtros(r);
  a.ler(r, Ler);
  a.seek(r, Pular);
  a.dados_do_leitor(r, &fluxo);
  if (a.abrir(r) == 0) {
    std::wstring nome_melhor;
    bool epub = false, capa_melhor = false;
    archive_entry* e = nullptr;
    for (int i = 0; i < 20000; i++) {
      int estado = a.proximo(r, &e);
      // 1 é o fim; -20 é só um aviso (nome em outra codificação).
      if (estado != 0 && estado != -20) break;
      std::wstring nome = NomeDe(a, e);
      if (nome == L"mimetype") epub = true;
      if (!EhPagina(nome)) continue;
      const wchar_t* base = PathFindFileNameW(nome.c_str());
      bool capa = epub && (StrStrIW(base, L"cover") || StrStrIW(base, L"capa"));
      if (!melhor.empty() &&
          (capa_melhor > capa ||
           (capa_melhor == capa &&
            StrCmpLogicalW(nome.c_str(), nome_melhor.c_str()) >= 0)))
        continue;
      std::vector<uint8_t> dados;
      uint8_t bloco[64 * 1024];
      SSIZE_T n;
      while ((n = a.dados(r, bloco, sizeof bloco)) > 0 &&
             dados.size() <= kMaiorImagem) {
        dados.insert(dados.end(), bloco, bloco + n);
      }
      if (n != 0 || dados.empty()) continue;  // Página danificada.
      melhor.swap(dados);
      nome_melhor = nome;
      capa_melhor = capa;
    }
  }
  a.fechar(r);
  return melhor;
}

// ------------------------------------------------------------------- imagens

template <class T>
struct Com {
  T* p = nullptr;
  ~Com() {
    if (p) p->Release();
  }
  T** operator&() { return &p; }
  T* operator->() const { return p; }
};

HBITMAP NovoBitmap(int largura, int altura, void** pixels) {
  BITMAPINFO info{};
  info.bmiHeader.biSize = sizeof info.bmiHeader;
  info.bmiHeader.biWidth = largura;
  info.bmiHeader.biHeight = -altura;
  info.bmiHeader.biPlanes = 1;
  info.bmiHeader.biBitCount = 32;
  return CreateDIBSection(nullptr, &info, DIB_RGB_COLORS, pixels, nullptr, 0);
}

HBITMAP DaImagem(const std::vector<uint8_t>& dados, UINT lado) {
  Com<IWICImagingFactory> fabrica;
  Com<IStream> memoria;
  Com<IWICBitmapDecoder> decodificador;
  Com<IWICBitmapFrameDecode> quadro;
  Com<IWICBitmapScaler> escala;
  Com<IWICFormatConverter> formato;
  if (FAILED(CoCreateInstance(CLSID_WICImagingFactory, nullptr,
                              CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&fabrica))))
    return nullptr;
  memoria.p = SHCreateMemStream(dados.data(), static_cast<UINT>(dados.size()));
  if (!memoria.p ||
      FAILED(fabrica->CreateDecoderFromStream(
          memoria.p, nullptr, WICDecodeMetadataCacheOnDemand,
          &decodificador)) ||
      FAILED(decodificador->GetFrame(0, &quadro)))
    return nullptr;
  UINT w = 0, h = 0;
  if (FAILED(quadro->GetSize(&w, &h)) || !w || !h) return nullptr;
  double k = std::min(1.0, static_cast<double>(lado) / std::max(w, h));
  UINT nw = std::max(1u, static_cast<UINT>(w * k + .5));
  UINT nh = std::max(1u, static_cast<UINT>(h * k + .5));
  if (FAILED(fabrica->CreateBitmapScaler(&escala)) ||
      FAILED(escala->Initialize(quadro.p, nw, nh,
                                WICBitmapInterpolationModeFant)) ||
      FAILED(fabrica->CreateFormatConverter(&formato)) ||
      FAILED(formato->Initialize(escala.p, GUID_WICPixelFormat32bppPBGRA,
                                 WICBitmapDitherTypeNone, nullptr, 0,
                                 WICBitmapPaletteTypeCustom)))
    return nullptr;
  void* pixels = nullptr;
  HBITMAP bitmap = NovoBitmap(nw, nh, &pixels);
  if (bitmap && FAILED(formato->CopyPixels(nullptr, nw * 4, nw * 4 * nh,
                                           static_cast<BYTE*>(pixels)))) {
    DeleteObject(bitmap);
    return nullptr;
  }
  return bitmap;
}

// ----------------------------------------------------------------------- PDF

struct AcessoPdf {
  unsigned long tamanho;
  int (*ler)(void*, unsigned long, unsigned char*, unsigned long);
  void* dado;
};

int LerPdf(void* dado, unsigned long onde, unsigned char* saida,
           unsigned long quanto) {
  auto* s = static_cast<IStream*>(dado);
  LARGE_INTEGER p;
  p.QuadPart = onde;
  ULONG lidos = 0;
  return SUCCEEDED(s->Seek(p, STREAM_SEEK_SET, nullptr)) &&
         SUCCEEDED(s->Read(saida, quanto, &lidos)) && lidos == quanto;
}

HBITMAP DoPdf(IStream* stream, UINT lado) {
  // A PDFium não aceita duas chamadas ao mesmo tempo.
  static std::mutex trava;
  std::lock_guard<std::mutex> guarda(trava);

  wchar_t caminho[MAX_PATH];
  if (!GetModuleFileNameW(g_modulo, caminho, MAX_PATH)) return nullptr;
  PathRemoveFileSpecW(caminho);
  std::wstring dll = std::wstring(caminho) + L"\\pdfium.dll";
  static HMODULE m =
      LoadLibraryExW(dll.c_str(), nullptr, LOAD_WITH_ALTERED_SEARCH_PATH);
  if (!m) return nullptr;
#define PDF(tipo, nome, ...)                               \
  auto nome = reinterpret_cast<tipo(*)(__VA_ARGS__)>(      \
      GetProcAddress(m, #nome));                           \
  if (!nome) return nullptr
  PDF(void, FPDF_InitLibrary, void);
  PDF(void*, FPDF_LoadCustomDocument, AcessoPdf*, const char*);
  PDF(void, FPDF_CloseDocument, void*);
  PDF(void*, FPDF_LoadPage, void*, int);
  PDF(void, FPDF_ClosePage, void*);
  PDF(float, FPDF_GetPageWidthF, void*);
  PDF(float, FPDF_GetPageHeightF, void*);
  PDF(void*, FPDFBitmap_CreateEx, int, int, int, void*, int);
  PDF(void, FPDFBitmap_FillRect, void*, int, int, int, int, unsigned long);
  PDF(void, FPDF_RenderPageBitmap, void*, void*, int, int, int, int, int, int);
  PDF(void, FPDFBitmap_Destroy, void*);
#undef PDF
  static std::once_flag iniciada;
  std::call_once(iniciada, FPDF_InitLibrary);

  STATSTG info{};
  if (FAILED(stream->Stat(&info, STATFLAG_NONAME)) || info.cbSize.HighPart)
    return nullptr;
  AcessoPdf acesso{info.cbSize.LowPart, LerPdf, stream};
  void* doc = FPDF_LoadCustomDocument(&acesso, nullptr);
  if (!doc) return nullptr;
  HBITMAP bitmap = nullptr;
  if (void* pagina = FPDF_LoadPage(doc, 0)) {
    float w = FPDF_GetPageWidthF(pagina), h = FPDF_GetPageHeightF(pagina);
    if (w > 0 && h > 0) {
      double k = lado / static_cast<double>(std::max(w, h));
      int nw = std::max(1, static_cast<int>(w * k + .5));
      int nh = std::max(1, static_cast<int>(h * k + .5));
      void* pixels = nullptr;
      bitmap = NovoBitmap(nw, nh, &pixels);
      // 4 é BGRA; a PDFium desenha direto nos pixels do bitmap.
      void* alvo =
          bitmap ? FPDFBitmap_CreateEx(nw, nh, 4, pixels, nw * 4) : nullptr;
      if (alvo) {
        FPDFBitmap_FillRect(alvo, 0, 0, nw, nh, 0xFFFFFFFF);
        FPDF_RenderPageBitmap(alvo, pagina, 0, 0, nw, nh, 0, 1);
        FPDFBitmap_Destroy(alvo);
      } else if (bitmap) {
        DeleteObject(bitmap);
        bitmap = nullptr;
      }
    }
    FPDF_ClosePage(pagina);
  }
  FPDF_CloseDocument(doc);
  return bitmap;
}

// ----------------------------------------------------------------------- COM

class Miniatura final : public IThumbnailProvider,
                        public IInitializeWithStream {
 public:
  Miniatura() { InterlockedIncrement(&g_vivos); }

  IFACEMETHODIMP QueryInterface(REFIID iid, void** saida) override {
    if (iid == IID_IUnknown || iid == IID_IThumbnailProvider) {
      *saida = static_cast<IThumbnailProvider*>(this);
    } else if (iid == IID_IInitializeWithStream) {
      *saida = static_cast<IInitializeWithStream*>(this);
    } else {
      *saida = nullptr;
      return E_NOINTERFACE;
    }
    AddRef();
    return S_OK;
  }
  IFACEMETHODIMP_(ULONG) AddRef() override {
    return InterlockedIncrement(&refs_);
  }
  IFACEMETHODIMP_(ULONG) Release() override {
    long n = InterlockedDecrement(&refs_);
    if (!n) delete this;
    return n;
  }
  IFACEMETHODIMP Initialize(IStream* stream, DWORD) override {
    if (stream_) return HRESULT_FROM_WIN32(ERROR_ALREADY_INITIALIZED);
    if (!stream) return E_POINTER;
    stream_ = stream;
    stream_->AddRef();
    return S_OK;
  }
  IFACEMETHODIMP GetThumbnail(UINT lado, HBITMAP* bitmap,
                              WTS_ALPHATYPE* alfa) override {
    if (!bitmap || !alfa) return E_POINTER;
    *bitmap = nullptr;
    *alfa = WTSAT_ARGB;
    if (!stream_ || !lado) return E_UNEXPECTED;
    try {
      char inicio[5] = {};
      ULONG lidos = 0;
      LARGE_INTEGER zero{};
      stream_->Seek(zero, STREAM_SEEK_SET, nullptr);
      stream_->Read(inicio, 4, &lidos);
      stream_->Seek(zero, STREAM_SEEK_SET, nullptr);
      if (std::string(inicio) == "%PDF") {
        *bitmap = DoPdf(stream_, lado);
      } else {
        auto capa = CapaDoPacote(stream_);
        if (!capa.empty()) *bitmap = DaImagem(capa, lado);
      }
    } catch (...) {
      return E_FAIL;
    }
    // Sem capa, o Explorer fica com o ícone de sempre.
    return *bitmap ? S_OK : E_FAIL;
  }

 private:
  ~Miniatura() {
    if (stream_) stream_->Release();
    InterlockedDecrement(&g_vivos);
  }
  long refs_ = 1;
  IStream* stream_ = nullptr;
};

class Fabrica final : public IClassFactory {
 public:
  IFACEMETHODIMP QueryInterface(REFIID iid, void** saida) override {
    if (iid == IID_IUnknown || iid == IID_IClassFactory) {
      *saida = static_cast<IClassFactory*>(this);
      return S_OK;
    }
    *saida = nullptr;
    return E_NOINTERFACE;
  }
  // Uma só, estática.
  IFACEMETHODIMP_(ULONG) AddRef() override { return 2; }
  IFACEMETHODIMP_(ULONG) Release() override { return 1; }
  IFACEMETHODIMP CreateInstance(IUnknown* fora, REFIID iid,
                                void** saida) override {
    if (fora) return CLASS_E_NOAGGREGATION;
    auto* m = new (std::nothrow) Miniatura();
    if (!m) return E_OUTOFMEMORY;
    HRESULT r = m->QueryInterface(iid, saida);
    m->Release();
    return r;
  }
  IFACEMETHODIMP LockServer(BOOL trancar) override {
    trancar ? InterlockedIncrement(&g_vivos) : InterlockedDecrement(&g_vivos);
    return S_OK;
  }
};

}  // namespace

STDAPI DllGetClassObject(REFCLSID clsid, REFIID iid, void** saida) {
  static Fabrica fabrica;
  if (clsid != kClsid) {
    *saida = nullptr;
    return CLASS_E_CLASSNOTAVAILABLE;
  }
  return fabrica.QueryInterface(iid, saida);
}

STDAPI DllCanUnloadNow() { return g_vivos ? S_FALSE : S_OK; }

BOOL WINAPI DllMain(HINSTANCE modulo, DWORD motivo, LPVOID) {
  if (motivo == DLL_PROCESS_ATTACH) {
    g_modulo = modulo;
    DisableThreadLibraryCalls(modulo);
  }
  return TRUE;
}
